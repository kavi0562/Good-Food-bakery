const functions = require("firebase-functions");
const admin = require("firebase-admin");
const axios = require("axios");

admin.initializeApp();
const db = admin.firestore();

// ─────────────────────────────────────────────────────────────
// HELPER: Send FCM Push Notification by email (checks users and admins)
// ─────────────────────────────────────────────────────────────
async function sendPushToEmail({ email, title, body, data = {} }) {
  try {
    let token = null;

    // 1. Search in users collection
    const userSnap = await db
      .collection("users")
      .where("email", "==", email)
      .limit(1)
      .get();

    if (!userSnap.empty) {
      token = userSnap.docs[0].data().token;
    }

    // 2. Search in admins collection if not found in users
    if (!token) {
      const adminSnap = await db
        .collection("admins")
        .where("email", "==", email)
        .limit(1)
        .get();

      if (!adminSnap.empty) {
        token = adminSnap.docs[0].data().token;
      }
    }

    if (!token) {
      console.log(`No token found for email: ${email}`);
      return;
    }

    await admin.messaging().send({
      token,
      notification: { title, body },
      data: Object.fromEntries(
        Object.entries(data).map(([k, v]) => [k, String(v)])
      ),
      android: {
        priority: "high",
        notification: {
          sound: "default",
          channelId: "high_importance_channel",
        },
      },
      apns: {
        payload: {
          aps: { sound: "default", badge: 1 },
        },
      },
    });
  } catch (err) {
    console.error("sendPushToEmail error:", err.message);
  }
}

// ─────────────────────────────────────────────────────────────
// CLOUD FUNCTION: sendPushToEmailCallable
// Callable by app directly if needed
// ─────────────────────────────────────────────────────────────
exports.sendPushToEmailCallable = functions
  .region("asia-south1")
  .https.onCall(async (data, context) => {
    const { email, title, body, data: payloadData } = data;
    await sendPushToEmail({ email, title, body, data: payloadData });
    return { success: true };
  });

// ─────────────────────────────────────────────────────────────
// CLOUD FUNCTION: sendOrderNotification
// Triggered when admin updates order status in Firestore
// ─────────────────────────────────────────────────────────────
exports.sendOrderNotification = functions
  .region("asia-south1")
  .firestore.document("orders/{orderId}")
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();

    // Trigger when status changes
    if (before.status !== after.status) {
      const studentEmail = after.studentEmail;
      const orderNumber = after.orderNumber || "N/A";
      const orderId = context.params.orderId;
      const status = after.status;

      const messages = {
        Preparing: {
          title: "👩‍🍳 Order Accepted & Preparing!",
          body: `Your order ${orderNumber} has been accepted and is being prepared in the kitchen.`,
        },
        Ready: {
          title: "🍕 Order Ready for Pickup!",
          body: `Your order ${orderNumber} is ready! Please collect your food.`,
        },
        Delivered: {
          title: "🎉 Order Delivered",
          body: `Your order ${orderNumber} has been delivered successfully.`,
        },
        Completed: {
          title: "🎉 Order Completed",
          body: `Your order ${orderNumber} has been completed successfully.`,
        },
        Rejected: {
          title: "❌ Order Rejected",
          body: `Your order ${orderNumber} was rejected. Refund is being processed.`,
        },
      };

      const msg = messages[status];
      if (msg && studentEmail) {
        await sendPushToEmail({
          email: studentEmail,
          title: msg.title,
          body: msg.body,
          data: { orderId, orderNumber, status, type: "order_status" },
        });
      }
    }

    // Trigger when refundStatus changes
    if (before.refundStatus !== after.refundStatus) {
      const studentEmail = after.studentEmail;
      const orderNumber = after.orderNumber || "N/A";
      const orderId = context.params.orderId;
      const rStatus = after.refundStatus;

      if (rStatus === "Completed" && studentEmail) {
        await sendPushToEmail({
          email: studentEmail,
          title: "💰 Refund Completed",
          body: `Your refund for order ${orderNumber} has been completed successfully.`,
          data: { orderId, orderNumber, type: "refund_completed" },
        });
      }
    }

    return null;
  });

// ─────────────────────────────────────────────────────────────
// CLOUD FUNCTION: notifyAdminNewOrder
// Triggered when a new order is placed
// ─────────────────────────────────────────────────────────────
exports.notifyAdminNewOrder = functions
  .region("asia-south1")
  .firestore.document("orders/{orderId}")
  .onCreate(async (snap, context) => {
    const data = snap.data();
    const orderId = context.params.orderId;
    const orderNumber = data.orderNumber || "N/A";
    const studentName = data.studentName || "Customer";
    const phoneNumber = data.phoneNumber || "";
    const location = data.location || "";
    const total = data.total || 0;
    const items = data.items || [];

    const foodItemsStr = items.map(i => `${i.quantity}x ${i.name}`).join(", ");

    const ADMIN_EMAILS = [
      "ram.kasoju@gmail.com",
      "kathwiknadimpalli@gmail.com",
    ];

    const title = `🛒 New Order: ${orderNumber} (₹${total})`;
    const body = `Items: ${foodItemsStr}\nCustomer: ${studentName} (${phoneNumber})\nLocation: ${location}`;

    for (const email of ADMIN_EMAILS) {
      await sendPushToEmail({
        email,
        title,
        body,
        data: {
          orderId,
          orderNumber,
          type: "new_order",
          items: foodItemsStr,
        },
      });
    }

    return null;
  });


