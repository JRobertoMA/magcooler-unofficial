// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ble_link.dart';
import 'l10n/app_localizations.dart';
import 'l10n/l10n.dart';
import 'l10n/labels.dart';
import 'protocol.dart';

enum LinkState { idle, searching, connecting, connected, error }

class _Request {
  _Request(this.bytes, this.expect);
  final List<int> bytes;
  final int expect;
  final completer = Completer<Frame?>();
}

class CoolerController extends ChangeNotifier {
  CoolerController({BleTransport? ble, AppLocalizations Function()? strings})
      : ble = ble ?? UniversalBleTransport(),
        _strings = strings ?? (() => l10n);

  final AppLocalizations Function() _strings;
  AppLocalizations get _l => _strings();

  static const _prefKey = 'br62_remote_id';
  static const _profile = GattProfile(service: Br62Uuids.service, notify: Br62Uuids.notify, write: Br62Uuids.write);

  final BleTransport ble;

  LinkState link = LinkState.idle;
  String? statusText;
  BleDevice? device;

  // Estado del cooler
  String? firmware;
  int? temperature;
  int? temperature2;
  int? rpm;
  int? power;
  int? voltage;
  WorkMode? workMode;
  int customLevel = 2;
  LightMode? lightMode;
  StandardLight standardLight = StandardLight.defaults;
  TemperatureLight temperatureLight = TemperatureLight.defaults;
  String? lastError;
  bool? desktopMode;
  /// Apagado programado en pasos de 30 min (0 = desactivado).
  int? shutdownSteps;
  /// Primer fotograma de la animación PixelCanvas guardada (lo único que devuelve `14 02`).
  PixelFrame? pixelCanvas;
  bool? screenOn;
  bool? screenSaver;
  int? wallpaper;
  List<ScreenParam>? screenParams;
  bool? lowTempProtection;
  int? lowTempThreshold;
  final List<String> log = [];

  bool _ready = false;
  StreamSubscription<List<int>>? _rxSub;
  StreamSubscription<bool>? _connSub;
  Timer? _heartbeat;
  final Queue<_Request> _queue = Queue();

  /// Órdenes pedidas durante la subida de una imagen: esperan a que termine para no
  /// colarse entre sus paquetes.
  final Queue<_Request> _held = Queue();
  bool _uploading = false;
  _Request? _inFlight;
  bool _pumping = false;
  bool _userDisconnect = false;

  bool get uploadingImage => _uploading;

  bool get isConnected => link == LinkState.connected;
  bool get userDisconnected => _userDisconnect;

  // ---------------------------------------------------------------- conexión

  /// Tiempo máximo buscando el cooler antes de rendirse (y dejar de trabajar en segundo plano).
  static const retryWindow = Duration(minutes: 1);
  static const _retryDelays = [3, 5, 10, 20];

  Timer? _retryTimer;
  DateTime? _retryUntil;
  int _retryCount = 0;
  bool _attempting = false;

  /// Esperando para reintentar (se puede forzar con [connect] o cancelar con [disconnect]).
  bool get waitingRetry => _retryTimer != null;

  /// Conexión pedida por el usuario (botón, widget, burbuja): empieza una ventana de reintentos nueva.
  Future<void> connect() async {
    _userDisconnect = false;
    _resetRetry();
    await _attempt();
  }

  void _resetRetry() {
    _retryTimer?.cancel();
    _retryTimer = null;
    _retryUntil = null;
    _retryCount = 0;
  }

  Future<void> _attempt() async {
    if (_attempting || isConnected) return;
    _attempting = true;
    try {
      try {
        await ble.requestPermissions();
      } on BleError {
        return _fail(_l.connPermissionMissing);
      }
      final av = await ble.availability();
      if (av == BleAvailability.unsupported) return _fail(_l.connBleUnsupported);
      if (av != BleAvailability.on) {
        _set(LinkState.searching, _l.connWaitingBluetooth);
        await ble.availabilityChanges
            .where((s) => s == BleAvailability.on)
            .first
            .timeout(const Duration(seconds: 20));
      }
      final target = await _findDevice();
      if (_userDisconnect) return;
      if (target == null) return _scheduleRetry(_l.connNotFound);
      await _connectTo(target);
    } catch (e) {
      // El detalle técnico solo va al registro; al usuario, un mensaje entendible.
      _log('error de conexión: $e');
      await ble.disconnect();
      if (e is BleError && e.code == BleErrorCode.noService) {
        return _fail(_l.connNoService);
      }
      _scheduleRetry(switch (e) {
        BleError(code: BleErrorCode.timeout) => _l.connNoResponse,
        BleError(code: BleErrorCode.off) || TimeoutException() => _l.connBluetoothOff,
        _ => _l.connFailed,
      });
    } finally {
      _attempting = false;
    }
  }

