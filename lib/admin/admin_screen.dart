import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:intl/intl.dart';

import '../screens/login_screen.dart';
import '../screens/place_selection_screen.dart';
import 'manage_food_screen.dart';
import '../services/report_service.dart';
import '../services/notification_service.dart';
import '../services/location_service.dart';
import '../services/order_acceptance_service.dart';
import '../constants/locations.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late String _selectedLocation;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _selectedLocation =
        LocationService.selectedLocation ?? AppLocations.jbiet;
  }

  Future<void> _switchLocation(String location) async {
    await LocationService.setLocation(location);
    setState(() => _selectedLocation = location);
  }

  bool _matchesLocation(Map<String, dynamic> data) {
    final loc = AppLocations.normalize(data['location'] as String?);
    final selected = AppLocations.normalize(_selectedLocation);
    if (loc.isEmpty) return selected == AppLocations.jbiet;
    return loc == selected;
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> updateStatus(String docId, String status) async {
    final docSnap =
        await FirebaseFirestore.instance.collection("orders").doc(docId).get();
    final data = docSnap.data();

    await FirebaseFirestore.instance.collection("orders").doc(docId).update({
      "status": status,
    });

    if (data != null) {
      final studentEmail = data['studentEmail'] as String? ?? '';
      final orderNumber = data['orderNumber'] as String? ?? 'N/A';

      if (studentEmail.isNotEmpty) {
        String title = "";
        String body = "";

        if (status == "Preparing") {
          title = "👩‍🍳 Order Accepted & Preparing!";
          body =
              "Your order $orderNumber has been accepted and is being prepared in the kitchen.";
        } else if (status == "Ready") {
          title = "🍕 Your Order is Ready!";
          body =
              "Your order $orderNumber is ready for pickup! Please collect your food.";
        } else if (status == "Completed" || status == "Received") {
          title = "🎉 Order Completed!";
          body = "Your order $orderNumber has been completed. Thank you!";
        }

        if (title.isNotEmpty) {
          await NotificationService.sendNotification(
            targetEmail: studentEmail,
            title: title,
            body: body,
            data: {
              "orderId": docId,
              "orderNumber": orderNumber,
              "status": status,
              "type": "order_status",
            },
          );
        }
      }
    }
  }

  Future<void> rejectOrder(QueryDocumentSnapshot order) async {
    final data = order.data() as Map<String, dynamic>;
    final studentEmail = data['studentEmail'] as String? ?? '';
    final orderNumber = data['orderNumber'] as String? ?? 'N/A';

    await FirebaseFirestore.instance.collection("orders").doc(order.id).update({
      "status": "Rejected",
      "refundStatus": "Pending",
    });

    if (studentEmail.isNotEmpty) {
      await NotificationService.sendNotification(
        targetEmail: studentEmail,
        title: "❌ Order Rejected",
        body:
            "Your order $orderNumber was rejected. Refund of payment is being processed.",
        data: {
          "orderId": order.id,
          "orderNumber": orderNumber,
          "status": "Rejected",
          "type": "order_rejected",
        },
      );
    }
  }

  Future<void> updateRefundStatus(String docId, String refundStatus) async {
    final docSnap =
        await FirebaseFirestore.instance.collection("orders").doc(docId).get();
    final data = docSnap.data();

    await FirebaseFirestore.instance.collection("orders").doc(docId).update({
      "refundStatus": refundStatus,
    });

    if (data != null && refundStatus == "Completed") {
      final studentEmail = data['studentEmail'] as String? ?? '';
      final orderNumber = data['orderNumber'] as String? ?? 'N/A';

      if (studentEmail.isNotEmpty) {
        await NotificationService.sendNotification(
          targetEmail: studentEmail,
          title: "💰 Refund Completed",
          body:
              "Your refund for order $orderNumber has been completed successfully.",
          data: {
            "orderId": docId,
            "orderNumber": orderNumber,
            "type": "refund_completed",
          },
        );
      }
    }
  }

  void _showReportDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ReportBottomSheet(location: _selectedLocation),
    );
  }

  Future<void> _showOrderAcceptanceDialog() async {
    final currentSettings = await OrderAcceptanceService.getSettings();
    if (!mounted) return;

    final startController = TextEditingController(
      text: currentSettings?['startTime'] as String? ?? '10:30',
    );
    final endController = TextEditingController(
      text: currentSettings?['endTime'] as String? ?? '16:30',
    );
    bool isEnabled = currentSettings?['enabled'] as bool? ?? true;

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Order Acceptance Window'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: isEnabled,
                    onChanged: (value) => setDialogState(() => isEnabled = value),
                    title: const Text('Accept orders now'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: startController,
                    decoration: const InputDecoration(
                      labelText: 'Start time (HH:mm)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: endController,
                    decoration: const InputDecoration(
                      labelText: 'End time (HH:mm)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    await OrderAcceptanceService.saveSettings(
                      enabled: isEnabled,
                      startTime: startController.text.trim(),
                      endTime: endController.text.trim(),
                    );
                    if (!mounted) return;
                    setState(() {});
                    Navigator.pop(ctx);
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.orange,
        elevation: 0,
        centerTitle: true,
        title: Column(
          children: [
            const Text(
              "Admin Panel 👨‍🍳",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            Text(
              AppLocations.displayName(_selectedLocation),
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.location_on, color: Colors.white),
            tooltip: "Switch Location",
            onSelected: _switchLocation,
            itemBuilder: (context) => AppLocations.all
                .map(
                  (loc) => PopupMenuItem(
                    value: loc,
                    child: Row(
                      children: [
                        Text(AppLocations.icon(loc)),
                        const SizedBox(width: 8),
                        Text(AppLocations.displayName(loc)),
                        if (loc == _selectedLocation) ...[
                          const Spacer(),
                          const Icon(Icons.check, color: Colors.orange, size: 18),
                        ],
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => PlaceSelectionScreen(isAdmin: true),
                ),
              );
            },
            icon: const Icon(Icons.swap_horiz, color: Colors.white),
            tooltip: "Change Location",
          ),
          IconButton(
            onPressed: _showReportDialog,
            icon: const Icon(Icons.assessment, color: Colors.white),
            tooltip: "Download Report",
          ),
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      ManageFoodScreen(location: _selectedLocation),
                ),
              );
            },
            icon: const Icon(Icons.fastfood, color: Colors.white),
            tooltip: "Manage Foods",
          ),
          IconButton(
            onPressed: () async {
              await NotificationService.clearToken();
              await GoogleSignIn().signOut();
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            icon: const Icon(Icons.logout, color: Colors.white),
            tooltip: "Logout",
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
          tabs: const [
            Tab(icon: Icon(Icons.new_releases), text: "New"),
            Tab(icon: Icon(Icons.restaurant), text: "Preparing"),
            Tab(icon: Icon(Icons.check_circle), text: "Completed"),
            Tab(icon: Icon(Icons.cancel), text: "Rejected"),
          ],
        ),
      ),
      body: Column(
        children: [
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: OrderAcceptanceService.streamSettings(),
            builder: (context, snapshot) {
              final settings = snapshot.hasData && snapshot.data!.exists
                  ? Map<String, dynamic>.from(snapshot.data!.data() ?? {})
                  : null;
              final isOpen = OrderAcceptanceService.isOrdersOpen(settings);
              final startTime = settings?['startTime'] as String? ?? '10:30';
              final endTime = settings?['endTime'] as String? ?? '16:30';

              return Container(
                margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.orange.shade100),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isOpen ? 'Orders are accepting now' : 'Orders are paused',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${startTime} to ${endTime} • ${isOpen ? 'Active for customers' : 'Hidden from customers'}',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _showOrderAcceptanceDialog(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.toggle_on_outlined, color: Colors.white),
                      label: const Text(
                        'Take Orders',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          // LOCATION SELECTOR
          Container(
            color: Colors.orange.shade50,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: AppLocations.all.map((loc) {
                final isSelected = loc == _selectedLocation;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: GestureDetector(
                      onTap: () => _switchLocation(loc),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected ? Colors.orange : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? Colors.orange
                                : Colors.orange.shade200,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(AppLocations.icon(loc)),
                            const SizedBox(width: 6),
                            Text(
                              AppLocations.displayName(loc),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: isSelected
                                    ? Colors.white
                                    : Colors.orange.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          // DASHBOARD
          _DashboardSection(
            location: _selectedLocation,
            matchesLocation: _matchesLocation,
          ),
          const SizedBox(height: 4),
          // TAB VIEWS
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _NewOrdersTab(
                  location: _selectedLocation,
                  matchesLocation: _matchesLocation,
                  onUpdateStatus: updateStatus,
                  onReject: rejectOrder,
                ),
                _PreparingTab(
                  location: _selectedLocation,
                  matchesLocation: _matchesLocation,
                  onUpdateStatus: updateStatus,
                ),
                _CompletedTab(
                  location: _selectedLocation,
                  matchesLocation: _matchesLocation,
                ),
                _RejectedTab(
                  location: _selectedLocation,
                  matchesLocation: _matchesLocation,
                  onUpdateRefundStatus: updateRefundStatus,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// DASHBOARD SECTION
// ─────────────────────────────────────────────
class _DashboardSection extends StatelessWidget {
  final String location;
  final bool Function(Map<String, dynamic>) matchesLocation;

  const _DashboardSection({
    required this.location,
    required this.matchesLocation,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection("orders").snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox(
            height: 180,
            child: Center(
              child: CircularProgressIndicator(color: Colors.orange),
            ),
          );
        }

        final allOrders = snapshot.data!.docs.where((doc) {
          return matchesLocation(doc.data() as Map<String, dynamic>);
        }).toList();

        // ── Compute stats ──
        final now = DateTime.now();
        final todayStart = DateTime(now.year, now.month, now.day);
        final monthStart = DateTime(now.year, now.month, 1);

        int todayOrders = 0;
        int todayRevenue = 0;
        int monthRevenue = 0;
        Map<String, int> itemCount = {};
        Map<String, int> customerCount = {};

        for (var doc in allOrders) {
          final data = doc.data() as Map<String, dynamic>;
          final ts = data['createdAt'] as Timestamp?;
          final date = ts?.toDate();
          final total = (data['total'] as int?) ?? 0;
          final List items = data['items'] ?? [];
          final customerName = data['studentName'] as String? ?? 'Unknown';

          if (date != null) {
            if (date.isAfter(todayStart)) {
              todayOrders++;
              todayRevenue += total;
            }
            if (date.isAfter(monthStart)) {
              monthRevenue += total;
            }
          }

          for (var item in items) {
            final name = item['name'] as String? ?? '';
            final qty = (item['quantity'] as int?) ?? 1;
            itemCount[name] = (itemCount[name] ?? 0) + qty;
          }

          customerCount[customerName] = (customerCount[customerName] ?? 0) + 1;
        }

        // Top selling item
        String topItem = "—";
        if (itemCount.isNotEmpty) {
          topItem = itemCount.entries
              .reduce((a, b) => a.value > b.value ? a : b)
              .key;
        }

        // Most Active Customer
        String topCustomer = "—";
        if (customerCount.isNotEmpty) {
          topCustomer = customerCount.entries
              .reduce((a, b) => a.value > b.value ? a : b)
              .key;
        }

        return Container(
          color: Colors.orange,
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
          child: Column(
            children: [
              Row(
                children: [
                  _DashCard(
                    label: "Today's Orders",
                    value: "$todayOrders",
                    icon: Icons.today,
                    iconColor: Colors.orange.shade100,
                    bgColor: Colors.orange.shade700,
                  ),
                  const SizedBox(width: 8),
                  _DashCard(
                    label: "Today's Revenue",
                    value: "₹$todayRevenue",
                    icon: Icons.currency_rupee,
                    iconColor: Colors.green.shade100,
                    bgColor: const Color(0xFF2E7D32),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _DashCard(
                    label: "Monthly Revenue",
                    value: "₹$monthRevenue",
                    icon: Icons.calendar_month,
                    iconColor: Colors.blue.shade100,
                    bgColor: const Color(0xFF1565C0),
                  ),
                  const SizedBox(width: 8),
                  _DashCard(
                    label: "Top Selling Item",
                    value: topItem,
                    icon: Icons.star,
                    iconColor: Colors.yellow.shade100,
                    bgColor: const Color(0xFF6A1B9A),
                    smallText: true,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _DashCard(
                    label: "Most Active Customer",
                    value: topCustomer,
                    icon: Icons.person,
                    iconColor: Colors.pink.shade100,
                    bgColor: Colors.pink.shade700,
                    smallText: true,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: SizedBox.shrink()), // filler for 2x3 grid
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DashCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final bool smallText;

  const _DashCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    this.smallText = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(40),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(30),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: smallText ? 14 : 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// REPORT BOTTOM SHEET
// ─────────────────────────────────────────────
class _ReportBottomSheet extends StatefulWidget {
  final String location;

  const _ReportBottomSheet({required this.location});

  @override
  State<_ReportBottomSheet> createState() => _ReportBottomSheetState();
}

class _ReportBottomSheetState extends State<_ReportBottomSheet> {
  bool _isLoading = false;
  DateTime? _fromDate;
  DateTime? _toDate;
  bool _exportAsExcel = false;

  Future<void> _pickDate({required bool isFrom}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: ThemeData.light().copyWith(
          colorScheme: const ColorScheme.light(primary: Colors.orange),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        if (isFrom) {
          _fromDate = picked;
        } else {
          _toDate = picked;
        }
      });
    }
  }

  Future<void> _download(DateTime from, DateTime to, String label) async {
    setState(() => _isLoading = true);
    try {
      final toEnd = DateTime(to.year, to.month, to.day, 23, 59, 59);
      await ReportService.downloadReport(
        from: from,
        to: toEnd,
        label: label,
        asExcel: _exportAsExcel,
        location: widget.location,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final fmt = DateFormat('dd MMM yyyy');

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Title
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.withAlpha(30),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.assessment,
                  color: Colors.orange,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Download Report",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      "Export transactions as CSV or Excel",
                      style: TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                  ],
                ),
              ),
              // Toggle Excel / CSV
              Row(
                children: [
                  const Text(
                    "Excel",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  Switch(
                    value: _exportAsExcel,
                    activeThumbColor: Colors.orange,
                    onChanged: (val) {
                      setState(() {
                        _exportAsExcel = val;
                      });
                    },
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),

          const Text(
            "Quick Export",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 12),

          // WEEKLY BUTTON
          _ReportOption(
            icon: Icons.date_range,
            title: "This Week",
            subtitle: "Last 7 days of transactions",
            color: Colors.blue,
            isLoading: _isLoading,
            onTap: () {
              final from = now.subtract(const Duration(days: 7));
              _download(from, now, "Weekly");
            },
          ),
          const SizedBox(height: 10),

          // MONTHLY BUTTON
          _ReportOption(
            icon: Icons.calendar_month,
            title: "This Month",
            subtitle: "Transactions for ${DateFormat('MMMM yyyy').format(now)}",
            color: Colors.green,
            isLoading: _isLoading,
            onTap: () {
              final from = DateTime(now.year, now.month, 1);
              _download(
                from,
                now,
                "Monthly_${DateFormat('MMM_yyyy').format(now)}",
              );
            },
          ),

          const SizedBox(height: 24),
          const Text(
            "Custom Date Range",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 12),

          // DATE PICKERS
          Row(
            children: [
              Expanded(
                child: _DatePickerBox(
                  label: "From",
                  date: _fromDate != null
                      ? fmt.format(_fromDate!)
                      : "Select Date",
                  onTap: () => _pickDate(isFrom: true),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  "→",
                  style: TextStyle(fontSize: 20, color: Colors.grey),
                ),
              ),
              Expanded(
                child: _DatePickerBox(
                  label: "To",
                  date: _toDate != null ? fmt.format(_toDate!) : "Select Date",
                  onTap: () => _pickDate(isFrom: false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // CUSTOM DOWNLOAD BUTTON
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: (_fromDate != null && _toDate != null && !_isLoading)
                  ? () {
                      if (_toDate!.isBefore(_fromDate!)) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              "'To' date must be after 'From' date",
                            ),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }
                      final label =
                          "${DateFormat('ddMMMyyyy').format(_fromDate!)}_to_${DateFormat('ddMMMyyyy').format(_toDate!)}";
                      _download(_fromDate!, _toDate!, label);
                    }
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                disabledBackgroundColor: Colors.grey.shade300,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: _isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.download, color: Colors.white),
              label: Text(
                _isLoading ? "Exporting..." : "Export Custom Report",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final bool isLoading;
  final VoidCallback onTap;

  const _ReportOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: color.withAlpha(20),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withAlpha(60)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withAlpha(40),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                ],
              ),
            ),
            Icon(Icons.download_rounded, color: color),
          ],
        ),
      ),
    );
  }
}

class _DatePickerBox extends StatelessWidget {
  final String label;
  final String date;
  final VoidCallback onTap;

  const _DatePickerBox({
    required this.label,
    required this.date,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.orange.withAlpha(150)),
          borderRadius: BorderRadius.circular(12),
          color: Colors.orange.withAlpha(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: Colors.orange,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    date,
                    style: TextStyle(
                      fontSize: 13,
                      color: date.contains("Select")
                          ? Colors.grey
                          : Colors.black87,
                      fontWeight: date.contains("Select")
                          ? FontWeight.normal
                          : FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// TAB 1: NEW ORDERS
// ─────────────────────────────────────────────
class _NewOrdersTab extends StatelessWidget {
  final String location;
  final bool Function(Map<String, dynamic>) matchesLocation;
  final Future<void> Function(String, String) onUpdateStatus;
  final Future<void> Function(QueryDocumentSnapshot) onReject;

  const _NewOrdersTab({
    required this.location,
    required this.matchesLocation,
    required this.onUpdateStatus,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection("orders")
          .where("status", isEqualTo: "Pending")
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.orange),
          );
        }

        final orders = snapshot.data!.docs
            .where((doc) =>
                matchesLocation(doc.data() as Map<String, dynamic>))
            .toList()
          ..sort((a, b) {
            final t1 = a['createdAt'] as Timestamp?;
            final t2 = b['createdAt'] as Timestamp?;
            if (t1 == null) return 1;
            if (t2 == null) return -1;
            return t2.compareTo(t1);
          });

        if (orders.isEmpty) {
          return _EmptyState(
            icon: Icons.inbox_outlined,
            message: "No New Orders",
            subtitle: "New orders will appear here",
            color: Colors.orange,
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: orders.length,
          itemBuilder: (context, index) {
            final order = orders[index];
            return _OrderCard(
              order: order,
              accentColor: Colors.orange,
              actions: [
                _ActionButton(
                  label: "Accept & Prepare",
                  icon: Icons.restaurant,
                  color: Colors.green,
                  onTap: () => onUpdateStatus(order.id, "Preparing"),
                ),
                const SizedBox(width: 10),
                _ActionButton(
                  label: "Reject Order",
                  icon: Icons.close,
                  color: Colors.red,
                  onTap: () => onReject(order),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
// TAB 2: PREPARING ORDERS
// ─────────────────────────────────────────────
class _PreparingTab extends StatelessWidget {
  final String location;
  final bool Function(Map<String, dynamic>) matchesLocation;
  final Future<void> Function(String, String) onUpdateStatus;

  const _PreparingTab({
    required this.location,
    required this.matchesLocation,
    required this.onUpdateStatus,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection("orders")
          .where("status", isEqualTo: "Preparing")
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.orange),
          );
        }

        final orders = snapshot.data!.docs
            .where((doc) =>
                matchesLocation(doc.data() as Map<String, dynamic>))
            .toList()
          ..sort((a, b) {
            final t1 = a['createdAt'] as Timestamp?;
            final t2 = b['createdAt'] as Timestamp?;
            if (t1 == null) return 1;
            if (t2 == null) return -1;
            return t2.compareTo(t1);
          });

        if (orders.isEmpty) {
          return _EmptyState(
            icon: Icons.restaurant_outlined,
            message: "No Orders Preparing",
            subtitle: "Accepted orders will appear here",
            color: Colors.deepOrange,
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: orders.length,
          itemBuilder: (context, index) {
            final order = orders[index];
            return _OrderCard(
              order: order,
              accentColor: Colors.deepOrange,
              statusBadgeColor: Colors.deepOrange,
              actions: [
                _ActionButton(
                  label: "Mark as Ready ✅",
                  icon: Icons.done_all,
                  color: Colors.blue,
                  onTap: () => onUpdateStatus(order.id, "Ready"),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
// TAB 3: COMPLETED ORDERS
// ─────────────────────────────────────────────
class _CompletedTab extends StatelessWidget {
  final String location;
  final bool Function(Map<String, dynamic>) matchesLocation;

  const _CompletedTab({
    required this.location,
    required this.matchesLocation,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection("orders")
          .where("status", whereIn: ["Ready", "Completed", "Received"])
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.orange),
          );
        }

        final orders = snapshot.data!.docs
            .where((doc) =>
                matchesLocation(doc.data() as Map<String, dynamic>))
            .toList()
          ..sort((a, b) {
            final t1 = a['createdAt'] as Timestamp?;
            final t2 = b['createdAt'] as Timestamp?;
            if (t1 == null) return 1;
            if (t2 == null) return -1;
            return t2.compareTo(t1);
          });

        if (orders.isEmpty) {
          return _EmptyState(
            icon: Icons.check_circle_outline,
            message: "No Completed Orders",
            subtitle: "Ready orders will appear here",
            color: Colors.green,
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: orders.length,
          itemBuilder: (context, index) {
            final order = orders[index];
            final status = order["status"] as String;
            Color accent = status == "Ready"
                ? Colors.blue
                : status == "Received"
                ? Colors.purple
                : Colors.green;

            return _OrderCard(
              order: order,
              accentColor: accent,
              statusBadgeColor: accent,
              actions: const [],
            );
          },
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
// TAB 4: REJECTED ORDERS
// ─────────────────────────────────────────────
class _RejectedTab extends StatelessWidget {
  final String location;
  final bool Function(Map<String, dynamic>) matchesLocation;
  final Future<void> Function(String, String) onUpdateRefundStatus;

  const _RejectedTab({
    required this.location,
    required this.matchesLocation,
    required this.onUpdateRefundStatus,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection("orders")
          .where("status", isEqualTo: "Rejected")
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.orange),
          );
        }

        final orders = snapshot.data!.docs
            .where((doc) =>
                matchesLocation(doc.data() as Map<String, dynamic>))
            .toList()
          ..sort((a, b) {
            final t1 = a['createdAt'] as Timestamp?;
            final t2 = b['createdAt'] as Timestamp?;
            if (t1 == null) return 1;
            if (t2 == null) return -1;
            return t2.compareTo(t1);
          });

        if (orders.isEmpty) {
          return _EmptyState(
            icon: Icons.cancel_outlined,
            message: "No Rejected Orders",
            subtitle: "Rejected orders will appear here",
            color: Colors.red,
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: orders.length,
          itemBuilder: (context, index) {
            final order = orders[index];
            final data = order.data() as Map<String, dynamic>;
            final refundStatus =
                data['refundStatus'] as String? ?? 'Not Requested';

            return _OrderCard(
              order: order,
              accentColor: Colors.red,
              statusBadgeColor: Colors.red,
              actions: refundStatus == "Pending"
                  ? [
                      _ActionButton(
                        label: "Completed",
                        icon: Icons.check_circle,
                        color: Colors.green,
                        onTap: () =>
                            onUpdateRefundStatus(order.id, "Completed"),
                      ),
                      const SizedBox(width: 8),
                      _ActionButton(
                        label: "Failed",
                        icon: Icons.cancel,
                        color: Colors.red.shade900,
                        onTap: () => onUpdateRefundStatus(order.id, "Failed"),
                      ),
                    ]
                  : const [],
            );
          },
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
// SHARED ORDER CARD WIDGET
// ─────────────────────────────────────────────
class _OrderCard extends StatelessWidget {
  final QueryDocumentSnapshot order;
  final Color accentColor;
  final Color? statusBadgeColor;
  final List<Widget> actions;

  const _OrderCard({
    required this.order,
    required this.accentColor,
    this.statusBadgeColor,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final List items = order["items"];
    final String status = order["status"];
    final Color badgeColor = statusBadgeColor ?? accentColor;
    final data = order.data() as Map<String, dynamic>;

    final paymentStatus = data['paymentStatus'] as String? ?? 'Paid';
    final refundStatus = data['refundStatus'] as String? ?? 'Not Requested';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: accentColor.withAlpha(30),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border(left: BorderSide(color: accentColor, width: 4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HEADER ROW
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Order #${data["orderNumber"] ?? "N/A"}",
                      style: TextStyle(
                        color: accentColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    if (data["createdAt"] != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        DateFormat('dd MMM yyyy, hh:mm a')
                            .format((data["createdAt"] as Timestamp).toDate()),
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    if (data['location'] != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${AppLocations.icon(data['location'])} ${AppLocations.displayName(data['location'])}',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor.withAlpha(30),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: badgeColor.withAlpha(100)),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: badgeColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),

            const Divider(height: 16),

            // CUSTOMER INFO
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: accentColor.withAlpha(30),
                  child: Text(
                    order["studentName"].toString().isNotEmpty
                        ? order["studentName"].toString()[0].toUpperCase()
                        : "?",
                    style: TextStyle(
                      color: accentColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order["studentName"],
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        "📞 ${order["phoneNumber"]}",
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      "Total",
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    Text(
                      "₹${order["total"]}",
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 12),

            // PAYMENT & REFUND BADGES
            Row(
              children: [
                _buildSmallBadge(
                  label: "Payment $paymentStatus",
                  color: paymentStatus == 'Paid' ? Colors.green : Colors.red,
                  icon: paymentStatus == 'Paid'
                      ? Icons.check_circle
                      : Icons.cancel,
                ),
                if (refundStatus != 'Not Requested') ...[
                  const SizedBox(width: 8),
                  _buildSmallBadge(
                    label: "Refund $refundStatus",
                    color: refundStatus == 'Completed'
                        ? Colors.green
                        : (refundStatus == 'Pending'
                              ? Colors.orange
                              : Colors.red),
                    icon: refundStatus == 'Completed'
                        ? Icons.check_circle
                        : (refundStatus == 'Pending'
                              ? Icons.hourglass_empty
                              : Icons.error),
                  ),
                ],
              ],
            ),

            const SizedBox(height: 12),

            // ITEMS
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    "🍕 Items Ordered",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: items.map<Widget>((item) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: accentColor.withAlpha(50)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(5),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.fastfood, size: 14, color: accentColor),
                            const SizedBox(width: 6),
                            Text(
                              item["name"],
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: accentColor.withAlpha(20),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                "x${item["quantity"]}",
                                style: TextStyle(
                                  color: accentColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

            if (actions.isNotEmpty) ...[
              const SizedBox(height: 14),
              Row(children: actions),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSmallBadge({
    required String label,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withAlpha(60)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// ACTION BUTTON WIDGET
// ─────────────────────────────────────────────
class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: ElevatedButton.icon(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12),
          elevation: 2,
        ),
        icon: Icon(icon, color: Colors.white, size: 18),
        label: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// EMPTY STATE WIDGET
// ─────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final String subtitle;
  final Color color;

  const _EmptyState({
    required this.icon,
    required this.message,
    required this.subtitle,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: color.withAlpha(20),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 60, color: color.withAlpha(150)),
          ),
          const SizedBox(height: 20),
          Text(
            message,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}
