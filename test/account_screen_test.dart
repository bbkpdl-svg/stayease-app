import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stayease/account.dart';

void main() {
  testWidgets('account screen has no settings switches that do nothing', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SettingsScreen())));
    await tester.pump(const Duration(seconds: 1));

    // The pages that remain still work.
    expect(find.text('Bookings'), findsOneWidget);
    expect(find.text('Favorites'), findsOneWidget);

    // No feature exists behind these yet, so the app must not offer them.
    expect(find.text('General Setting'), findsNothing);
    expect(find.text('Privacy'), findsNothing);
    expect(find.byType(Switch), findsNothing);
  });
}
