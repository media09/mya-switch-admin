const {onCall, HttpsError} = require("firebase-functions/v2/https");
const {FieldValue} = require("firebase-admin/firestore");

module.exports = (admin) => {
  const db = admin.firestore();

  function requireAdmin(request) {
    if (!request.auth) throw new HttpsError("unauthenticated", "Sign in is required.");
    if (request.auth.token.admin !== true) {
      throw new HttpsError("permission-denied", "Administrator access is required.");
    }
    return request.auth.uid;
  }

  const adminReviewKyc = onCall(async (request) => {
    const adminUid = requireAdmin(request);
    const adminEmail = String(request.auth.token.email || '');
    const submissionId = String(request.data?.submissionId || "").trim();
    const decision = String(request.data?.decision || "").toLowerCase();
    const reason = String(request.data?.reason || "").trim().slice(0, 500);
    if (!submissionId || !["approved", "rejected"].includes(decision)) {
      throw new HttpsError("invalid-argument", "A submission and valid decision are required.");
    }
    if (decision === "rejected" && !reason) {
      throw new HttpsError("invalid-argument", "A rejection reason is required.");
    }

    const submissionRef = db.collection("kyc_submissions").doc(submissionId);
    await db.runTransaction(async (tx) => {
      const submission = await tx.get(submissionRef);
      if (!submission.exists) throw new HttpsError("not-found", "KYC submission not found.");
      const current = String(submission.get("kycstatus") || "pending").toLowerCase();
      if (current !== "pending") {
        if (current === decision) return;
        throw new HttpsError("failed-precondition", "This KYC submission has already been reviewed.");
      }
      const uid = String(submission.get("user_id") || "");
      if (!uid) throw new HttpsError("failed-precondition", "KYC submission has no user ID.");
      const userRef = db.collection("users").doc(uid);
      const user = await tx.get(userRef);
      if (!user.exists) throw new HttpsError("not-found", "KYC user profile not found.");
      const now = FieldValue.serverTimestamp();
      tx.update(submissionRef, {
        kycstatus: decision,
        reviewed_by: adminUid,
        reviewed_at: now,
        rejection_reason: decision === "rejected" ? reason : "",
        updated_at: now,
      });
      tx.update(userRef, {
        kycstatus: decision,
        kyc_reviewed_by: adminUid,
        kyc_reviewed_at: now,
        kyc_rejection_reason: decision === "rejected" ? reason : "",
      });
      tx.create(db.collection("admin_audit_logs").doc(), {
        action: "kyc_" + decision,
        admin_uid: adminUid,
        admin_email: adminEmail,
        user_id: uid,
        collection: "kyc_submissions",
        document_id: submissionId,
        reason,
        created_at: now,
      });
    });
    return {success: true, submissionId, status: decision};
  });

  const adminReviewBankAccount = onCall(async (request) => {
    const adminUid = requireAdmin(request);
    const adminEmail = String(request.auth.token.email || '');
    const userId = String(request.data?.userId || "").trim();
    const accountId = String(request.data?.accountId || "").trim();
    const decision = String(request.data?.decision || "").toLowerCase();
    const reason = String(request.data?.reason || "").trim().slice(0, 500);
    if (!userId || !accountId || !["approved", "rejected"].includes(decision)) {
      throw new HttpsError("invalid-argument", "Invalid bank account review.");
    }
    if (decision === "rejected" && !reason) {
      throw new HttpsError("invalid-argument", "A rejection reason is required.");
    }
    const accountRef = db.collection("users").doc(userId).collection("bank_accounts").doc(accountId);
    await db.runTransaction(async (tx) => {
      const account = await tx.get(accountRef);
      if (!account.exists) throw new HttpsError("not-found", "Bank account not found.");
      const current = String(account.get("status") || "pending").toLowerCase();
      if (current !== "pending") {
        if (current === decision) return;
        throw new HttpsError("failed-precondition", "This bank account has already been reviewed.");
      }
      const now = FieldValue.serverTimestamp();
      tx.update(accountRef, {
        status: decision,
        rejectionReason: decision === "rejected" ? reason : "",
        reviewedBy: adminUid,
        reviewedAt: now,
        updatedAt: now,
      });
      tx.create(db.collection("admin_audit_logs").doc(), {
        action: "bank_account_" + decision,
        admin_uid: adminUid,
        admin_email: adminEmail,
        user_id: userId,
        collection: "users/" + userId + "/bank_accounts",
        document_id: accountId,
        reason,
        created_at: now,
      });
    });
    return {success: true, accountId, status: decision};
  });

  return {adminReviewKyc, adminReviewBankAccount};
};
