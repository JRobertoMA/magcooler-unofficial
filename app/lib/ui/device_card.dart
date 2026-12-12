// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../tablet_thermal.dart';
import 'common.dart';

/// Temperaturas del dispositivo en la sesión: cuánto han bajado y cuánto tiempo se mantienen.
/// El gráfico está en la tarjeta Estado, junto al cooler.
class DeviceCard extends StatefulWidget {
  const DeviceCard({super.key, required this.monitor, this.compact = false});
  final TabletThermalMonitor monitor;

  /// Horizontal: el sensor se elige en un menú y las estadísticas van en una sola fila,
  /// para dejar el alto al gráfico de la tarjeta Estado.
  final bool compact;

  @override
  State<DeviceCard> createState() => _DeviceCardState();
}

class _DeviceCardState extends State<DeviceCard> {
  /// La trasera es donde va el cooler: lo que más directamente enfría.
  TabletSensor _sensor = TabletSensor.back;

  static const _sensorColor = Color(0xFFFFA14A);
  static const _coolerColor = Color(0xFF2EE6C9);

  static String _dur(Duration d) {
    final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
    if (h > 0) return '${h}h ${m.toString().padLeft(2, '0')}m';
    if (m > 0) return '${m}m ${s.toString().padLeft(2, '0')}s';
    return '${s}s';
  }

  static String _t(double v) => '${v.toStringAsFixed(1)} °C';

  Widget _sensorMenu(List<TabletSensor> avail, ThermalSample? last, ThemeData t, AppLocalizations l) =>
      PopupMenuButton<TabletSensor>(
    tooltip: l.chooseSensor,
    initialValue: _sensor,
    onSelected: (s) => setState(() => _sensor = s),
    itemBuilder: (_) => [
      for (final s in avail)
        PopupMenuItem(value: s, child: Text(last?.values[s] == null ? s.label : '${s.label}  ${_t(last!.values[s]!)}')),
    ],
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        border: Border.all(color: t.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(last?.values[_sensor] == null ? _sensor.label : '${_sensor.label}  ${_t(last!.values[_sensor]!)}'),
          const SizedBox(width: 6),
          const Icon(Icons.arrow_drop_down_rounded),
        ],
      ),
    ),
  );

  static String _thermal(AppLocalizations l, ThermalSample s) {
    final label = thermalStatusLabel(l, s.status);
    return s.headroom == null ? label : '$label · ${(s.headroom! * 100).round()}%';
  }


  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.monitor,
      builder: (context, _) {
        final m = widget.monitor;
        final t = Theme.of(context);
        final l = AppLocalizations.of(context);
        final avail = TabletSensor.values.where(m.available.contains).toList();
        if (avail.isNotEmpty && !avail.contains(_sensor)) _sensor = avail.first;
        final st = m.stats(_sensor);
        final last = m.last;
        final session = DateTime.now().difference(m.sessionStart);
        final muted = t.textTheme.bodySmall?.copyWith(color: t.colorScheme.outline);

        final reset = widget.compact
            ? IconButton(
                tooltip: l.newSession,
                onPressed: m.resetSession,
                icon: const Icon(Icons.restart_alt_rounded),
              )
            : TextButton.icon(
                onPressed: m.resetSession,
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: Text(l.newSession),
              );
        return SectionCard(
          title: m.deviceName ?? l.thisDevice,
          subtitle: widget.compact
              ? '${l.sessionOf(_dur(session))}${last == null ? '' : ' · ${l.thermalStatusValue(_thermal(l, last))}'}'
              : '${l.sessionOf(_dur(session))} · ${l.readableSensors(m.readableZones)}',
          icon: Icons.devices_rounded,
          trailing: widget.compact && avail.isNotEmpty
              ? Row(mainAxisSize: MainAxisSize.min, children: [_sensorMenu(avail, last, t, l), reset])
              : reset,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (avail.isEmpty)
                Text(l.readingSensors, style: muted)
              else if (widget.compact)
                const SizedBox.shrink()
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in avail)
                      ChoiceChip(
                        label: Text(last?.values[s] == null ? s.label : '${s.label} ${_t(last!.values[s]!)}'),
                        selected: s == _sensor,
                        onSelected: (_) => setState(() => _sensor = s),
                      ),
                  ],
                ),
              if (st != null) ...[
                if (!widget.compact) const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _Stat(l.statStart, _t(st.start)),
                    _Stat(
                      l.statChange,
                      '${st.delta > 0 ? '+' : ''}${st.delta.toStringAsFixed(1)} °C',
                      color: st.delta <= -0.5
                          ? _coolerColor
                          : st.delta >= 0.5
                          ? _sensorColor
                          : null,
                    ),
                    _Stat(l.statMin, _t(st.min)),
                    _Stat(l.statMax, _t(st.max)),
                    _Stat(l.statStable, _dur(st.stableFor)),
                    if (last != null && !widget.compact) _Stat(l.thermalStatus, _thermal(l, last)),
                  ],
                ),
                if (!widget.compact) ...[const SizedBox(height: 6), Text(l.thermalHelp, style: muted)],
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, {this.color});
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: 120),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: t.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: t.textTheme.labelSmall?.copyWith(color: t.colorScheme.outline)),
          const SizedBox(height: 3),
          Text(
            value,
            style: t.textTheme.titleMedium?.copyWith(color: color, fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }
}
