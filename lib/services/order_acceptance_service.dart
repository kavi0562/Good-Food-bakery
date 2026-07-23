import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class OrderAcceptanceService {
  static const String _defaultStartTime = '010:30';
  static const String _defaultEndTime = '21:00';
  static const String _settingsDocId = 'order_acceptance';

  static Stream<DocumentSnapshot<Map<String, dynamic>>> streamSettings() {
    return FirebaseFirestore.instance
        .collection('settings')
        .doc(_settingsDocId)
        .snapshots();
  }

  static Future<Map<String, dynamic>?> getSettings() async {
    final doc = await FirebaseFirestore.instance
        .collection('settings')
        .doc(_settingsDocId)
        .get();

    if (!doc.exists) {
      return null;
    }

    final data = doc.data();
    if (data == null) {
      return null;
    }

    return Map<String, dynamic>.from(data);
  }

  static Future<void> saveSettings({
    required bool enabled,
    required String startTime,
    required String endTime,
  }) async {
    await FirebaseFirestore.instance
        .collection('settings')
        .doc(_settingsDocId)
        .set({
          'enabled': enabled,
          'startTime': startTime,
          'endTime': endTime,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }

  static bool isOrdersOpen(
    Map<String, dynamic>? settings, {
    DateTime? now,
  }) {
    final effectiveNow = now ?? DateTime.now();
    if (settings == null) {
      return true;
    }

    final enabled = settings['enabled'] as bool? ?? true;
    if (!enabled) {
      return false;
    }

    final startTime = settings['startTime'] as String? ?? _defaultStartTime;
    final endTime = settings['endTime'] as String? ?? _defaultEndTime;

    final start = _parseTime(startTime);
    final end = _parseTime(endTime);

    final current = DateTime(
      effectiveNow.year,
      effectiveNow.month,
      effectiveNow.day,
      effectiveNow.hour,
      effectiveNow.minute,
    );

    final startDateTime = DateTime(
      current.year,
      current.month,
      current.day,
      start.hour,
      start.minute,
    );
    final endDateTime = DateTime(
      current.year,
      current.month,
      current.day,
      end.hour,
      end.minute,
    );

    if (startDateTime.isAfter(endDateTime)) {
      return current.isAfter(startDateTime) || current.isBefore(endDateTime);
    }

    return (current.isAtSameMomentAs(startDateTime) || current.isAfter(startDateTime)) &&
        (current.isAtSameMomentAs(endDateTime) || current.isBefore(endDateTime));
  }

  static String getStatusMessage(
    Map<String, dynamic>? settings, {
    DateTime? now,
  }) {
    final open = isOrdersOpen(settings, now: now);
    if (open) {
      final startTime = settings?['startTime'] as String? ?? _defaultStartTime;
      final endTime = settings?['endTime'] as String? ?? _defaultEndTime;
      return 'Orders are accepting orders from $startTime to $endTime.';
    }

    final enabled = settings?['enabled'] as bool? ?? true;
    if (!enabled) {
      return 'Orders are not accepting right now. Admin has paused order acceptance.';
    }

    return 'Orders are not accepting orders right now. Please try again later.';
  }

  static DateTime _parseTime(String value) {
    try {
      final parsed = DateFormat('HH:mm').parseLoose(value);
      return DateTime(2000, 1, 1, parsed.hour, parsed.minute);
    } catch (_) {
      final fallback = DateFormat('HH:mm').parseLoose(_defaultStartTime);
      return DateTime(2000, 1, 1, fallback.hour, fallback.minute);
    }
  }
}
