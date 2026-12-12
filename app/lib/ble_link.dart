// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:async';
import 'dart:typed_data';

import 'package:universal_ble/universal_ble.dart' as ub;

/// Capa propia sobre la librería Bluetooth: el resto de la app solo conoce estos tipos.
/// Cambiar de librería (o pasar a Bluetooth nativo) solo toca [UniversalBleTransport].

enum BleAvailability { unsupported, unauthorized, off, on }

enum BleErrorCode { timeout, noService, permission, off, failed }

class BleError implements Exception {
  BleError(this.code, [this.detail = '']);
  final BleErrorCode code;
  final String detail;

  @override
  String toString() => 'BleError(${code.name}${detail.isEmpty ? '' : ': $detail'})';
}

class BleDevice {
  const BleDevice(this.id, this.name);

  /// En Android, la dirección MAC.
  final String id;
  final String name;

  bool sameId(String? other) => other != null && other.toLowerCase() == id.toLowerCase();
}

/// Servicio GATT con una característica de notificación (entrada) y otra de escritura (salida).
class GattProfile {
  const GattProfile({required this.service, required this.notify, required this.write});
  final String service;
  final String notify;
  final String write;
}

abstract class BleTransport {
  Future<BleAvailability> availability();
  Stream<BleAvailability> get availabilityChanges;

  /// Lanza [BleError] con [BleErrorCode.permission] si el usuario los niega.
  Future<void> requestPermissions();

  /// Dispositivos que el sistema ya tiene conectados.
  Future<List<BleDevice>> systemDevices();

  /// Escanea hasta encontrar un dispositivo que cumpla [match] o agotar [timeout] (devuelve null).
  Future<BleDevice?> scan(bool Function(BleDevice d) match, Duration timeout);
  Future<void> stopScan();

  /// Conecta, pide MTU grande, busca el servicio y activa las notificaciones.
  /// Lanza [BleError] ([BleErrorCode.timeout], [BleErrorCode.noService], [BleErrorCode.failed]).
  Future<void> connect(String id, GattProfile profile, Duration timeout);

  /// Escritura sin respuesta en la característica de salida.
  Future<void> write(List<int> bytes);

  /// Notificaciones de la característica de entrada.
  Stream<List<int>> get data;

  /// `false` cuando se pierde la conexión.
  Stream<bool> get connection;

  Future<void> disconnect();
}

class UniversalBleTransport implements BleTransport {
  final _data = StreamController<List<int>>.broadcast();
  final _connection = StreamController<bool>.broadcast();
  String? _id;
  GattProfile? _profile;
  StreamSubscription<Uint8List>? _valueSub;
  StreamSubscription<bool>? _connSub;

  static BleAvailability _availability(ub.AvailabilityState s) => switch (s) {
        ub.AvailabilityState.poweredOn => BleAvailability.on,
        ub.AvailabilityState.unsupported => BleAvailability.unsupported,
        ub.AvailabilityState.unauthorized => BleAvailability.unauthorized,
        _ => BleAvailability.off,
      };

  static BleError _error(Object e) {
    if (e is BleError) return e;
    if (e is TimeoutException) return BleError(BleErrorCode.timeout, '$e');
    if (e is ub.UniversalBleException) {
      final code = switch (e.code) {
        ub.UniversalBleErrorCode.connectionTimeout || ub.UniversalBleErrorCode.operationTimeout => BleErrorCode.timeout,
        ub.UniversalBleErrorCode.bluetoothNotAllowed || ub.UniversalBleErrorCode.bluetoothUnauthorized =>
          BleErrorCode.permission,
        ub.UniversalBleErrorCode.bluetoothNotEnabled || ub.UniversalBleErrorCode.bluetoothNotAvailable =>
          BleErrorCode.off,
        ub.UniversalBleErrorCode.serviceNotFound || ub.UniversalBleErrorCode.characteristicNotFound =>
          BleErrorCode.noService,
        _ => BleErrorCode.failed,
      };
      return BleError(code, '${e.code.name}: ${e.message}');
    }
    return BleError(BleErrorCode.failed, '$e');
  }

  @override
  Future<BleAvailability> availability() async => _availability(await ub.UniversalBle.getBluetoothAvailabilityState());

  @override
  Stream<BleAvailability> get availabilityChanges => ub.UniversalBle.availabilityStream.map(_availability);

  @override
  Future<void> requestPermissions() async {
    try {
      await ub.UniversalBle.requestPermissions();
    } catch (e) {
      throw BleError(BleErrorCode.permission, '$e');
    }
  }

  @override
  Future<List<BleDevice>> systemDevices() async {
    final list = await ub.UniversalBle.getSystemDevices();
    return [for (final d in list) BleDevice(d.deviceId, d.name ?? '')];
  }

  @override
  Future<BleDevice?> scan(bool Function(BleDevice d) match, Duration timeout) async {
    final found = Completer<BleDevice?>();
    final sub = ub.UniversalBle.scanStream.listen((d) {
      final dev = BleDevice(d.deviceId, d.name ?? '');
      if (!found.isCompleted && match(dev)) found.complete(dev);
    });
    try {
      await ub.UniversalBle.startScan();
      return await found.future.timeout(timeout, onTimeout: () => null);
    } catch (e) {
      throw _error(e);
    } finally {
      await sub.cancel();
      await stopScan();
    }
  }

  @override
  Future<void> stopScan() async {
    try {
      await ub.UniversalBle.stopScan();
    } catch (_) {}
  }

  @override
  Future<void> connect(String id, GattProfile profile, Duration timeout) async {
    await _release();
    _id = id;
    _profile = profile;
    try {
      await ub.UniversalBle.connect(id, timeout: timeout);
      final services = await ub.UniversalBle.discoverServices(id);
      final svc = services.where((s) => ub.BleUuidParser.compareStrings(s.uuid, profile.service)).firstOrNull;
      bool has(String uuid) => svc?.characteristics.any((c) => ub.BleUuidParser.compareStrings(c.uuid, uuid)) ?? false;
      if (svc == null || !has(profile.notify) || !has(profile.write)) {
        throw BleError(BleErrorCode.noService);
      }
      // Paquetes largos (PixelCanvas): MTU grande si el sistema lo permite.
      try {
        await ub.UniversalBle.requestMtu(id, 512);
      } catch (_) {}

      _valueSub = ub.UniversalBle.characteristicValueStream(id, profile.notify, serviceId: profile.service)
          .listen(_data.add);
      await ub.UniversalBle.subscribeNotifications(id, profile.service, profile.notify);
      _connSub = ub.UniversalBle.connectionStream(id).listen(_connection.add);
    } catch (e) {
      await disconnect();
      throw _error(e);
    }
  }

  @override
  Future<void> write(List<int> bytes) async {
    final id = _id, p = _profile;
    if (id == null || p == null) throw BleError(BleErrorCode.failed, 'not connected');
    try {
      await ub.UniversalBle.write(id, p.service, p.write, Uint8List.fromList(bytes), withoutResponse: true);
    } catch (e) {
      throw _error(e);
    }
  }

  @override
  Stream<List<int>> get data => _data.stream;

  @override
  Stream<bool> get connection => _connection.stream;

  Future<void> _release() async {
    await _valueSub?.cancel();
    await _connSub?.cancel();
    _valueSub = null;
    _connSub = null;
  }

  @override
  Future<void> disconnect() async {
    final id = _id;
    await _release();
    _id = null;
    _profile = null;
    if (id == null) return;
    try {
      await ub.UniversalBle.disconnect(id);
    } catch (_) {}
  }
}
