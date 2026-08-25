const functions = require("firebase-functions");
const admin = require("firebase-admin");
admin.initializeApp();

exports.sendCrashPush = functions.firestore
  .document("families/{familyId}")
  .onUpdate(async (change, context) => {
    const before = change.before.data() || {};
    const after = change.after.data() || {};

    const beforeCrashAlert = before.crashAlert || {};
    const afterCrashAlert = after.crashAlert || {};

    const beforeActive = beforeCrashAlert.active === true;
    const afterActive = afterCrashAlert.active === true;

    // Only trigger when it becomes active=true
    if (beforeActive || !afterActive) return null;

    const familyId = context.params.familyId;
    const driverName = afterCrashAlert.driverName || "A family member";
    const members = Array.isArray(after.members) ? after.members : [];

    if (members.length === 0) {
      console.log("No members for family:", familyId);
      return null;
    }

    // Collect tokens
    const tokens = [];
    for (const uid of members) {
      const userDoc = await admin.firestore().collection("users").doc(uid).get();
      const data = userDoc.data() || {};
      if (data.fcmToken) tokens.push(data.fcmToken);
    }

    if (tokens.length === 0) {
      console.log("No tokens found for family:", familyId);
      return null;
    }

    const message = {
      notification: {
        title: "🚨 Crash Alert",
        body: `${driverName} may have been in an accident!`,
      },
      data: {
        type: "CRASH_ALERT",
        familyId: familyId,
        driverName: driverName,
      },
      android: {
        priority: "high",
        notification: {
          sound: "default",
          channelId: "high_importance_channel",
        },
      },
      tokens: tokens,
    };

    const response = await admin.messaging().sendEachForMulticast(message);

    console.log(
      "Push sent. Success:",
      response.successCount,
      "Fail:",
      response.failureCount
    );

    response.responses.forEach((r, idx) => {
      if (!r.success) console.log("Failed token:", tokens[idx], r.error);
    });

    return null;
  });