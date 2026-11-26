import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stayease/account.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('settings switches start at their defaults', () async {
    SharedPreferences.setMockInitialValues({});
    const defaults = {'Push notifications': true, 'Email receipts': false};
    expect(await SettingsStore.load('General Setting', defaults), defaults);
  });

  test('a changed switch is saved and read back after a restart', () async {
    SharedPreferences.setMockInitialValues({});
    const defaults = {'Push notifications': true, 'Email receipts': false};
    await SettingsStore.save('General Setting', 'Email receipts', true);
    final reloaded = await SettingsStore.load('General Setting', defaults);
    expect(reloaded['Email receipts'], isTrue);
    expect(reloaded['Push notifications'], isTrue);
  });

  test('pages keep their switches separate', () async {
    SharedPreferences.setMockInitialValues({});
    await SettingsStore.save('General Setting', 'Share usage data', true);
    final privacy = await SettingsStore.load('Privacy', {'Share usage data': false});
    expect(privacy['Share usage data'], isFalse);
  });
}
