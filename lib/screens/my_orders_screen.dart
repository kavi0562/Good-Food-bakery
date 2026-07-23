import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../constants/locations.dart';

class MyOrdersScreen extends StatelessWidget {
  const MyOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userEmail = FirebaseAuth.instance.currentUser?.email;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.orange,
        elevation: 0,
        title: const Text(
          'My Orders 🍕',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .where('studentEmail', isEqualTo: userEmail)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator(color: Colors.orange));
          }

          final orders = snapshot.data!.docs.toList()
            ..sort((a, b) {
              final t1 = a['createdAt'] as Timestamp?;
              final t2 = b['createdAt'] as Timestamp?;
              if (t1 == null) return 1;
              if (t2 == null) return -1;
              return t2.compareTo(t1);
            });

          if (orders.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long_outlined,
                      size: 80, color: Colors.grey.shade300),
                  const SizedBox(height: 20),
                  const Text('No Orders Yet',
                      style: TextStyle(
                          fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('Your orders will appear here',
                      style: TextStyle(color: Colors.grey.shade500)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final doc = orders[index];
              final data = doc.data() as Map<String, dynamic>;
              final status = data['status'] as String? ?? 'Pending';
              final paymentStatus =
                  data['paymentStatus'] as String? ?? 'Paid';
              final refundStatus =
                  data['refundStatus'] as String? ?? 'Not Requested';
              final List items = data['items'] ?? [];
              final orderNumber = data['orderNumber'] ?? 'N/A';
              final total = data['total'] ?? 0;
              final ts = data['createdAt'] as Timestamp?;
              final location = data['location'] as String?;

              return _OrderCard(
                orderNumber: orderNumber,
                status: status,
                paymentStatus: paymentStatus,
                refundStatus: refundStatus,
                items: items,
                total: total,
                timestamp: ts,
                location: location,
              );
            },
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────
// ORDER CARD
// ─────────────────────────────────────────────
class _OrderCard extends StatelessWidget {
  final String orderNumber;
  final String status;
  final String paymentStatus;
  final String refundStatus;
  final List items;
  final int total;
  final Timestamp? timestamp;
  final String? location;

  const _OrderCard({
    required this.orderNumber,
    required this.status,
    required this.paymentStatus,
    required this.refundStatus,
    required this.items,
    required this.total,
    this.timestamp,
    this.location,
  });

  @override
  Widget build(BuildContext context) {
    final accent = _statusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border(left: BorderSide(color: accent, width: 5)),
        boxShadow: [
          BoxShadow(
            color: accent.withAlpha(25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Order #$orderNumber',
                  style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.bold,
                      fontSize: 15),
                ),
                if (timestamp != null)
                  Text(
                    _formatTime(timestamp!.toDate()),
                    style:
                        TextStyle(color: Colors.grey.shade500, fontSize: 12),
                  ),
              ],
            ),
            if (location != null) ...[
              const SizedBox(height: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${AppLocations.icon(location!)} ${AppLocations.displayName(location!)}',
                  style: TextStyle(
                    color: Colors.orange.shade800,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),

            // ── Status Timeline ──
            _StatusTimeline(status: status),
            const SizedBox(height: 14),

            // ── Items ──
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('🍕 Items',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 8),
                  ...items.map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            Text(item['name'] ?? '',
                                style: const TextStyle(fontSize: 14)),
                            Text('×${item['quantity']}',
                                style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 13)),
                          ],
                        ),
                      )),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Total + Payment badges ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _PaymentBadge(label: paymentStatus, isPayment: true),
                    const SizedBox(height: 6),
                    _RefundBadge(refundStatus: refundStatus),
                  ],
                ),
                Text(
                  '₹$total',
                  style: TextStyle(
                    color: accent,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour > 12 ? dt.hour - 12 : dt.hour;
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    final min = dt.minute.toString().padLeft(2, '0');
    return '${dt.day}/${dt.month}  $h:$min $ampm';
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'Pending':
        return Colors.orange;
      case 'Preparing':
        return Colors.amber.shade700;
      case 'Ready':
        return Colors.blue;
      case 'Delivered':
        return Colors.purple;
      case 'Rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}

// ─────────────────────────────────────────────
// STATUS TIMELINE
// ─────────────────────────────────────────────
class _StatusTimeline extends StatelessWidget {
  final String status;
  const _StatusTimeline({required this.status});

  static const _steps = [
    ('Placed', Icons.receipt),
    ('Preparing', Icons.restaurant),
    ('Ready', Icons.done_all),
    ('Delivered', Icons.check_circle),
  ];

  int get _currentIndex {
    switch (status) {
      case 'Pending':
        return 0;
      case 'Preparing':
        return 1;
      case 'Ready':
        return 2;
      case 'Delivered':
        return 3;
      default:
        return -1; // Rejected
    }
  }

  @override
  Widget build(BuildContext context) {
    if (status == 'Rejected') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: const Row(
          children: [
            Icon(Icons.cancel, color: Colors.red, size: 22),
            SizedBox(width: 10),
            Text(
              'Order Rejected',
              style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                  fontSize: 14),
            ),
          ],
        ),
      );
    }

    final current = _currentIndex;

    return Row(
      children: List.generate(_steps.length, (i) {
        final isActive = i <= current;
        final isLast = i == _steps.length - 1;
        final color = isActive ? Colors.orange : Colors.grey.shade300;

        return Expanded(
          child: Row(
            children: [
              Column(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: isActive ? Colors.orange : Colors.grey.shade100,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: isActive
                              ? Colors.orange
                              : Colors.grey.shade300,
                          width: 2),
                    ),
                    child: Icon(
                      _steps[i].$2,
                      size: 16,
                      color: isActive ? Colors.white : Colors.grey.shade400,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _steps[i].$1,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: isActive
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: isActive
                          ? Colors.orange.shade700
                          : Colors.grey,
                    ),
                  ),
                ],
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    height: 2,
                    margin: const EdgeInsets.only(bottom: 16),
                    color: color,
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}

// ─────────────────────────────────────────────
// PAYMENT BADGE
// ─────────────────────────────────────────────
class _PaymentBadge extends StatelessWidget {
  final String label;
  final bool isPayment;
  const _PaymentBadge({required this.label, required this.isPayment});

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;
    if (label == 'Paid') {
      color = Colors.green;
      icon = Icons.check_circle;
    } else {
      color = Colors.red;
      icon = Icons.cancel;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 5),
          Text(
            'Payment $label',
            style: TextStyle(
                color: color, fontWeight: FontWeight.bold, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// REFUND BADGE
// ─────────────────────────────────────────────
class _RefundBadge extends StatelessWidget {
  final String refundStatus;
  const _RefundBadge({required this.refundStatus});

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;
    String label;

    switch (refundStatus) {
      case 'Not Requested':
        return const SizedBox.shrink();
      case 'Pending':
        color = Colors.orange;
        icon = Icons.hourglass_empty;
        label = 'Refund Pending ⏳';
        break;
      case 'Completed':
        color = Colors.green;
        icon = Icons.check_circle;
        label = 'Refund Completed ✅';
        break;
      case 'Failed':
        color = Colors.red;
        icon = Icons.error;
        label = 'Refund Failed ❌';
        break;
      default:
        return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
                color: color, fontWeight: FontWeight.bold, fontSize: 12),
          ),
        ],
      ),
    );
  }
}