import 'package:flutter_test/flutter_test.dart';
import 'package:good_food_backery/services/order_acceptance_service.dart';

void main() {
  group('OrderAcceptanceService', () {
    test('allows orders inside the configured window', () {
      final settings = {
        'enabled': true,
        'startTime': '10:30',
        'endTime': '16:30',
      };

      final now = DateTime(2026, 7, 15, 12, 30);

      expect(OrderAcceptanceService.isOrdersOpen(settings, now: now), isTrue);
      expect(
        OrderAcceptanceService.getStatusMessage(settings, now: now),
        contains('accepting orders'),
      );
    });

    test('blocks orders outside the configured window', () {
      final settings = {
        'enabled': true,
        'startTime': '10:30',
        'endTime': '16:30',
      };

      final now = DateTime(2026, 7, 15, 20, 0);

      expect(OrderAcceptanceService.isOrdersOpen(settings, now: now), isFalse);
      expect(
        OrderAcceptanceService.getStatusMessage(settings, now: now),
        contains('not accepting orders right now'),
      );
    });

    test('blocks orders when admin disables the switch', () {
      final settings = {
        'enabled': false,
        'startTime': '10:30',
        'endTime': '16:30',
      };

      final now = DateTime(2026, 7, 15, 12, 30);

      expect(OrderAcceptanceService.isOrdersOpen(settings, now: now), isFalse);
    });
  });
}
