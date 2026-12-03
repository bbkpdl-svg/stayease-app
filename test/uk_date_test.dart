import 'package:flutter_test/flutter_test.dart';
import 'package:stayease/dates.dart';
import 'package:stayease/models.dart';

// "Today" is the UK date in the app and the API (see backend/test/today.test.js),
// whatever timezone the phone is set to.

Map<String, dynamic> _booking(String checkIn, String checkOut) => {
      'ref': 'SE-123456',
      'status': 'confirmed',
      'room': {'id': 'sof-twin', 'title': 'Twin Room', 'type': 'Double Room', 'image': null},
      'hotel': {'name': 'Canary Riverside Plaza', 'city': 'Canary Wharf'},
      'checkIn': checkIn,
      'checkOut': checkOut,
      'adults': 1,
      'children': 0,
      'rooms': 1,
      'pricing': {'total': 100},
      'guest': {'name': 'Test Guest'},
    };

void main() {
  tearDown(() => clock = DateTime.now);

  test('00:30 UK time during BST is already the new day (UTC is still the day before)', () {
    // 15 July 2026 00:30 BST = 14 July 2026 23:30 UTC
    expect(ukDateAt(DateTime.utc(2026, 7, 14, 23, 30)), DateTime(2026, 7, 15));
  });

  test('23:59 UK time during BST is still the same day', () {
    expect(ukDateAt(DateTime.utc(2026, 7, 14, 22, 59)), DateTime(2026, 7, 14));
  });

  test('in winter (GMT) the UK date and the UTC date are the same', () {
    expect(ukDateAt(DateTime.utc(2026, 1, 15, 0, 30)), DateTime(2026, 1, 15));
    expect(ukDateAt(DateTime.utc(2026, 1, 14, 23, 30)), DateTime(2026, 1, 14));
  });

  test('clock change days', () {
    // BST starts 29 March 2026 at 01:00 UTC and ends 25 October 2026 at 01:00 UTC.
    expect(isBritishSummerTime(DateTime.utc(2026, 3, 29, 0, 59)), isFalse);
    expect(isBritishSummerTime(DateTime.utc(2026, 3, 29, 1, 0)), isTrue);
    expect(isBritishSummerTime(DateTime.utc(2026, 10, 25, 0, 59)), isTrue);
    expect(isBritishSummerTime(DateTime.utc(2026, 10, 25, 1, 0)), isFalse);
    expect(ukDateAt(DateTime.utc(2026, 3, 28, 23, 30)), DateTime(2026, 3, 28));
    expect(ukDateAt(DateTime.utc(2026, 10, 24, 23, 30)), DateTime(2026, 10, 25));
  });

  test('at 00:30 UK time (BST) a booking starting that day is in progress and cannot be cancelled', () {
    clock = () => DateTime.utc(2026, 7, 14, 23, 30);
    final b = Booking.fromJson(_booking('2026-07-15', '2026-07-17'));
    expect(b.inProgress, isTrue);
    expect(b.upcoming, isFalse);
    expect(b.canCancel, isFalse);
  });

  test('just before UK midnight (BST) the same booking can still be cancelled', () {
    clock = () => DateTime.utc(2026, 7, 14, 22, 59);
    final b = Booking.fromJson(_booking('2026-07-15', '2026-07-17'));
    expect(b.upcoming, isTrue);
    expect(b.canCancel, isTrue);
  });
}
