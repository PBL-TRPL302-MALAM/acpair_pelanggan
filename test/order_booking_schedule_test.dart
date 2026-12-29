import 'package:flutter_test/flutter_test.dart';
import 'package:acpair_pelanggan/models/order_booking_model.dart';

void main() {
  group('OrderBookingState schedule timing', () {
    test('quickEmergency uses current time without +30 minute offset', () {
      final before = DateTime.now();
      final state = OrderBookingState(
        scheduleType: ScheduleType.quickEmergency,
      );
      final effective = state.effectiveScheduleDateTime;
      final after = DateTime.now();

      expect(
        effective.isAfter(before.subtract(const Duration(seconds: 2))),
        isTrue,
      );
      expect(
        effective.isBefore(after.add(const Duration(seconds: 2))),
        isTrue,
      );
    });

    test('reservation uses the chosen scheduledDateTime', () {
      final chosen = DateTime(2026, 12, 31, 14, 15, 0);
      final state = OrderBookingState(
        scheduleType: ScheduleType.reservation,
        scheduledDateTime: chosen,
      );

      expect(state.effectiveScheduleDateTime, equals(chosen));
      expect(state.jadwalForApi, equals('2026-12-31 14:15:00'));
    });
  });
}
