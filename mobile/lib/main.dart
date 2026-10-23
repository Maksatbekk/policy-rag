import 'package:flutter/material.dart';

import 'app_state.dart';
import 'screens/app_shell.dart';
import 'theme/app_theme.dart';

void main() => runApp(const PolicyApp());

class PolicyApp extends StatelessWidget {
  const PolicyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: themeMode,
      builder: (context, mode, _) => MaterialApp(
        title: 'NAU Policy Assistant',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: mode,
        home: const AppShell(),
      ),
    );
  }
}
