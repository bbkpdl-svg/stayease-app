import 'package:flutter/material.dart';

class C {
  static const gold = Color(0xFFE6B566);
  static const goldSoft = Color(0xFFFFF4E0);
  static const bg = Color(0xFFF7F7F7);
  static const ink = Color(0xFF333333);
  static const muted = Color(0xFF8E8E93);
  static const pink = Color(0xFFFF6B81);
  static const green = Color(0xFFA5E3A5);
  static const line = Color(0xFFEDEDED);
}

const softShadow = [
  BoxShadow(color: Color(0x14000000), blurRadius: 14, offset: Offset(0, 4)),
];

const tH1 = TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: C.ink, letterSpacing: -0.3);
const tH2 = TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: C.ink);
const tTitle = TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: C.ink);
const tBody = TextStyle(fontSize: 14, color: C.muted, height: 1.5);
const tSmall = TextStyle(fontSize: 13, color: C.muted);
const tPrice = TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: C.gold);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: C.gold)
      .copyWith(primary: C.gold, onPrimary: Colors.white);
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  return base.copyWith(
    scaffoldBackgroundColor: C.bg,
    textTheme: base.textTheme.apply(bodyColor: C.ink, displayColor: C.ink),
  );
}
