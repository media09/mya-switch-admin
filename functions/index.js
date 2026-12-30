const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();

const transactionCollections = [
  "mtn_payments", "momo", "om", "camtel", "fund_transactions",
  "west_union", "withdrawals", "buy_unit",
];

async function sendNotification(collectionName, docId, data) {
  const notificationKey = `${collectionName}_${docId}`;
  const existing = await db.collection("sent_notifications").doc(notificationKey).get();
  if (existing.exists) return null;

  const devicesSnapshot = await db.collection("admin_devices").get();
  const tokens = devicesSnapshot.docs
    .map((doc) => doc.data().token)
    .filter((token) => typeof token === "string" && token.length > 0);
  if (tokens.length === 0) return null;

  const payload = {
    notification: {
      title: `New ${collectionName.replace("_", " ")}`,
      body: `User: ${data.user_id || "-"} | Amount: ${data.amount || "-"} | ID: ${data.transactionId || docId}`,
    },
    android: {notification: {channelId: "admin_alert_channel", sound: "alert", priority: "high"}},
    tokens,
  };
  try {
    const response = await admin.messaging().sendEachForMulticast(payload);
    await db.collection("sent_notifications").doc(notificationKey).set({
      collection: collectionName,
      docId,
      sentAt: admin.firestore.FieldValue.serverTimestamp(),
      successCount: response.successCount,
    });
    return response;
  } catch (error) {
    console.error("Notification error:", collectionName, docId, error);
    return null;
  }
}

transactionCollections.forEach((collectionName) => {
  exports[`notify_${collectionName}`] = onDocumentCreated(
    `${collectionName}/{docId}`,
    async (event) => {
      if (!event.data) return null;
      return sendNotification(collectionName, event.params.docId, event.data.data());
    }
  );
});

exports.notify_kyc = onDocumentCreated("kyc_submissions/{docId}", async (event) => {
  if (!event.data) return null;
  return sendNotification("kyc_submissions", event.params.docId, event.data.data());
});

Object.assign(exports, require("./admin_workflows")(admin));
