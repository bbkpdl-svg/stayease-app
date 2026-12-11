import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stayease/account.dart';
import 'package:stayease/dates.dart';
import 'package:stayease/models.dart';

/// The badge number shown on the Bookings row in Settings, or null when there is none.
String? _bookingsBadge(WidgetTester tester) {
  final row = find.ancestor(of: find.text('Bookings'), matching: find.byType(Row)).first;
  final texts = find.descendant(of: row, matching: find.byType(Text)).evaluate();
  for (final e in texts) {
    final t = (e.widget as Text).data;
    if (t != null && int.tryParse(t) != null) return t;
  }
  return null;
}

void main() {
  testWidgets('Bookings badge counts a new booking and drops it once cancelled', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final s = AppState.instance;
    expect(s.online, isFalse, reason: 'the test books in offline mode, with no server');

    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SettingsScreen())));
    await tester.pump();
    expect(_bookingsBadge(tester), isNull);

    // Book a room (offline mode keeps the booking in memory after a short delay).
    final checkIn = ukToday().add(const Duration(days: 7));
    final pending = s.createBooking(
      room: allRooms.first,
      checkIn: checkIn,
      checkOut: checkIn.add(const Duration(days: 2)),
      adults: 1,
      children: 0,
      rooms: 1,
      name: 'Test Guest',
      email: 'guest@example.com',
      phone: '',
      notes: '',
      payment: 'card',
    );
    await tester.pump(const Duration(seconds: 1));
    final booking = await pending;
    await tester.pump();
    expect(_bookingsBadge(tester), '1');

    // Cancel it: the booking stays in the history, but the badge goes away.
    await s.cancel(booking.ref);
    await tester.pump();
    expect(s.bookings.single.cancelled, isTrue);
    expect(_bookingsBadge(tester), isNull);
  });
}
