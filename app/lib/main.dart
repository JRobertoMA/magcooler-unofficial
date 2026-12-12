// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'l10n/app_localizations.dart';
import 'l10n/l10n.dart';
import 'cooler_controller.dart';
import 'status_bridge.dart';
import 'tablet_thermal.dart';
import 'ui/dashboard.dart';
import 'update/update_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const MagCoolerApp());
}

class MagCoolerApp extends StatefulWidget {
  const MagCoolerApp({super.key});

  @override
  State<MagCoolerApp> createState() => _MagCoolerAppState();
}

class _MagCoolerAppState extends State<MagCoolerApp> {
  final controller = CoolerController();
  late final thermal = TabletThermalMonitor(controller);
  late final bridge = StatusBridge(controller, thermal);
  final updates = UpdateController();

  @override
  void initState() {
    super.initState();
    controller.connect();
    updates.init();
  }

  @override
  void dispose() {
    updates.dispose();
    thermal.dispose();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF2EE6C9);
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
      surface: const Color(0xFF0E1214),
    );
    return MaterialApp(
      title: 'MagCooler',
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      localeListResolutionCallback: (locales, _) => resolveLocale(locales),
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: scheme,
        scaffoldBackgroundColor: const Color(0xFF080A0B),
        cardTheme: CardThemeData(
          color: const Color(0xFF12171A),
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFF1E272B)),
          ),
        ),
        sliderTheme: const SliderThemeData(trackHeight: 6),
      ),
      home: Dashboard(controller: controller, bridge: bridge, thermal: thermal, updates: updates),
    );
  }
}
