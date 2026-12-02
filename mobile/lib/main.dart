import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_state.dart';
import 'screens/app_shell.dart';
import 'theme/app_theme.dart';
import 'widgets/splash_overlay.dart';

void main() {
  // Bundled fonts are under the SIL Open Font License; list them with the app's licenses
  LicenseRegistry.addLicense(() async* {
    for (final family in const ['Inter', 'SourceSerif4']) {
      yield LicenseEntryWithLineBreaks(
          [family], await rootBundle.loadString('assets/fonts/$family/OFL.txt'));
    }
  });
  runApp(const PolicyApp(showSplash: true));
}

class PolicyApp extends StatelessWidget {
  const PolicyApp({super.key, this.showSplash = false});

  /// Animated North American University logo at launch. Off by default so tests start on the app itself.
  final bool showSplash;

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
        home: showSplash ? const SplashOverlay(child: AppShell()) : const AppShell(),
      ),
    );
  }
}
