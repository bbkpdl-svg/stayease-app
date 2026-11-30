import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stayease/account.dart';

const _privacy = {
  'Share usage data': false,
  'Personalised offers': true,
  'Show profile to hosts': true,
};

/// How many switches on screen are turned on.
int _onCount() =>
    find.byWidgetPredicate((w) => w is SwitchListTile && w.value).evaluate().length;

Future<void> _openPrivacy(WidgetTester tester) async {
  await tester.pumpWidget(MaterialApp(home: SwitchSettingsPage('Privacy', _privacy, key: UniqueKey())));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('settings switches are saved and still set after reopening the page', (tester) async {
    SharedPreferences.setMockInitialValues({});

    // Fresh page: two of the three Privacy switches start on.
    await _openPrivacy(tester);
    expect(find.text('Share usage data'), findsOneWidget);
    expect(_onCount(), 2);

    // Turn "Share usage data" on: all three are on, and the choice is stored.
    await tester.tap(find.text('Share usage data'));
    await tester.pump(const Duration(seconds: 1));
    expect(_onCount(), 3);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(switchSettingKey('Privacy', 'Share usage data')), isTrue);

    // Close the page and open it again: the switch is still on.
    await tester.pumpWidget(const SizedBox());
    await _openPrivacy(tester);
    expect(_onCount(), 3);
  });

  test('switches on different pages use different storage keys', () {
    expect(switchSettingKey('Privacy', 'Share usage data'),
        isNot(switchSettingKey('General Setting', 'Share usage data')));
  });
}
