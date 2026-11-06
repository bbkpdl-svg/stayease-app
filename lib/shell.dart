import 'package:flutter/material.dart';

import 'account.dart';
import 'explore.dart';
import 'models.dart';
import 'theme.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;

  static const _labels = ['Home', 'Explore', 'Nearby', 'Settings'];

  static const _icons = [
    Icons.home_outlined,
    Icons.search,
    Icons.location_on_outlined,
    Icons.settings_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeScreen(onSearch: () => setState(() => _index = 1)),
      const ExploreScreen(),
      const NearbyScreen(),
      const SettingsScreen(),
    ];
    return Scaffold(
      extendBody: true,
      body: ListenableBuilder(
        listenable: AppState.instance,
        builder: (context, _) => AppState.instance.loading
            ? const Center(child: CircularProgressIndicator(color: C.gold))
            : IndexedStack(index: _index, children: pages),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          height: 68,
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(34),
            boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 20, offset: Offset(0, 6))],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (var i = 0; i < _icons.length; i++)
                Semantics(
                  button: true,
                  selected: _index == i,
                  label: _labels[i],
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _index = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _index == i ? C.goldSoft : Colors.transparent,
                        boxShadow: _index == i ? softShadow : const [],
                      ),
                      child: Icon(_icons[i], color: _index == i ? C.goldText : const Color(0xFF6B6B70), size: 26),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