  /// Reintenta con espera creciente mientras no se pase de [retryWindow]; después se rinde
  /// (estado idle «Cooler no disponible») para que la app deje de trabajar en segundo plano.
  void _scheduleRetry(String why) {
    if (_userDisconnect) return;
    final now = DateTime.now();
    _retryUntil ??= now.add(retryWindow);
    final wait = Duration(seconds: _retryDelays[_retryCount.clamp(0, _retryDelays.length - 1)]);
    if (now.add(wait).isAfter(_retryUntil!)) {
      _resetRetry();
      _set(LinkState.idle, _l.connUnavailable(why));
      return;
    }
    _retryCount++;
    _set(LinkState.searching, _l.connRetryIn(why, wait.inSeconds));
    _retryTimer = Timer(wait, () {
      _retryTimer = null;
      if (!_userDisconnect) _attempt();
    });
  }

  Future<BleDevice?> _findDevice() async {
    _set(LinkState.searching, _l.connSearching);
    final prefs = await SharedPreferences.getInstance();
    final savedId = prefs.getString(_prefKey);

    bool matches(BleDevice d) => d.sameId(savedId) || coolerNameKeywords.any((k) => d.name.contains(k));

    // 1) Ya conectado al sistema (p. ej. tras reiniciar la app).
    try {
      final hit = (await ble.systemDevices()).where(matches).firstOrNull;
      if (hit != null) return hit;
    } catch (_) {}

    // 2) Escaneo.
    return ble.scan(matches, const Duration(seconds: 12));
  }

  Future<void> _connectTo(BleDevice d) async {
    device = d;
    _set(LinkState.connecting, _l.connConnectingTo(d.name.isEmpty ? d.id : d.name));

    await _rxSub?.cancel();
    _rxSub = ble.data.listen(_onData);
    await ble.connect(d.id, _profile, const Duration(seconds: 25));

    await _connSub?.cancel();
    _connSub = ble.connection.listen((connected) {
      if (!connected && link == LinkState.connected) _onLinkLost();
    });
    _ready = true;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, d.id);

