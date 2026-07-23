import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const List<String> adminEmails = [
    "ram.kasoju@gmail.com",
    "kathwiknadimpalli@gmail.com",
  ];

  static StreamSubscription? _orderSubscription;
  static StreamSubscription? _notificationSubscription;

  static Future<void> initialize() async {
    // 1. REQUEST PERMISSIONS
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    // 2. ANDROID SETUP
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: DarwinInitializationSettings(),
    );

    await _localNotifications.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (details) {
        // Handle tap if needed
      },
    );

    // 3. CREATE CHANNEL (For Android 8.0+)
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'high_importance_channel',
      'High Importance Notifications',
      description: 'This channel is used for important food order notifications.',
      importance: Importance.max,
      playSound: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    // 4. LISTEN FOR AUTH CHANGES AND SYNC TOKEN + LISTENERS
    FirebaseAuth.instance.authStateChanges().listen((user) async {
      if (user != null) {
        try {
          String? token = await _messaging.getToken();
          await saveToken(token);
        } catch (e) {
          debugPrint("FCM getToken error: $e");
        }
        startListeningToNotifications();
      } else {
        stopListeningToNotifications();
      }
    });

    // 5. LISTEN FOR TOKEN REFRESH
    _messaging.onTokenRefresh.listen((newToken) => saveToken(newToken));

    // 6. LISTEN FOR FOREGROUND MESSAGES
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      _showLocalNotification(message);
    });

    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  }

  static Future<void> _showLocalNotification(RemoteMessage message) async {
    RemoteNotification? notification = message.notification;
    if (notification != null) {
      await showNotification(
        title: notification.title ?? "Good Food Bakery",
        body: notification.body ?? "",
      );
    }
  }

  /// Show a system local notification popup with sound
  static Future<void> showNotification({
    required String title,
    required String body,
  }) async {
    try {
      await _localNotifications.show(
        id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'high_importance_channel',
            'High Importance Notifications',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
      );
    } catch (e) {
      debugPrint("Local Notification Error: $e");
    }
  }

  static Future<void> saveToken(String? token) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && token != null && token.isNotEmpty) {
      final email = user.email?.trim().toLowerCase() ?? "";
      final isAdmin = adminEmails.contains(email);
      final role = isAdmin ? "admin" : "student";

      final userData = {
        "uid": user.uid,
        "email": user.email,
        "name": user.displayName ?? user.email?.split('@').first ?? "User",
        "role": role,
        "token": token,
        "lastUpdated": FieldValue.serverTimestamp(),
      };

      // Save to users collection
      await FirebaseFirestore.instance
          .collection("users")
          .doc(user.uid)
          .set(userData, SetOptions(merge: true));

      // If admin, also save to admins collection
      if (isAdmin) {
        await FirebaseFirestore.instance
            .collection("admins")
            .doc(user.uid)
            .set(userData, SetOptions(merge: true));
      }
    }
  }

  static Future<void> clearToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final email = user.email?.trim().toLowerCase() ?? "";
      final isAdmin = adminEmails.contains(email);

      await FirebaseFirestore.instance
          .collection("users")
          .doc(user.uid)
          .update({"token": ""}).catchError((_) {});

      if (isAdmin) {
        await FirebaseFirestore.instance
            .collection("admins")
            .doc(user.uid)
            .update({"token": ""}).catchError((_) {});
      }
    }
  }

  @pragma('vm:entry-point')
  static Future<void> _firebaseMessagingBackgroundHandler(
      RemoteMessage message) async {
    // Called when the app is in the background or terminated
  }

  /// Start listening in realtime for relevant order/notification changes in Firestore
  static void startListeningToNotifications() {
    stopListeningToNotifications();

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final email = user.email?.trim().toLowerCase() ?? "";
    final isAdmin = adminEmails.contains(email);

    if (isAdmin) {
      // Admin Listener: Listen for NEW Pending orders
      bool isInitial = true;
      _orderSubscription = FirebaseFirestore.instance
          .collection('orders')
          .where('status', isEqualTo: 'Pending')
          .snapshots()
          .listen((snapshot) {
        if (isInitial) {
          isInitial = false;
          return;
        }

        for (var change in snapshot.docChanges) {
          if (change.type == DocumentChangeType.added) {
            final data = change.doc.data();
            if (data != null) {
              final orderNumber = data['orderNumber'] ?? '';
              final studentName = data['studentName'] ?? 'Customer';
              final total = data['total'] ?? 0;
              final List items = data['items'] ?? [];
              final foodStr = items.map((i) => "${i['quantity']}x ${i['name']}").join(', ');

              showNotification(
                title: "🛒 New Order Received! ($orderNumber)",
                body: "Items: $foodStr\nTotal: ₹$total | Customer: $studentName",
              );
            }
          }
        }
      });
    } else {
      // Customer Listener: Listen for order status updates for this customer
      Map<String, String> previousStatuses = {};
      _orderSubscription = FirebaseFirestore.instance
          .collection('orders')
          .where('studentEmail', isEqualTo: user.email)
          .snapshots()
          .listen((snapshot) {
        for (var doc in snapshot.docs) {
          final data = doc.data();
          final status = data['status'] as String? ?? '';
          final orderNumber = data['orderNumber'] as String? ?? '';

          if (previousStatuses.containsKey(doc.id)) {
            final oldStatus = previousStatuses[doc.id];
            if (oldStatus != status) {
              if (status == "Preparing") {
                showNotification(
                  title: "👩‍🍳 Order Accepted & Preparing!",
                  body: "Your order $orderNumber has been accepted and is being prepared.",
                );
              } else if (status == "Ready") {
                showNotification(
                  title: "🍕 Your Order is Ready!",
                  body: "Your order $orderNumber is ready for pickup!",
                );
              } else if (status == "Completed" || status == "Received") {
                showNotification(
                  title: "🎉 Order Delivered!",
                  body: "Your order $orderNumber has been completed. Enjoy your meal!",
                );
              } else if (status == "Rejected") {
                showNotification(
                  title: "❌ Order Rejected",
                  body: "Your order $orderNumber was rejected. Refund is being processed.",
                );
              }
            }
          }
          previousStatuses[doc.id] = status;
        }
      });
    }

    // Also listen to targeted notifications collection
    _notificationSubscription = FirebaseFirestore.instance
        .collection('notifications')
        .where('to', whereIn: [email, isAdmin ? 'admins' : 'user'])
        .snapshots()
        .listen((snapshot) {
      for (var change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final data = change.doc.data();
          if (data != null) {
            final title = data['title'] as String? ?? '';
            final body = data['body'] as String? ?? '';
            if (title.isNotEmpty) {
              showNotification(title: title, body: body);
            }
          }
        }
      }
    });
  }

  static void stopListeningToNotifications() {
    _orderSubscription?.cancel();
    _orderSubscription = null;
    _notificationSubscription?.cancel();
    _notificationSubscription = null;
  }

  /// Notify all admins via Cloud Function Callable + Firestore Fallback
  static Future<void> notifyAdmin({
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    for (final email in adminEmails) {
      try {
        final functions = FirebaseFunctions.instanceFor(region: 'asia-south1');
        await functions.httpsCallable('sendPushToEmailCallable').call({
          'email': email,
          'title': title,
          'body': body,
          'data': data ?? {},
        });
      } catch (e) {
        debugPrint("sendPushToEmailCallable error for $email: $e");
      }
    }

    // Fallback record in notifications collection
    try {
      await FirebaseFirestore.instance.collection('notifications').add({
        'to': 'admins',
        'title': title,
        'body': body,
        'data': data ?? {},
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  /// Send notification to a specific user email
  static Future<void> sendNotification({
    required String targetEmail,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    if (targetEmail.isEmpty) return;

    try {
      final functions = FirebaseFunctions.instanceFor(region: 'asia-south1');
      await functions.httpsCallable('sendPushToEmailCallable').call({
        'email': targetEmail.trim().toLowerCase(),
        'title': title,
        'body': body,
        'data': data ?? {},
      });
    } catch (e) {
      debugPrint("sendNotification Callable error: $e");
    }

    try {
      await FirebaseFirestore.instance.collection('notifications').add({
        'to': targetEmail.trim().toLowerCase(),
        'title': title,
        'body': body,
        'data': data ?? {},
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }
}