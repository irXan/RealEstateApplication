const functions = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();

exports.sendChatNotification = functions.firestore
    .document("inquiries/{inquiryId}/messages/{messageId}")
    .onCreate(async (snap, context) => {
      const message = snap.data();

      const receiverId = message.receiverId;
      const text = message.text || "New Message";

      const db = admin.firestore();

      let userDoc = await db.collection("users").doc(receiverId).get();
      //   let roleCollection = "users";

      if (!userDoc.exists) {
        userDoc = await db.collection("sellers").doc(receiverId).get();
        // roleCollection = "sellers";
      }

      if (!userDoc.exists) {
        console.log("Receiver not found");
        return null;
      }

      const fcmToken = userDoc.data().fcmToken;

      if (!fcmToken) {
        console.log("No FCM token");
        return null;
      }

      const payload = {
        notification: {
          title: "New Message",
          body: text,
        },
        data: {
          inquiryId: context.params.inquiryId,
        },
        token: fcmToken,
      };

      await admin.messaging().send(payload);

      console.log("Notification sent");
      return null;
    });
