import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stayease/detail.dart';
import 'package:stayease/models.dart';
import 'package:stayease/theme.dart';

/// WCAG 2.2 contrast ratio between two opaque colours.
double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  group('colour contrast meets WCAG AA (4.5:1 for normal text)', () {
    final pairs = <String, (Color, Color)>{
      'body text on white': (C.ink, Colors.white),
      'muted text on white': (C.muted, Colors.white),
      'muted text on page background': (C.muted, C.bg),
      'gold text (prices) on white': (C.goldText, Colors.white),
      'button text on gold': (C.ink, C.gold),
      'cancel text on white': (C.pink, Colors.white),
      'white heart on pink': (Colors.white, C.pink),
    };
    pairs.forEach((name, p) {
      test(name, () => expect(contrast(p.$1, p.$2), greaterThanOrEqualTo(4.5)));
    });
  });

  testWidgets('icon-only buttons on the room page have spoken labels', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(MaterialApp(home: RoomDetailScreen(allRooms.first)));
    await tester.pump(const Duration(seconds: 1));
    expect(find.bySemanticsLabel('Back'), findsOneWidget);
    expect(find.bySemanticsLabel('Call the hotel'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('favourites')), findsOneWidget);
    handle.dispose();
  });
}
