const admin = require("firebase-admin");

async function main() {
  const [action, uid] = process.argv.slice(2);
  if (!["grant", "revoke"].includes(action) || !uid) {
    throw new Error("Usage: node admin-functions/scripts/manage-admin.js <grant|revoke> <FIREBASE_AUTH_UID>");
  }
  admin.initializeApp({credential: admin.credential.applicationDefault()});
  const user = await admin.auth().getUser(uid);
  const claims = {...(user.customClaims || {})};
  if (action === "grant") claims.admin = true;
  else delete claims.admin;
  await admin.auth().setCustomUserClaims(uid, claims);
  console.log("Admin claim " + action + "ed for " + uid);
  console.log("The administrator must sign out and sign in again to refresh the token.");
  await admin.app().delete();
}
main().catch((error) => { console.error(error); process.exitCode = 1; });
