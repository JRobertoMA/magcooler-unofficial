// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'cooler_controller.dart';

/// Sensores de la tablet que se pueden mostrar.
enum TabletSensor {
  back('Trasera'),
  battery('Batería'),
  cpu('CPU'),
  gpu('GPU'),
  skin('Frontal'),
  screen('Pantalla');

  const TabletSensor(this.label);
  final String label;
}

class ThermalSample {
  ThermalSample(this.time, this.values, this.cooler, this.coolerHot, this.status, this.headroom);
  final DateTime time;
  final Map<TabletSensor, double> values;

  /// Lado frío del cooler en ese momento (si estaba conectado).
  final int? cooler;

  /// Lado caliente del cooler (si estaba conectado).
  final int? coolerHot;
  final int status;
  final double? headroom;
}

/// Resumen de la sesión para un sensor.
class SensorStats {
  SensorStats({
    required this.start,
    required this.current,
    required this.min,
    required this.max,
    required this.stableFor,
  });
  final double start;
  final double current;
  final double min;
  final double max;

  /// Tiempo que lleva el sensor dentro de ±1 °C del valor actual.
  final Duration stableFor;
  double get delta => current - start;
}

/// Registra cada 2 s las temperaturas del dispositivo y del cooler durante la sesión (desde que
/// se abre la app o se reinicia), para ver cuánto ha bajado y cuánto tiempo la mantiene el cooler.
class TabletThermalMonitor extends ChangeNotifier {
  TabletThermalMonitor(this.cooler) {
    active = true;
    _ch.invokeMethod<String>('deviceName').then((n) {
      if (n != null && n.trim().isNotEmpty) {
        deviceName = n.trim();
        notifyListeners();
      }
    }, onError: (_) {});
  }

  static const _ch = MethodChannel('magcooler/status');

  /// 4 h a una muestra cada 2 s.
  static const maxSamples = 7200;

  final CoolerController cooler;
  Timer? _timer;

  /// Nombre del dispositivo tal como lo ve el usuario en Ajustes.
  String deviceName = 'Este dispositivo';

  /// Muestreo activo. Se pausa cuando nadie ve los datos (app en segundo plano y sin burbuja);
  /// la sesión no se borra y el hueco se ve en el gráfico.
  bool get active => _timer != null;
  set active(bool on) {
    if (on == active) return;
    if (on) {
      _tick();
      _timer = Timer.periodic(const Duration(seconds: 2), (_) => _tick());
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }
  final List<ThermalSample> samples = [];
  DateTime sessionStart = DateTime.now();

  /// Sensores que esta tablet deja leer (se descubre con la primera muestra).
  Set<TabletSensor> available = {};
  int readableZones = 0;

  ThermalSample? get last => samples.isEmpty ? null : samples.last;

  void resetSession() {
    samples.clear();
    sessionStart = DateTime.now();
    notifyListeners();
  }

  Future<void> _tick() async {
    Map<Object?, Object?>? m;
    try {
      m = await _ch.invokeMethod<Map<Object?, Object?>>('thermal');
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
    if (m == null) return;
    final values = <TabletSensor, double>{};
    for (final s in TabletSensor.values) {
      final v = m[s.name];
      if (v is num) values[s] = v.toDouble();
    }
    readableZones = (m['zones'] as num?)?.toInt() ?? 0;
    available = {...available, ...values.keys};
    samples.add(ThermalSample(
      DateTime.now(),
      values,
      cooler.isConnected ? cooler.temperature : null,
      cooler.isConnected ? cooler.temperature2 : null,
      (m['status'] as num?)?.toInt() ?? 0,
      (m['headroom'] as num?)?.toDouble(),
    ));
    if (samples.length > maxSamples) samples.removeAt(0);
    notifyListeners();
  }

  SensorStats? stats(TabletSensor s) {
    final pts = [
      for (final x in samples)
        if (x.values[s] != null) (x.time, x.values[s]!),
    ];
    if (pts.isEmpty) return null;
    final vals = pts.map((p) => p.$2);
    final current = pts.last.$2;
    var stableSince = pts.last.$1;
    for (final p in pts.reversed) {
      if ((p.$2 - current).abs() > 1.0) break;
      stableSince = p.$1;
    }
    // Valor inicial = mediana de los primeros 10 s, para que el arranque de la app no lo falsee.
    final first = [
      for (final p in pts)
        if (p.$1.difference(pts.first.$1).inSeconds <= 10) p.$2,
    ]..sort();
    return SensorStats(
      start: first[first.length ~/ 2],
      current: current,
      min: vals.reduce((a, b) => a < b ? a : b),
      max: vals.reduce((a, b) => a > b ? a : b),
      stableFor: pts.last.$1.difference(stableSince),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

const thermalStatusLabels = ['Normal', 'Leve', 'Moderado', 'Severo', 'Crítico', 'Emergencia', 'Apagado'];
