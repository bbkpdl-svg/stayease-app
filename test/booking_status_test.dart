import 'package:flutter_test/flutter_test.dart';
import 'package:stayease/dates.dart';
import 'package:stayease/models.dart';

Map<String, dynamic> _json(String status, DateTime inDay, DateTime outDay) {
  String ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  return {
    'ref': 'SE-123456',
    'status': status,
    'room': {'id': 'sof-twin', 'title': 'Twin Room', 'type': 'Double Room', 'image': null},
    'hotel': {'name': 'Canary Riverside Plaza', 'city': 'Canary Wharf'},
    'checkIn': ymd(inDay),
    'checkOut': ymd(outDay),
    'adults': 1,
    'children': 0,
    'rooms': 1,
    'pricing': {'total': 100},
    'guest': {'name': 'Test Guest'},
  };
}

void main() {
  // A fixed clock, so the tests cannot fail by running across midnight.
  clock = () => DateTime.utc(2026, 12, 3, 12);
  tearDownAll(() => clock = DateTime.now);
  final today = ukToday();
  final tomorrow = today.add(const Duration(days: 1));
  final later = today.add(const Duration(days: 3));

  test('cancelled bookings from the server stay cancelled and cannot be cancelled again', () {
    final b = Booking.fromJson(_json('cancelled', tomorrow, later));
    expect(b.cancelled, isTrue);
    expect(b.upcoming, isFalse);
    expect(b.canCancel, isFalse);
  });

  test('future confirmed booking can be cancelled', () {
    final b = Booking.fromJson(_json('confirmed', tomorrow, later));
    expect(b.upcoming, isTrue);
    expect(b.canCancel, isTrue);
  });

  test('booking that starts today cannot be cancelled (server rule)', () {
    final b = Booking.fromJson(_json('confirmed', today, later));
    expect(b.inProgress, isTrue);
    expect(b.canCancel, isFalse);
  });

  test('past booking is completed', () {
    final b = Booking.fromJson(_json('confirmed', today.subtract(const Duration(days: 3)), today));
    expect(b.completed, isTrue);
    expect(b.canCancel, isFalse);
  });

  test('only upcoming and in-progress bookings count as active (Bookings badge)', () {
    expect(Booking.fromJson(_json('confirmed', tomorrow, later)).active, isTrue);
    expect(Booking.fromJson(_json('confirmed', today, later)).active, isTrue);
    expect(Booking.fromJson(_json('cancelled', tomorrow, later)).active, isFalse);
    expect(Booking.fromJson(_json('confirmed', today.subtract(const Duration(days: 3)), today)).active, isFalse);
  });
}
