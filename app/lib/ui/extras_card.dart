// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';

import '../cooler_controller.dart';
import '../protocol.dart';
import 'common.dart';

class ExtrasCard extends StatelessWidget {
  const ExtrasCard({super.key, required this.controller});
  final CoolerController controller;

  /// Atajos de la app oficial, en pasos de 30 min.
  static const _presets = [1, 2, 4, 6];

  static String _duration(int steps) {
    final m = steps * Shutdown.minutesPerStep;
    if (m < 60) return '$m min';
    return m % 60 == 0 ? '${m ~/ 60} h' : '${m ~/ 60} h ${m % 60} min';
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final t = Theme.of(context);
    final steps = c.shutdownSteps;
    final valueStyle = t.textTheme.titleSmall?.copyWith(color: t.colorScheme.primary);
    return SectionCard(
      title: 'Opciones',
      icon: Icons.settings_rounded,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SettingRow(
          label: 'Modo escritorio',
          subtitle: 'Luz y ventilador sin la placa Peltier',
          control: Switch(
            value: c.desktopMode ?? false,
            onChanged: c.desktopMode == null ? null : c.setDesktopMode,
          ),
        ),
        const Divider(height: 24),
        SettingRow(
          label: 'Protección por baja temperatura',
          subtitle: 'Limita lo que enfría el Peltier para evitar condensación',
          control: Switch(
            value: c.lowTempProtection ?? false,
            onChanged: c.lowTempProtection == null ? null : c.setLowTempProtection,
          ),
        ),
        if (c.lowTempProtection == true && c.lowTempThreshold != null) ...[
          const SizedBox(height: 8),
          Row(children: [
            Text('Temperatura mínima', style: t.textTheme.bodyMedium),
            const Spacer(),
            Text('${c.lowTempThreshold} °C', style: valueStyle),
          ]),
          Slider(
            value: c.lowTempThreshold!.clamp(Protection.minTemp, Protection.maxTemp).toDouble(),
            min: Protection.minTemp.toDouble(),
            max: Protection.maxTemp.toDouble(),
            divisions: Protection.maxTemp - Protection.minTemp,
            label: '${c.lowTempThreshold} °C',
            onChanged: (v) => c.preview(() => c.lowTempThreshold = v.round()),
            onChangeEnd: (v) => c.setLowTempThreshold(v.round()),
          ),
        ],
        const Divider(height: 24),
        SettingRow(
          label: 'Apagado programado',
          subtitle: steps == null
              ? 'Leyendo…'
              : steps == 0
                  ? 'Desactivado'
                  : 'Se apagará tras ${_duration(steps)}',
          control: Switch(
            value: (steps ?? 0) > 0,
            onChanged: steps == null ? null : (on) => c.setShutdown(on ? 2 : 0),
          ),
        ),
        if ((steps ?? 0) > 0) ...[
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final p in _presets)
              ChoiceChip(
                label: Text(_duration(p)),
                selected: steps == p,
                onSelected: (_) => c.setShutdown(p),
              ),
          ]),
          const SizedBox(height: 4),
          Slider(
            value: steps!.clamp(1, Shutdown.maxSteps).toDouble(),
            min: 1,
            max: Shutdown.maxSteps.toDouble(),
            divisions: Shutdown.maxSteps - 1,
            label: _duration(steps),
            onChanged: (v) => c.preview(() => c.shutdownSteps = v.round()),
            onChangeEnd: (v) => c.setShutdown(v.round()),
          ),
        ],
      ]),
    );
  }
}
