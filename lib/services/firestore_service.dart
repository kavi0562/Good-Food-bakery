import 'package:cloud_firestore/cloud_firestore.dart';
import 'notification_service.dart';
import 'package:intl/intl.dart';

import 'order_acceptance_service.dart';

class FirestoreService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static Future<String> _generateOrderNumber() async {
    String today = DateFormat('yyyyMMdd').format(DateTime.now());
    DocumentReference counterRef =
        _firestore.collection('counters').doc('orders_$today');

    return await _firestore.runTransaction((transaction) async {
      DocumentSnapshot snapshot = await transaction.get(counterRef);

      int count = 1;
      if (snapshot.exists) {
        count = (snapshot.data() as Map<String, dynamic>)['count'] + 1;
        transaction.update(counterRef, {'count': count});
      } else {
        transaction.set(counterRef, {'count': 1, 'date': today});
      }

      String sequence = count.toString().padLeft(3, '0');
      return 'ORD${DateFormat('ddMM').format(DateTime.now())}$sequence';
    });
  }

  static Future<void> _ensureOrdersOpen() async {
    final settings = await OrderAcceptanceService.getSettings();
    if (!OrderAcceptanceService.isOrdersOpen(settings)) {
      throw Exception(OrderAcceptanceService.getStatusMessage(settings));
    }
  }

  static Future<void> placeOrder({
    required String studentName,
    required String studentEmail,
    required String phoneNumber,
    required List items,
    required int total,
    required String paymentId, // from Razorpay success callback
    required String location,
  }) async {
    await _ensureOrdersOpen();

    // 1. Generate unique order number
    String orderNumber = await _generateOrderNumber();

    // 2. Save order with full payment + refund info
    await _firestore.collection('orders').add({
      'studentName': studentName,
      'studentEmail': studentEmail,
      'phoneNumber': phoneNumber,
      'items': items,
      'total': total,
      'status': 'Pending',
      'orderNumber': orderNumber,
      'paymentId': paymentId,
      'paymentStatus': 'Paid',
      'refundStatus': 'Not Requested',
      'location': location,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // 3. Notify Admin with complete food details
    final foodDetails = items.map((e) => "${e['quantity']}x ${e['name']}").join(", ");
    await NotificationService.notifyAdmin(
      title: "🛒 New Order: $orderNumber (₹$total)",
      body: "Items: $foodDetails\nCustomer: $studentName ($phoneNumber)\nLocation: $location",
      data: {
        "orderNumber": orderNumber,
        "type": "new_order",
        "foodDetails": foodDetails,
        "studentName": studentName,
        "phoneNumber": phoneNumber,
        "location": location,
        "total": total.toString(),
      },
    );
  }

  /// Called by admin when rejecting — sets status + refundStatus = Pending
  static Future<void> rejectOrder({
    required String orderId,
    required String studentEmail,
    required String orderNumber,
  }) async {
    await _firestore.collection('orders').doc(orderId).update({
      'status': 'Rejected',
      'refundStatus': 'Pending',
    });

    await NotificationService.sendNotification(
      targetEmail: studentEmail,
      title: 'Order Rejected ❌',
      body:
          'Your order $orderNumber was rejected. Refund of payment is being processed.',
      data: {'status': 'Rejected', 'orderNumber': orderNumber},
    );
  }
}