    _resetRetry();
    _set(LinkState.connected, _l.connConnected);
    await refreshAll();
    _heartbeat?.cancel();
    _heartbeat = Timer.periodic(const Duration(seconds: 2), (_) {
      if (isConnected && !_uploading && _queue.isEmpty) _send(Br62Commands.heartbeat(), Cmd.heartbeat);
    });
  }

  Future<void> disconnect() async {
    _userDisconnect = true;
    _resetRetry();
    _heartbeat?.cancel();
    _ready = false;
    await ble.stopScan();
    await ble.disconnect();
    _set(LinkState.idle, _l.connDisconnected);
  }

  void _onLinkLost() {
    _heartbeat?.cancel();
    _ready = false;
    _failPending();
    unawaited(ble.disconnect()); // libera el GATT antes de reintentar
    if (_userDisconnect) return;
    _scheduleRetry(_l.connLost);
  }

  Future<void> refreshAll() async {
    await Future.wait([
      _send(Br62Commands.firmware(), Cmd.firmware),
      _send(Br62Commands.getWorkMode(), Cmd.getWorkMode),
      _send(Br62Commands.getLightMode(), Cmd.getLightMode),
      _send(Br62Commands.getLightParams(LightMode.standard), Cmd.getLightParams),
      _send(Br62Commands.getLightParams(LightMode.temperature), Cmd.getLightParams),
      _send(Br62Commands.getLightParams(LightMode.macro), Cmd.getLightParams),
      _send(Br62Commands.getDesktop(), Cmd.getDesktop),
      _send(Br62Commands.getShutdown(), Cmd.getShutdown),
      _send(Br62Commands.getProtect(), Cmd.getProtect),
      _send(Br62Commands.getProtectVal(), Cmd.getProtectVal),
      _send(Br62Commands.getScreen(), Cmd.getScreen),
      _send(Br62Commands.getWallpaper(), Cmd.getWallpaper),
      _send(Br62Commands.getScreenParams(), Cmd.getScreenParams),
      _send(Br62Commands.heartbeat(), Cmd.heartbeat),
    ]);
  }

  // ------------------------------------------------------------- acciones UI

  /// Cambia estado local sin enviar nada (p. ej. mientras se arrastra un slider).
  void preview(void Function() mutate) {
    mutate();
    notifyListeners();
  }

  /// Voltaje mínimo del cargador para el nivel Custom 5 (misma regla que la app oficial).
  static const maxLevelVoltage = 15;

  /// Sin USB-PD el cooler marca 0 V, se queda en 7 W y solo acepta Silencioso (ver PROTOCOL.md).
  bool get noFastCharge => voltage == 0;

  /// Qué permite el cargador conectado al cooler, según el voltaje que negoció.
  String? get chargerSummary => switch (voltage) {
        null => null,
        0 => _l.chargerNoFastCharge,
        final v when v >= maxLevelVoltage => _l.chargerAllModes,
        _ => _l.chargerUpToLevel4(maxLevelVoltage),
      };

  /// Devuelve el aviso para el usuario si el modo no quedó como se pidió.
  Future<String?> setWorkMode(WorkMode m, [int? level]) async {
    if (level != null) customLevel = level;
    final v = voltage;
    if (noFastCharge && m != WorkMode.silent) {
      // El cooler lo rechazaría (o lo aceptaría unos segundos y volvería solo a Silencioso).
      lastError = _l.warnNoFastCharge;
      notifyListeners();
      return lastError;
    }
    String? warning;
    if (m == WorkMode.custom && customLevel >= 4 && v != null && v < maxLevelVoltage) {
      customLevel = 3;
      warning = lastError = _l.warnLevel5NeedsVolts(v, maxLevelVoltage);
    }
    workMode = m;
    notifyListeners();
    final ack = await _send(Br62Commands.setWorkMode(m, customLevel), Cmd.setWorkMode);
    if (ack != null && ack.status != 0) {
      // Con un cargador débil el cooler se pasa solo a Silencioso y rechaza los demás modos.
      // Se vuelve a leer el modo real para no mostrar uno que no está activo.
      warning = lastError = v != null && v < maxLevelVoltage
          ? _l.warnModeRejectedPower(m.labelFor(_l), v)
          : _l.warnModeRejected(m.labelFor(_l));
      notifyListeners();
      await _send(Br62Commands.getWorkMode(), Cmd.getWorkMode);
    }
    return warning;
  }

  Future<void> setLightMode(LightMode m) async {
    lightMode = m;
    notifyListeners();
    await _send(Br62Commands.setLightMode(m), Cmd.setLightMode);
  }

  /// El comando 0x12 también activa el modo estándar (así lo hace la app oficial).
  Future<void> setStandardLight(StandardLight l) async {
    standardLight = l;
    lightMode = LightMode.standard;
    notifyListeners();
    await _send(Br62Commands.setStandardLight(l), Cmd.setLightParams);
  }

  /// El comando 0x12 sub-tipo 01 también activa el modo por temperatura.
  Future<void> setTemperatureLight(TemperatureLight t) async {
    temperatureLight = t;
    lightMode = LightMode.temperature;
    notifyListeners();
    await _send(Br62Commands.setTemperatureLight(t), Cmd.setLightParams);
  }

  Future<void> setDesktopMode(bool on) async {
    desktopMode = on;
    notifyListeners();
    await _send(Br62Commands.setDesktop(on), Cmd.setDesktop);
  }

  Future<void> setShutdown(int steps) async {
    final prev = shutdownSteps;
    shutdownSteps = steps;
    notifyListeners();
    final ack = await _send(Br62Commands.setShutdown(steps), Cmd.setShutdown);
    if (ack == null || ack.status != 0) {
      shutdownSteps = prev;
      notifyListeners();
    }
  }

  Future<void> setLowTempProtection(bool on) async {
    lowTempProtection = on;
    notifyListeners();
    await _send(Br62Commands.setProtect(on), Cmd.setProtect);
  }

  Future<void> setLowTempThreshold(int celsius) async {
    lowTempThreshold = celsius;
    notifyListeners();
    await _send(Br62Commands.setProtectVal(celsius), Cmd.setProtectVal);
  }

  Future<void> setScreen({bool? on, bool? saver}) async {
    screenOn = on ?? screenOn ?? true;
    screenSaver = saver ?? screenSaver ?? true;
    notifyListeners();
    await _send(Br62Commands.setScreen(on: screenOn!, saver: screenSaver!), Cmd.setScreen);
  }

  Future<void> setWallpaper(int id) async {
    wallpaper = id;
    notifyListeners();
    await _send(Br62Commands.setWallpaper(id), Cmd.setWallpaper);
  }

  /// Sube una imagen (ver [ScreenImage.fromRgba]) y la pone de fondo. [onProgress] va de 0 a 1.
  /// Si falla un paquete se detiene: el cooler no llega a cambiar de fondo.
  Future<bool> uploadScreenImage(Uint8List rgb565, {void Function(double progress)? onProgress}) async {
    if (_uploading || !_ready) return false;
    final packets = Br62Commands.imagePackets(rgb565);
    _uploading = true;
    notifyListeners();
    Future<bool> step(List<int> bytes, int cmd) async {
      final ack = await _send(bytes, cmd, upload: true);
      return ack != null && ack.status == 0;
    }

    var ok = false;
    try {
      ok = await step(Br62Commands.setImageInfo(), Cmd.setImageInfo);
      for (var i = 0; ok && i < packets.length; i++) {
        ok = await step(packets[i], Cmd.imageData);
        if (ok) onProgress?.call((i + 1) / packets.length);
      }
      ok = ok && await step(Br62Commands.setWallpaper(Wallpaper.custom), Cmd.setWallpaper);
      if (ok) wallpaper = Wallpaper.custom;
    } finally {
      _uploading = false;
      _queue.addAll(_held);
      _held.clear();
      _pump();
      notifyListeners();
    }
    return ok;
  }

  Future<void> setScreenParams(List<ScreenParam> order) async {
    screenParams = order;
    notifyListeners();
    await _send(Br62Commands.setScreenParams(order), Cmd.setScreenParams);
  }

  /// Envía la animación fotograma a fotograma (esperando cada confirmación) y activa el modo.
  Future<bool> applyPixelCanvas(List<PixelFrame> frames) async {
    for (final f in Br62Commands.setPixelCanvas(frames)) {
      final ack = await _send(f, Cmd.setLightParams);
      if (ack == null || ack.status != 0) {
        lastError = _l.warnPixelRejected;
        notifyListeners();
        return false;
      }
    }
    pixelCanvas = frames.first.copy();
    await setLightMode(LightMode.macro);
    return true;
  }

  // ------------------------------------------------------------ cola / I/O

  Future<Frame?> _send(List<int> bytes, int expect, {bool upload = false}) {
    if (!_ready) return Future.value(null);
    final r = _Request(bytes, expect);
    if (_uploading && !upload) {
      _held.add(r);
      return r.completer.future;
    }
    _queue.add(r);
    _pump();
    return r.completer.future;
  }

  Future<void> _pump() async {
    if (_pumping) return;
    _pumping = true;
    while (_queue.isNotEmpty && _ready) {
      final r = _queue.removeFirst();
      _inFlight = r;
      try {
        // Los paquetes de imagen llenarían el registro: solo se anota el primero.
        if (r.expect != Cmd.imageData) {
          _log('→ ${hex(r.bytes)}');
        } else if (r.bytes[4] == 0x80) {
          _log('→ imagen: ${r.bytes[3]} paquetes');
        }
        await ble.write(r.bytes);
        await r.completer.future.timeout(const Duration(milliseconds: 1500), onTimeout: () {
          _log('× sin respuesta a ${r.expect.toRadixString(16)}');
          if (!r.completer.isCompleted) r.completer.complete(null);
          return null;
        });
      } catch (e) {
        _log('error al escribir: $e');
        if (!r.completer.isCompleted) r.completer.complete(null);
      }
      _inFlight = null;
    }
    _pumping = false;
  }

  void _failPending() {
    for (final r in [?_inFlight, ..._queue, ..._held]) {
      if (!r.completer.isCompleted) r.completer.complete(null);
    }
    _queue.clear();
    _held.clear();
  }

  void _onData(List<int> data) {
    for (final f in parseFrames(data)) {
      if (f.cmd != Cmd.heartbeat && f.cmd != Cmd.imageData) _log('← $f');
      _handle(f);
      final r = _inFlight;
      if (r != null && r.expect == f.cmd && !r.completer.isCompleted) {
        r.completer.complete(f);
      }
    }
  }

  void clearError() {
    lastError = null;
    notifyListeners();
  }

  void _handle(Frame f) {
    if (Cmd.setters.contains(f.cmd)) {
      if (f.status != 0) {
        lastError = _l.warnCommandRejected(f.cmd.toRadixString(16), f.status);
        _log(lastError!);
        notifyListeners();
      }
      return;
    }
    switch (f.cmd) {
      case Cmd.firmware:
        firmware = String.fromCharCodes(f.bytes.sublist(3, f.bytes.length - 1)
            .where((c) => c >= 0x20 && c < 0x7f));
        if (firmware!.isEmpty) firmware = hex(f.bytes.sublist(3, f.bytes.length - 1));
      case Cmd.heartbeat:
        temperature = f.s8(3);
        temperature2 = f.s8(4);
        rpm = f[5] | (f[6] << 8);
        power = f[7];
        voltage = f[8];
      case Cmd.getWorkMode:
        workMode = WorkMode.fromWire(f[3]);
        if (workMode == WorkMode.custom) customLevel = f[4].clamp(0, 4);
      case Cmd.getLightMode:
        lightMode = LightMode.fromWire(f[3]) ?? lightMode;
      case Cmd.lightModeEvent:
        // Botón físico: trae el modo nuevo y, salvo «apagado», sus parámetros.
        lightMode = LightMode.fromWire(f[3]) ?? lightMode;
        if (f.bytes.length > 6) _applyLightParams(f);
      case Cmd.getLightParams:
        _applyLightParams(f);
      case Cmd.getDesktop:
        desktopMode = f[3] == 1;
      case Cmd.getShutdown:
        shutdownSteps = f[3];
      case Cmd.getProtect:
        lowTempProtection = f[3] == 1;
      case Cmd.getProtectVal:
        lowTempThreshold = f.s8(3);
      case Cmd.getScreen:
        screenOn = f[3] == 1;
        screenSaver = f[4] == 1;
      case Cmd.getWallpaper:
        wallpaper = f[3];
      case Cmd.getScreenParams:
        screenParams = parseScreenParams(f);
    }
    notifyListeners();
  }

  void _applyLightParams(Frame f) {
    switch (f[3]) {
      case 0:
        standardLight = parseStandardLight(f);
      case 1:
        temperatureLight = parseTemperatureLight(f);
      case 2:
        pixelCanvas = parsePixelFrame(f);
    }
  }

  // ---------------------------------------------------------------- helpers

  void _log(String s) {
    final t = DateTime.now();
    final ts = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:'
        '${t.second.toString().padLeft(2, '0')}';
    log.add('$ts  $s');
    if (log.length > 300) log.removeAt(0);
    debugPrint('BR62 $s');
  }

  void _set(LinkState s, String? text) {
    link = s;
    statusText = text;
    notifyListeners();
  }

  void _fail(String msg) => _set(LinkState.error, msg);

  @override
  void dispose() {
    _retryTimer?.cancel();
    _heartbeat?.cancel();
    _rxSub?.cancel();
    _connSub?.cancel();
    super.dispose();
  }
}
