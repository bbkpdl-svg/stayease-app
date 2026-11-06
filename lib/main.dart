import 'package:flutter/material.dart';

import 'models.dart';
import 'shell.dart';
import 'theme.dart';

void main() {
  runApp(const StayEaseApp());
  AppState.instance.bootstrap();
}

class StayEaseApp extends StatelessWidget {
  const StayEaseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StayEase',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // Keeps the layout phone-shaped on tablets / desktop / web.
      builder: (context, child) => ColoredBox(
        color: const Color(0xFFE9E9EB),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ClipRect(child: child),
          ),
        ),
      ),
      home: const Shell(),
    );
  }
}
