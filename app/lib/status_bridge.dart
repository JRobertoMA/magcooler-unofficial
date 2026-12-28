// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'cooler_controller.dart';
import 'l10n/l10n.dart';
import 'l10n/labels.dart';
import 'protocol.dart';
import 'tablet_thermal.dart';

/// Comunica el controlador con el lado Android: servicio en primer plano, notificación,
/// burbuja flotante y widget de inicio (ver android/.../CoolerBridge.kt).
class StatusBridge with WidgetsBindingObserver {
  StatusBridge(this.c, this.thermal) {
    WidgetsBinding.instance.addObserver(this);
    _ch.setMethodCallHandler(_onCall);
    c.addListener(_push);
    thermal.addListener(_push);
    _ch.invokeMethod<bool>('getOverlay').then((v) => overlay.value = v ?? false, onError: (_) {});
  }

  static const _ch = MethodChannel('magcooler/status');
  final CoolerController c;
  final TabletThermalMonitor thermal;

  /// Burbuja flotante activada (y con permiso).
  final overlay = ValueNotifier<bool>(false);

  bool _running = false;

  /// Android no dejó iniciar el servicio (p. ej. se conectó con la tablet bloqueada):
  /// se reintenta cuando la app vuelva a estar en pantalla.
  bool _startBlocked = false;
  bool _askedNotifications = false;
  Map<String, Object?>? _last;
  LightMode _lastLit = LightMode.standard;

  bool _overlayPending = false;
  bool _visible = true;

  /// El monitor térmico solo trabaja si alguien ve sus datos: la app en pantalla o la burbuja.
  void _updateThermal() => thermal.active = _visible || (_running && overlay.value);

  Future<void> setOverlay(bool on) async {
    final v = await _ch.invokeMethod<bool>('setOverlay', on) ?? false;
    overlay.value = v;
    _updateThermal();
    // Sin permiso se abre Ajustes; al volver se reintenta (ver didChangeAppLifecycleState).
    _overlayPending = on && !v;
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    // Idioma cambiado (sistema o idioma por app): reenvía los textos a la notificación, burbuja y widget.
    _last = null;
    _push();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _visible = true;
        if (_startBlocked) {
          _startBlocked = false;
          _push();
        }
        // Si se dejó de buscar el cooler (no por decisión del usuario), abrir la app lo reintenta.
        if (c.link == LinkState.idle && !c.userDisconnected) c.connect();
      case AppLifecycleState.hidden || AppLifecycleState.paused || AppLifecycleState.detached:
        _visible = false;
      case AppLifecycleState.inactive:
        break;
    }
    _updateThermal();
    if (state == AppLifecycleState.resumed && _overlayPending) {
      _overlayPending = false;
      _ch.invokeMethod<bool>('setOverlay', true).then((v) => overlay.value = v ?? false);
    }
  }

  void _push() {
    final lm = c.lightMode;
    if (lm != null && lm != LightMode.off) _lastLit = lm;

    if (c.isConnected && !_running && !_startBlocked) {
      _running = true;
      if (!_askedNotifications) {
        _askedNotifications = true;
        _ch.invokeMethod('requestNotifications');
      }
      _startService();
      _updateThermal();
    } else if (_running && (c.link == LinkState.idle || c.link == LinkState.error)) {
      // Desconectado por el usuario o se agotó el minuto de reintentos: se deja de trabajar
      // en segundo plano (sin servicio, notificación ni burbuja).
      _running = false;
      _last = null;
      _ch.invokeMethod('stop');
      _updateThermal();
      return;
    }
    if (!_running) return;

    final work = c.workMode;
    final data = <String, Object?>{
      'link': switch (c.link) {
        LinkState.connected => 'connected',
        LinkState.idle || LinkState.error => 'disconnected',
        _ => 'connecting',
      },
      'cold': c.temperature,
      'hot': c.temperature2,
      'rpm': c.rpm,
      'power': c.power,
      'work': work == null
          ? null
          : work == WorkMode.custom
              ? l10n.workCustomLevel(c.customLevel + 1)
              : work.label,
      'workWire': work?.wire,
      'light': lm?.label,
      'lightWire': lm?.wire,
      'volt': c.voltage,
      // Temperaturas de la tablet redondeadas: así solo se actualiza la burbuja cuando cambian.
      for (final s in [TabletSensor.back, TabletSensor.cpu, TabletSensor.battery])
        s.name: thermal.last?.values[s]?.round(),
      'tstatus': thermal.last?.status ?? 0,
    };
    if (mapEquals(data, _last)) return;
    _last = data;
    _ch.invokeMethod('update', data);
  }

  Future<void> _startService() async {
    try {
      await _ch.invokeMethod('start');
    } on PlatformException catch (e) {
      debugPrint('BR62 servicio no iniciado: ${e.message}');
      _running = false;
      _startBlocked = true;
      _last = null;
      _updateThermal();
    }
  }

  Future<Object?> _onCall(MethodCall call) async {
    switch (call.method) {
      case 'overlay':
        overlay.value = call.arguments == true;
        _updateThermal();
      case 'action':
        _action('${call.arguments}');
    }
    return null;
  }

  Future<void> _work(WorkMode m) async {
    final warning = await c.setWorkMode(m);
    // Desde el widget o la notificación no se ve el aviso de la app: se muestra como toast.
    if (warning != null) _ch.invokeMethod('toast', warning);
  }

  void _action(String cmd) {
    if (cmd == 'connect') {
      if (!c.isConnected) c.connect();
      return;
    }
    if (cmd == 'close') {
      c.disconnect();
      return;
    }
    if (!c.isConnected) return;
    final [kind, arg] = [...cmd.split(':'), ''].take(2).toList();
    switch (kind) {
      case 'work':
        if (arg == 'next') {
          // Mismo ciclo que un toque en el botón del cooler: OC → Smart → Silent → Custom.
          final i = WorkMode.values.indexOf(c.workMode ?? WorkMode.custom);
          _work(WorkMode.values[(i + 1) % WorkMode.values.length]);
        } else {
          final m = WorkMode.fromWire(int.tryParse(arg) ?? -1);
          if (m != null) _work(m);
        }
      case 'light':
        if (c.lightMode == LightMode.off) {
          switch (_lastLit) {
            case LightMode.temperature:
              c.setTemperatureLight(c.temperatureLight);
            case LightMode.macro:
              c.setLightMode(LightMode.macro);
            default:
              c.setStandardLight(c.standardLight);
          }
        } else {
          c.setLightMode(LightMode.off);
        }
    }
  }
}
