import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:excel/excel.dart';

import '../constants/locations.dart';

class ReportService {
  /// Download a CSV report for orders between [from] and [to].
  /// [label] is used in the filename, e.g. "Weekly", "Monthly_Jun_2025", or a date range.
  static Future<void> downloadReport({
    required DateTime from,
    required DateTime to,
    required String label,
    bool asExcel = false,
    String? location,
  }) async {
    try {
      // Fetch all orders — filter client-side to avoid index requirements
      final querySnapshot =
          await FirebaseFirestore.instance.collection("orders").get();

      final fromTs = Timestamp.fromDate(from);
      final toTs = Timestamp.fromDate(to);

      final filtered = querySnapshot.docs.where((doc) {
        final data = doc.data();
        final ts = data['createdAt'] as Timestamp?;
        if (ts == null) return false;
        if (ts.compareTo(fromTs) < 0 || ts.compareTo(toTs) > 0) return false;
        if (location != null) {
          final orderLocation = AppLocations.normalize(data['location'] as String?);
          return orderLocation == AppLocations.normalize(location);
        }
        return true;
      }).toList();

      // Sort by date ascending
      filtered.sort((a, b) {
        final t1 = a.data()['createdAt'] as Timestamp;
        final t2 = b.data()['createdAt'] as Timestamp;
        return t1.compareTo(t2);
      });

      final fmt = DateFormat('dd-MMM-yyyy hh:mm a');

      List<List<dynamic>> rows = [];

      // ── Header ──
      rows.add([
        "Order Number",
        "Student Name",
        "Student Email",
        "Phone Number",
        "Location",
        "Items",
        "Total Amount (₹)",
        "Status",
        "Date & Time",
      ]);

      // ── Data rows ──
      for (var doc in filtered) {
        final data = doc.data();
        final List items = data["items"] ?? [];
        final String itemsStr = items
            .map((item) => "${item['name']} x${item['quantity']}")
            .join(" | ");
        final ts = data["createdAt"] as Timestamp?;
        final dateStr = ts != null ? fmt.format(ts.toDate()) : "N/A";

        rows.add([
          data["orderNumber"] ?? "N/A",
          data["studentName"] ?? "N/A",
          data["studentEmail"] ?? "N/A",
          data["phoneNumber"] ?? "N/A",
          AppLocations.normalize(data["location"] as String? ?? AppLocations.jbiet),
          itemsStr,
          data["total"] ?? 0,
          data["status"] ?? "N/A",
          dateStr,
        ]);
      }

      // ── Summary rows ──
      rows.add([]); // blank line
      rows.add(["--- SUMMARY ---"]);
      rows.add(["Report Period", "${DateFormat('dd MMM yyyy').format(from)} → ${DateFormat('dd MMM yyyy').format(to)}"]);
      rows.add(["Total Transactions", filtered.length]);

      int totalRevenue = 0;
      for (var doc in filtered) {
        totalRevenue += (doc.data()["total"] as int? ?? 0);
      }
      rows.add(["Total Revenue", "₹$totalRevenue"]);

      // Top selling items
      Map<String, int> itemCount = {};
      for (var doc in filtered) {
        final List items = doc.data()["items"] ?? [];
        for (var item in items) {
          final name = item['name'] as String? ?? '';
          final qty = (item['quantity'] as int?) ?? 1;
          itemCount[name] = (itemCount[name] ?? 0) + qty;
        }
      }

      if (itemCount.isNotEmpty) {
        final sorted = itemCount.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        rows.add(["Top Selling Item", "${sorted.first.key} (${sorted.first.value} sold)"]);
      }

      if (asExcel) {
        final excel = Excel.createExcel();
        final sheet = excel['Sheet1'];
        for (var row in rows) {
          sheet.appendRow(row.map((e) => TextCellValue(e.toString())).toList());
        }
        final bytes = excel.encode()!;
        final directory = await getTemporaryDirectory();
        final filename = "report_${label}_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.xlsx";
        final path = "${directory.path}/$filename";
        final file = File(path);
        await file.writeAsBytes(bytes);

        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(path)],
            text: '📊 Good Food backery — $label Report\n'
                '${DateFormat("dd MMM yyyy").format(from)} → ${DateFormat("dd MMM yyyy").format(to)}\n'
                'Total: $totalRevenue • Transactions: ${filtered.length}',
          ),
        );
      } else {
        // ── Write CSV ──
        final String csvData = const ListToCsvConverter().convert(rows);
        final directory = await getTemporaryDirectory();
        final filename = "report_${label}_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.csv";
        final path = "${directory.path}/$filename";
        final file = File(path);
        await file.writeAsString(csvData);

        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(path)],
            text: '📊 Good Food backery — $label Report\n'
                '${DateFormat("dd MMM yyyy").format(from)} → ${DateFormat("dd MMM yyyy").format(to)}\n'
                'Total: $totalRevenue • Transactions: ${filtered.length}',
          ),
        );
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Legacy method — downloads all-time report (kept for backward compatibility)
  static Future<void> downloadSalesReport() async {
    final now = DateTime.now();
    await downloadReport(
      from: DateTime(2020),
      to: DateTime(now.year, now.month, now.day, 23, 59, 59),
      label: "AllTime",
    );
  }
}
