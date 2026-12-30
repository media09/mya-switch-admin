const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();

const transactionCollections = [
  "mtn_payments",
  "momo",
  "om",
  "camtel",
  "fund_transactions",
  "west_union",
  "withdrawals",
  "buy_unit",
];

// 🔹 Helper: Send notification safely
async function sendNotification(collectionName, docId, data) {
  const notificationKey = `${collectionName}_${docId}`;

  // 🔒 Duplicate protection
  const existing = await db.collection("sent_notifications").doc(notificationKey).get();
  if (existing.exists) {
    console.log("Notification already sent:", notificationKey);
    return null;
  }

  // 🔹 Fetch admin tokens
  const devicesSnapshot = await db.collection("admin_devices").get();

  const tokens = [];
  devicesSnapshot.forEach(doc => {
    const deviceData = doc.data();
    if (deviceData.token) {
      tokens.push(deviceData.token);
    }
  });

  if (tokens.length === 0) {
    console.log("No admin tokens found.");
    return null;
  }

  // 🔹 Build message
  const payload = {
    notification: {
      title: `💰 New ${collectionName.replace("_", " ")}`,
      body:
        `User: ${data.user_id}\n` +
        `Amount: ${data.amount}\n` +
        `Total: ${data.total}\n` +
        `Txn ID: ${data.transactionId}`,
    },
    android: {
      notification: {
        channelId: "admin_alert_channel",
        sound: "alert",
        priority: "high",
      },
    },
    tokens: tokens,
  };

  try {
    const response = await admin.messaging().sendEachForMulticast(payload);

    console.log("Notification sent:", response.successCount);

    // 🔹 Store sent record
    await db.collection("sent_notifications").doc(notificationKey).set({
      collection: collectionName,
      docId: docId,
      sentAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return response;
  } catch (error) {
    console.error("Error sending notification:", error);
    return null;
  }
}

// 🔹 Generate listeners for transaction collections
transactionCollections.forEach((collectionName) => {
  exports[`notify_${collectionName}`] = onDocumentCreated(
    `${collectionName}/{docId}`,
    async (event) => {
      const snap = event.data;

      if (!snap) return null;

      const data = snap.data();
      const docId = event.params.docId;

      return sendNotification(collectionName, docId, data);
    }
  );
});


// 🔹 KYC listener (special format)
// 🔹 KYC listener (special format)
exports.notify_kyc = onDocumentCreated(
  "kyc_submissions/{docId}",
  async (event) => {
    const snap = event.data;

    if (!snap) return null;

    const data = snap.data();
    const docId = event.params.docId;
    const collectionName = "kyc_submissions";
    const notificationKey = `${collectionName}_${docId}`;

    const existing = await db
      .collection("sent_notifications")
      .doc(notificationKey)
      .get();

    if (existing.exists) return null;

    const devicesSnapshot = await db.collection("admin_devices").get();

    const tokens = [];
    devicesSnapshot.forEach((doc) => {
      const deviceData = doc.data();
      if (deviceData.token) {
        tokens.push(deviceData.token);
      }
    });

    if (tokens.length === 0) return null;

    const payload = {
      notification: {
        title: "🆔 New KYC Submission",
        body:
          `Name: ${data.fullName}\n` +
          `Document: ${data.documentType}\n` +
          `Status: ${data.kycstatus}`,
      },
      android: {
        notification: {
          channelId: "admin_alert_channel",
          sound: "alert",
          priority: "high",
        },
      },
      tokens: tokens,
    };

    try {
      const response =
        await admin.messaging().sendEachForMulticast(payload);

      await db
        .collection("sent_notifications")
        .doc(notificationKey)
        .set({
          collection: collectionName,
          docId: docId,
          sentAt: admin.firestore.FieldValue.serverTimestamp(),
        });

      return response;
    } catch (error) {
      console.error("KYC notification error:", error);
      return null;
    }
  }
);
