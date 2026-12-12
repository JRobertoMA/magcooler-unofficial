// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tablet_thermal.dart';

/// Una línea del gráfico: color y cómo sacar su valor de cada muestra.
class ChartSeries {
  const ChartSeries(this.color, this.value, {this.filled = false});
  final Color color;
  final double? Function(ThermalSample) value;

  /// Relleno degradado bajo la línea (solo para la serie principal).
  final bool filled;
}

/// Gráfico de temperaturas con varias series sobre las muestras de la sesión.
class TempChartPainter extends CustomPainter {
  TempChartPainter({
    required this.samples,
    required this.series,
    required this.grid,
    required this.label,
  });
  final List<ThermalSample> samples;
  final List<ChartSeries> series;
  final Color grid;
  final Color label;

  /// Más separación que esto entre dos muestras = hueco (cooler desconectado, monitor en pausa).
  static const _gap = Duration(seconds: 10);

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 34.0, bottomPad = 16.0;
    final plot = Rect.fromLTWH(leftPad, 6, size.width - leftPad, size.height - 6 - bottomPad);
    // Como mucho ~1 punto por píxel.
    final step = math.max(1, (samples.length / plot.width).ceil());
    final pts = [for (var i = 0; i < samples.length; i += step) samples[i]];
    if (samples.isNotEmpty && pts.last != samples.last) pts.add(samples.last);

    final vals = [
      for (final s in series) [for (final p in pts) s.value(p)],
    ];
    final all = vals.expand((v) => v).whereType<double>();
    var lo = all.isEmpty ? 0.0 : all.reduce(math.min) - 2;
    var hi = all.isEmpty ? 40.0 : all.reduce(math.max) + 2;
    if (hi - lo < 10) hi = lo + 10;
    // Rango múltiplo de 4 para que las 5 marcas del eje sean números enteros.
    lo = lo.floorToDouble();
    hi = lo + ((hi - lo) / 4).ceil() * 4;

    final gp = Paint()
      ..color = grid
      ..strokeWidth = 1;
    final tp = TextPainter(textDirection: TextDirection.ltr);
    for (var i = 0; i <= 4; i++) {
      final y = plot.top + plot.height * i / 4;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gp);
      tp.text = TextSpan(text: (hi - (hi - lo) * i / 4).round().toString(), style: TextStyle(color: label, fontSize: 11));
      tp.layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }
    if (pts.length < 2) return;

    final t0 = pts.first.time, t1 = pts.last.time;
    final span = math.max(1, t1.difference(t0).inMilliseconds);
    double x(DateTime t) => plot.left + plot.width * t.difference(t0).inMilliseconds / span;
    double y(double v) => plot.bottom - plot.height * (v - lo) / (hi - lo);

    for (var k = 0; k < series.length; k++) {
      final s = series[k];
      final v = vals[k];
      final line = Path();
      final fill = Path();
      Offset? first, prev;
      DateTime? prevTime;

      void closeFill() {
        if (s.filled && first != null && prev != null) {
          fill
            ..lineTo(prev!.dx, plot.bottom)
            ..lineTo(first!.dx, plot.bottom)
            ..close();
        }
        first = null;
        prev = null;
      }

      for (var i = 0; i < pts.length; i++) {
        final value = v[i];
        final gap = prevTime != null && pts[i].time.difference(prevTime) > _gap;
        if (value == null || gap) closeFill();
        prevTime = pts[i].time;
        if (value == null) continue;
        final o = Offset(x(pts[i].time), y(value));
        if (prev == null) {
          line.moveTo(o.dx, o.dy);
          if (s.filled) fill.moveTo(o.dx, o.dy);
          first = o;
        } else {
          line.lineTo(o.dx, o.dy);
          if (s.filled) fill.lineTo(o.dx, o.dy);
        }
        prev = o;
      }
      closeFill();

      if (s.filled) {
        canvas.drawPath(
          fill,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [s.color.withValues(alpha: 0.22), s.color.withValues(alpha: 0)],
            ).createShader(plot),
        );
      }
      canvas.drawPath(
        line,
        Paint()
          ..color = s.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = s.filled ? 2.5 : 2
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // Eje de tiempo: inicio del rango y ahora.
    String hm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    for (final (t, align) in [(t0, 0.0), (t1, 1.0)]) {
      tp.text = TextSpan(text: hm(t), style: TextStyle(color: label, fontSize: 11));
      tp.layout();
      tp.paint(canvas, Offset(plot.left + (plot.width - tp.width) * align, plot.bottom + 3));
    }
  }

  @override
  bool shouldRepaint(covariant TempChartPainter old) => true;
}

/// Colores fijos de cada serie (el lado frío usa el color principal de la app).
const coldColor = Color(0xFF2EE6C9);
const hotColor = Color(0xFFFF6E6E);
const sensorColors = {
  TabletSensor.back: Color(0xFFFFA14A),
  TabletSensor.battery: Color(0xFF8AB4FF),
  TabletSensor.cpu: Color(0xFFFF7AC6),
  TabletSensor.gpu: Color(0xFFB388FF),
  TabletSensor.skin: Color(0xFFFFD54F),
  TabletSensor.screen: Color(0xFFA5D6A7),
};
