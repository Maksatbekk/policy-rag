import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';

import '../theme/motion.dart';
import '../widgets/glass_nav_bar.dart';
import 'about_screen.dart';
import 'chat_screen.dart';
import 'history_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  static const _pages = [ChatScreen(), HistoryScreen(), AboutScreen()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Pages draw behind the floating bar; they get its height as bottom MediaQuery padding
      extendBody: true,
      // Crossfade between tabs; every page stays mounted so it keeps its state
      body: Stack(
        fit: StackFit.expand,
        children: [
          for (var i = 0; i < _pages.length; i++)
            AnimatedOpacity(
              opacity: i == _selectedIndex ? 1 : 0,
              duration: Motion.of(context).normal,
              curve: Motion.curve,
              child: IgnorePointer(
                ignoring: i != _selectedIndex,
                child: ExcludeSemantics(
                  excluding: i != _selectedIndex,
                  child: TickerMode(enabled: i == _selectedIndex, child: _pages[i]),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: GlassNavBar(
        selectedIndex: _selectedIndex,
        onSelected: (index) => setState(() => _selectedIndex = index),
        items: const [
          GlassNavItem(
            icon: CupertinoIcons.chat_bubble_text,
            selectedIcon: CupertinoIcons.chat_bubble_text_fill,
            label: 'Ask',
          ),
          GlassNavItem(
            icon: CupertinoIcons.clock,
            selectedIcon: CupertinoIcons.clock_fill,
            label: 'History',
          ),
          GlassNavItem(
            icon: CupertinoIcons.info_circle,
            selectedIcon: CupertinoIcons.info_circle_fill,
            label: 'About',
          ),
        ],
      ),
    );
  }
}
