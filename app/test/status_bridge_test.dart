// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magcooler/cooler_controller.dart';
import 'package:magcooler/l10n/app_localizations.dart';
import 'package:magcooler/status_bridge.dart';
import 'package:magcooler/tablet_thermal.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  test('si Android rechaza el servicio, se reintenta solo al volver a la app', () async {
    var blocked = true;
    final calls = <String>[];
    binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('magcooler/status'), (call) async {
      calls.add(call.method);
      if (call.method == 'start' && blocked) throw PlatformException(code: 'error', message: 'not allowed');
      return null;
    });
    int count(String m) => calls.where((x) => x == m).length;

    final c = CoolerController(strings: () => lookupAppLocalizations(const Locale('es')));
    final bridge = StatusBridge(c, TabletThermalMonitor(c));
    c.preview(() => c.link = LinkState.connected);
    await pumpEventQueue();
    expect(count('start'), 1);

    // En segundo plano, los datos nuevos no insisten.
    c.preview(() => c.rpm = 3000);
    await pumpEventQueue();
    expect(count('start'), 1);

    blocked = false;
    bridge.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await pumpEventQueue();
    expect(count('start'), 2);

    c.preview(() => c.rpm = 3100);
    bridge.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await pumpEventQueue();
    expect(count('start'), 2);

    // Al desconectar se para el servicio.
    c.preview(() => c.link = LinkState.idle);
    await pumpEventQueue();
    expect(count('stop'), 1);

    bridge.didChangeAppLifecycleState(AppLifecycleState.paused);
    WidgetsBinding.instance.removeObserver(bridge);
  });
}
