import 'package:cloud_firestore/cloud_firestore.dart';

class OrderModel {
  final String? id;
  final String studentName;
  final String studentEmail;
  final String phoneNumber;
  final List items;
  final int total;
  final String status;
  final String orderNumber;
  final DateTime createdAt;
  final String paymentId;
  final String paymentStatus; // "Paid", "Failed"
  final String refundStatus;  // "Not Requested", "Pending", "Completed", "Failed"

  OrderModel({
    this.id,
    required this.studentName,
    required this.studentEmail,
    required this.phoneNumber,
    required this.items,
    required this.total,
    required this.status,
    required this.orderNumber,
    required this.createdAt,
    this.paymentId = '',
    this.paymentStatus = 'Paid',
    this.refundStatus = 'Not Requested',
  });

  factory OrderModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return OrderModel(
      id: doc.id,
      studentName: data['studentName'] ?? '',
      studentEmail: data['studentEmail'] ?? '',
      phoneNumber: data['phoneNumber'] ?? '',
      items: data['items'] ?? [],
      total: data['total'] ?? 0,
      status: data['status'] ?? 'Pending',
      orderNumber: data['orderNumber'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      paymentId: data['paymentId'] ?? '',
      paymentStatus: data['paymentStatus'] ?? 'Paid',
      refundStatus: data['refundStatus'] ?? 'Not Requested',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'studentName': studentName,
      'studentEmail': studentEmail,
      'phoneNumber': phoneNumber,
      'items': items,
      'total': total,
      'status': status,
      'orderNumber': orderNumber,
      'createdAt': createdAt,
      'paymentId': paymentId,
      'paymentStatus': paymentStatus,
      'refundStatus': refundStatus,
    };
  }
}