import 'package:carwash_app/constants/booking_status.dart';
import 'package:carwash_app/models/booking_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BookingStatus', () {
    test('accepted and assigned jobs both block a second booking', () {
      expect(BookingStatus.active, containsAll(['accepted', 'assigned']));
      expect(BookingStatus.ownerActive, containsAll(['accepted', 'assigned']));
    });

    test('active and closed never overlap', () {
      for (final s in BookingStatus.closed) {
        expect(BookingStatus.active, isNot(contains(s)));
      }
    });

    test('declined bookings show up in history', () {
      expect(BookingStatus.closed, contains('declined'));
    });
  });

  test('Booking.fromMap tolerates a missing dateTime', () {
    final b = Booking.fromMap({'userId': 'u1'}, 'b1');
    expect(b.id, 'b1');
    expect(b.status, 'pending');
    expect(b.waterUsed, 0.0);
  });
}
