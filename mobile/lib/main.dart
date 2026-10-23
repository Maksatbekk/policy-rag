import 'package:flutter/material.dart';

import 'app_state.dart';
import 'screens/app_shell.dart';

void main() => runApp(const PolicyApp());

class PolicyApp extends StatelessWidget {
  const PolicyApp({super.key});

  static const _navy = Color(0xFF1F3A68);

  static ThemeData _theme(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(seedColor: _navy, brightness: brightness);
    final light = brightness == Brightness.light;
    // Light mode keeps the soft grey page so white cards stand out
    final background = light ? const Color(0xFFF7F8FA) : scheme.surface;
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      useMaterial3: true,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: light ? const Color(0xFF18243A) : scheme.onSurface,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLowest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: themeMode,
      builder: (context, mode, _) => MaterialApp(
        title: 'NAU Policy Assistant',
        debugShowCheckedModeBanner: false,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        themeMode: mode,
        home: const AppShell(),
      ),
    );
  }
}
