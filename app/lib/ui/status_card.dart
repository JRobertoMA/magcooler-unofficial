// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';

import '../cooler_controller.dart';
import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../tablet_thermal.dart';
import 'common.dart';
import 'temp_chart.dart';

enum _Range {
  m5(Duration(minutes: 5)),
  m30(Duration(minutes: 30)),
  session(null);

  const _Range(this.span);
  final Duration? span;

  String label(AppLocalizations l) => switch (this) { m5 => '5 min', m30 => '30 min', session => l.rangeSession };
}

class StatusCard extends StatefulWidget {
  const StatusCard({super.key, required this.controller, required this.monitor, this.fill = false});
  final CoolerController controller;
  final TabletThermalMonitor monitor;

  /// Horizontal: cabecera compacta y el gráfico ocupa el alto que quede.
  final bool fill;

  @override
  State<StatusCard> createState() => _StatusCardState();
}

class _StatusCardState extends State<StatusCard> {
  _Range _range = _Range.m5;
  bool _hot = false;
  final Set<TabletSensor> _sensors = {TabletSensor.back};

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final t = Theme.of(context);
    final l = AppLocalizations.of(context);
    final temp = c.temperature;
    final metrics = Wrap(spacing: 12, runSpacing: 12, children: [
      _Metric(label: l.metricFan, value: c.rpm == null ? '--' : '${c.rpm} rpm'),
      _Metric(label: l.metricPower, value: c.power == null ? '--' : '${c.power} W'),
      _Metric(
        label: l.metricVoltage,
        value: switch (c.voltage) { null => '--', 0 => l.noFastChargeShort, final v => '$v V' },
        color: c.noFastCharge ? const Color(0xFFFFB74D) : null,
      ),
      _Metric(label: l.hotSide, value: c.temperature2 == null ? '--' : '${c.temperature2} °C'),
    ]);
    if (widget.fill) {
      return SectionCard(
        title: l.statusTitle,
        subtitle: c.chargerSummary,
        icon: Icons.thermostat_rounded,
        trailing: _rangeButton(context),
        expand: true,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
                Text(temp == null ? '--' : '$temp',
                    style: t.textTheme.displayMedium?.copyWith(
                      fontWeight: FontWeight.w300,
                      color: _tempColor(temp),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    )),
                Padding(
                  padding: const EdgeInsets.only(bottom: 10, left: 4),
                  child: Text('°C', style: t.textTheme.titleLarge?.copyWith(color: t.colorScheme.outline)),
                ),
              ]),
              Text(l.coldSide, style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.outline)),
            ]),
            const SizedBox(width: 24),
            Expanded(child: metrics),
          ]),
          const SizedBox(height: 18),
          Expanded(child: _chart(context)),
        ]),
      );
    }
    return SectionCard(
      title: l.statusTitle,
      icon: Icons.thermostat_rounded,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(temp == null ? '--' : '$temp',
              style: t.textTheme.displayLarge?.copyWith(
                fontWeight: FontWeight.w300,
                color: _tempColor(temp),
                fontFeatures: const [FontFeature.tabularFigures()],
              )),
          Padding(
            padding: const EdgeInsets.only(bottom: 14, left: 4),
            child: Text('°C', style: t.textTheme.headlineSmall?.copyWith(color: t.colorScheme.outline)),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(l.coldSidePeltier,
                style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.outline)),
          ),
        ]),
        const SizedBox(height: 12),
        metrics,
        if (c.chargerSummary != null) ...[
          const SizedBox(height: 10),
          Text(c.chargerSummary!,
              style: t.textTheme.bodySmall?.copyWith(
                  color: c.noFastCharge ? const Color(0xFFFFB74D) : t.colorScheme.outline)),
        ],
        const SizedBox(height: 24),
        _chart(context),
      ]),
    );
  }

  Widget _chart(BuildContext context) {
    final t = Theme.of(context);
    final l = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: widget.monitor,
      builder: (context, _) {
        final m = widget.monitor;
        final from = _range.span == null ? null : DateTime.now().subtract(_range.span!);
        final samples = from == null ? m.samples : m.samples.where((s) => s.time.isAfter(from)).toList();
        final avail = TabletSensor.values.where(m.available.contains);
        Widget chip(String label, Color color, bool on, ValueChanged<bool>? onChanged) => FilterChip(
              avatar: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              label: Text(label),
              selected: on,
              showCheckmark: false,
              visualDensity: widget.fill ? VisualDensity.compact : null,
              materialTapTargetSize: widget.fill ? MaterialTapTargetSize.shrinkWrap : null,
              onSelected: onChanged,
            );
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // En horizontal el selector de rango va en la cabecera de la tarjeta.
          if (!widget.fill) ...[
            Row(children: [
              Text(l.temperatures, style: t.textTheme.labelLarge?.copyWith(color: t.colorScheme.outline)),
              const Spacer(),
              _rangeButton(context),
            ]),
            const SizedBox(height: 10),
          ],
          Wrap(spacing: 8, runSpacing: 8, children: [
            // El lado frío siempre se muestra: es la referencia del cooler.
            chip(l.coldSide, coldColor, true, (_) {}),
            chip(l.hotSide, hotColor, _hot, (v) => setState(() => _hot = v)),
            for (final s in avail)
              chip(s.label, sensorColors[s]!, _sensors.contains(s),
                  (v) => setState(() => v ? _sensors.add(s) : _sensors.remove(s))),
          ]),
          const SizedBox(height: 10),
          _sized(
            CustomPaint(
              painter: TempChartPainter(
                samples: samples,
                series: [
                  for (final s in avail)
                    if (_sensors.contains(s)) ChartSeries(sensorColors[s]!, (x) => x.values[s]),
                  if (_hot) ChartSeries(hotColor, (x) => x.coolerHot?.toDouble()),
                  ChartSeries(coldColor, (x) => x.cooler?.toDouble(), filled: true),
                ],
                grid: t.colorScheme.outlineVariant.withValues(alpha: 0.35),
                label: t.colorScheme.outline,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ]);
      },
    );
  }

  Widget _rangeButton(BuildContext context) => SegmentedButton<_Range>(
        segments: [for (final r in _Range.values) ButtonSegment(value: r, label: Text(r.label(AppLocalizations.of(context))))],
        selected: {_range},
        showSelectedIcon: false,
        style: const ButtonStyle(visualDensity: VisualDensity.compact),
        onSelectionChanged: (v) => setState(() => _range = v.first),
      );

  /// Alto fijo en vertical; en horizontal, todo el que quede (mínimo 140).
  Widget _sized(Widget chart) => widget.fill
      ? Expanded(child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 140), child: chart))
      : SizedBox(height: 220, child: chart);

  static Color? _tempColor(int? t) {
    if (t == null) return null;
    if (t <= 5) return const Color(0xFF6FC3FF);
    if (t <= 20) return const Color(0xFF2EE6C9);
    if (t <= 32) return const Color(0xFFFFC857);
    return const Color(0xFFFF6B6B);
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, this.color});
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: 130),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: t.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: t.textTheme.labelSmall?.copyWith(color: t.colorScheme.outline)),
        const SizedBox(height: 4),
        Text(value,
            style: t.textTheme.titleMedium?.copyWith(
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()])),
      ]),
    );
  }
}
