import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stayease/detail.dart';
import 'package:stayease/explore.dart';
import 'package:stayease/models.dart';

void main() {
  for (final size in [const Size(390, 844), const Size(360, 640), const Size(480, 910)]) {
    testWidgets('no overflow at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(MaterialApp(home: Scaffold(body: HomeScreen(onSearch: () {}))));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);

      for (final r in allRooms) {
        await tester.pumpWidget(MaterialApp(home: RoomDetailScreen(r)));
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull, reason: r.title);
      }
    });
  }
}
