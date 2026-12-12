// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';

import '../cooler_controller.dart';
import '../protocol.dart';
import 'common.dart';

/// Pantalla redonda del cooler («Lab Features › Saver» en la app oficial).
class ScreenCard extends StatelessWidget {
  const ScreenCard({super.key, required this.controller});
  final CoolerController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final t = Theme.of(context);
    final on = c.screenOn;
    final params = c.screenParams ?? const <ScreenParam>[];
    final muted = t.textTheme.bodySmall?.copyWith(color: t.colorScheme.outline);

    void toggleParam(ScreenParam p) {
      final next = [...params];
      next.contains(p) ? next.remove(p) : next.add(p);
      c.setScreenParams(next);
    }

    Widget wallpaperChip(int id, String label) => ChoiceChip(
          label: Text(label),
          selected: c.wallpaper == id,
          onSelected: on == true ? (_) => c.setWallpaper(id) : null,
        );

    return SectionCard(
      title: 'Pantalla',
      icon: Icons.circle_outlined,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SettingRow(
          label: 'Pantalla encendida',
          subtitle: on == null ? 'Leyendo…' : null,
          control: Switch(
            value: on ?? false,
            onChanged: on == null ? null : (v) => c.setScreen(on: v),
          ),
        ),
        const Divider(height: 24),
        SettingRow(
          label: 'Salvapantallas',
          subtitle: 'Muestra en pantalla los datos activados (temperatura, ventilador, potencia)',
          control: Switch(
            value: c.screenSaver ?? false,
            onChanged: c.screenSaver == null || on != true ? null : (v) => c.setScreen(saver: v),
          ),
        ),
        const Divider(height: 24),
        Text('Datos en pantalla', style: t.textTheme.labelLarge),
        const SizedBox(height: 4),
        Text('Se muestran en el orden en que los actives', style: muted),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final p in ScreenParam.values)
            FilterChip(
              showCheckmark: false,
              avatar: params.contains(p)
                  ? CircleAvatar(child: Text('${params.indexOf(p) + 1}'))
                  : null,
              label: Text(p.label),
              selected: params.contains(p),
              onSelected: on == true ? (_) => toggleParam(p) : null,
            ),
        ]),
        const Divider(height: 28),
        Text('Fondo', style: t.textTheme.labelLarge),
        const SizedBox(height: 10),
        Text('Animaciones', style: muted),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (i, id) in Wallpaper.animations.indexed) wallpaperChip(id, '${i + 1}'),
        ]),
        const SizedBox(height: 12),
        Text('Imágenes', style: muted),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (i, id) in Wallpaper.images.indexed) wallpaperChip(id, '${i + 1}'),
          wallpaperChip(Wallpaper.custom, 'Personalizada'),
        ]),
      ]),
    );
  }
}
