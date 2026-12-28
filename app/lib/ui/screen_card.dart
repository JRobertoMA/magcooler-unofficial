// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../cooler_controller.dart';
import '../protocol.dart';
import 'common.dart';
import 'screen_image_page.dart';

/// Pantalla redonda del cooler («Lab Features › Saver» en la app oficial).
class ScreenCard extends StatelessWidget {
  const ScreenCard({super.key, required this.controller});
  final CoolerController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final t = Theme.of(context);
    final l = AppLocalizations.of(context);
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
      title: l.tabScreen,
      icon: Icons.circle_outlined,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SettingRow(
          label: l.screenOn,
          subtitle: on == null ? l.reading : null,
          control: Switch(
            value: on ?? false,
            onChanged: on == null ? null : (v) => c.setScreen(on: v),
          ),
        ),
        const Divider(height: 24),
        SettingRow(
          label: l.screenSaver,
          subtitle: l.screenSaverHelp,
          control: Switch(
            value: c.screenSaver ?? false,
            onChanged: c.screenSaver == null || on != true ? null : (v) => c.setScreen(saver: v),
          ),
        ),
        const Divider(height: 24),
        Text(l.screenData, style: t.textTheme.labelLarge),
        const SizedBox(height: 4),
        Text(l.screenDataHelp, style: muted),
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
        Text(l.background, style: t.textTheme.labelLarge),
        const SizedBox(height: 10),
        Text(l.animations, style: muted),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (i, id) in Wallpaper.animations.indexed) wallpaperChip(id, '${i + 1}'),
        ]),
        const SizedBox(height: 12),
        Text(l.images, style: muted),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (i, id) in Wallpaper.images.indexed) wallpaperChip(id, '${i + 1}'),
          wallpaperChip(Wallpaper.custom, l.customImage),
        ]),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: on == true && !c.uploadingImage ? () => pickScreenImage(context, c) : null,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: Text(l.imgChoose),
        ),
        const SizedBox(height: 4),
        Text(l.imgChooseHelp, style: muted),
      ]),
    );
  }
}
