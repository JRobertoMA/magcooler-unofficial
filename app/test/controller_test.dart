// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magcooler/ble_link.dart';
import 'package:magcooler/cooler_controller.dart';
import 'package:magcooler/l10n/app_localizations.dart';
import 'package:magcooler/protocol.dart';
import 'package:shared_preferences/shared_preferences.dart';

AppLocalizations es() => lookupAppLocalizations(const Locale('es'));
AppLocalizations en() => lookupAppLocalizations(const Locale('en'));

/// Cooler simulado: contesta a cada consulta con una trama válida del mismo comando.
class FakeBle implements BleTransport {
  BleError? permissionError;
  BleError? connectError;
  final writes = <List<int>>[];
  final _data = StreamController<List<int>>.broadcast();
  final _connection = StreamController<bool>.broadcast();

  void dropLink() => _connection.add(false);

  List<int> _reply(int cmd) => switch (cmd) {
        Cmd.firmware => Br62Commands.withChecksum([0xA5, 0x07, cmd, 0x31, 0x2E, 0x30]), // «1.0»
        Cmd.getWorkMode => Br62Commands.withChecksum([0xA5, 0x06, cmd, WorkMode.silent.wire, 0x00]),
        Cmd.heartbeat => Br62Commands.withChecksum([0xA5, 0x0A, cmd, 5, 30, 0x10, 0x0C, 7, 0]),
        _ => Br62Commands.withChecksum([0xA5, 0x05, cmd, 0x00]),
      };

  @override
  Future<BleAvailability> availability() async => BleAvailability.on;
  @override
  Stream<BleAvailability> get availabilityChanges => const Stream.empty();
  @override
  Future<void> requestPermissions() async {
    if (permissionError != null) throw permissionError!;
  }

  @override
  Future<List<BleDevice>> systemDevices() async => [];
  @override
  Future<BleDevice?> scan(bool Function(BleDevice d) match, Duration timeout) async {
    const d = BleDevice('aa:bb:cc:dd:ee:ff', 'MagCooler 6Pro');
    return match(d) ? d : null;
  }

  @override
  Future<void> stopScan() async {}
  @override
  Future<void> connect(String id, GattProfile profile, Duration timeout) async {
    if (connectError != null) throw connectError!;
  }

  @override
  Future<void> write(List<int> bytes) async {
    writes.add(bytes);
    scheduleMicrotask(() => _data.add(_reply(bytes[2])));
  }

  @override
  Stream<List<int>> get data => _data.stream;
  @override
  Stream<bool> get connection => _connection.stream;
  @override
  Future<void> disconnect() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('conecta y lee el estado del cooler', () async {
    final ble = FakeBle();
    final c = CoolerController(strings: es, ble: ble);
    await c.connect();
    expect(c.link, LinkState.connected);
    expect(c.firmware, '1.0');
    expect(c.workMode, WorkMode.silent);
    expect(c.rpm, 0x0C10);
    expect(c.device?.name, 'MagCooler 6Pro');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('br62_remote_id'), 'aa:bb:cc:dd:ee:ff');
    await c.disconnect();
    c.dispose();
  });

  test('pérdida de conexión → reintento', () async {
    final ble = FakeBle();
    final c = CoolerController(strings: es, ble: ble);
    await c.connect();
    ble.dropLink();
    await Future<void>.delayed(Duration.zero);
    expect(c.link, LinkState.searching);
    expect(c.statusText, startsWith('Conexión perdida. Reintentando en'));
    expect(c.waitingRetry, isTrue);
    await c.disconnect();
    expect(c.waitingRetry, isFalse);
    c.dispose();
  });

  test('permiso denegado → error con aviso de permiso', () async {
    final c = CoolerController(strings: es, ble: FakeBle()..permissionError = BleError(BleErrorCode.permission));
    await c.connect();
    expect(c.link, LinkState.error);
    expect(c.statusText, contains('permiso'));
    c.dispose();
  });

  test('el cooler no responde → mensaje entendible y reintento', () async {
    final c = CoolerController(strings: es, ble: FakeBle()..connectError = BleError(BleErrorCode.timeout));
    await c.connect();
    expect(c.link, LinkState.searching);
    expect(c.statusText, startsWith('El cooler no respondió. Reintentando en'));
    await c.disconnect();
    c.dispose();
  });

  test('servicio ausente → error de modelo distinto, sin reintento', () async {
    final c = CoolerController(strings: es, ble: FakeBle()..connectError = BleError(BleErrorCode.noService));
    await c.connect();
    expect(c.link, LinkState.error);
    expect(c.waitingRetry, isFalse);
    c.dispose();
  });

  test('en inglés: el cooler no responde', () async {
    final c = CoolerController(strings: en, ble: FakeBle()..connectError = BleError(BleErrorCode.timeout));
    await c.connect();
    expect(c.statusText, startsWith("The cooler didn't respond. Retrying in"));
    await c.disconnect();
    c.dispose();
  });
}
