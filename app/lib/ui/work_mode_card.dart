// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';

import '../cooler_controller.dart';
import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../protocol.dart';
import 'common.dart';

class WorkModeCard extends StatelessWidget {
  const WorkModeCard({super.key, required this.controller});
  final CoolerController controller;

  static const _icons = {
    WorkMode.overclock: Icons.bolt_rounded,
    WorkMode.smart: Icons.auto_awesome_rounded,
    WorkMode.silent: Icons.volume_mute_rounded,
    WorkMode.custom: Icons.tune_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final t = Theme.of(context);
    final l = AppLocalizations.of(context);
    return SectionCard(
      title: l.coolingModeTitle,
      subtitle: c.workMode?.description,
      icon: Icons.ac_unit_rounded,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Altura fija: con una proporción el botón se encoge en columnas estrechas y el texto se sale.
        GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 60,
          ),
          children: [
            for (final m in WorkMode.values)
              _ModeTile(
                icon: _icons[m]!,
                label: m.label,
                selected: c.workMode == m,
                onTap: () => c.setWorkMode(m),
              ),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          child: c.workMode == WorkMode.custom
              ? Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Text(l.powerLevel, style: t.textTheme.bodyLarge),
                      const Spacer(),
                      Text('${c.customLevel + 1} / 5',
                          style: t.textTheme.titleMedium?.copyWith(color: t.colorScheme.primary)),
                    ]),
                    Slider(
                      value: c.customLevel.toDouble(),
                      min: 0,
                      max: 4,
                      divisions: 4,
                      label: '${c.customLevel + 1}',
                      onChanged: (v) => c.preview(() => c.customLevel = v.round()),
                      onChangeEnd: (v) => c.setWorkMode(WorkMode.custom, v.round()),
                    ),
                    Text(l.powerLevelHelp,
                        style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.outline)),
                  ]),
                )
              : const SizedBox(width: double.infinity),
        ),
      ]),
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: selected ? cs.primary.withValues(alpha: 0.14) : cs.surfaceContainerHighest.withValues(alpha: 0.3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: selected ? cs.primary : Colors.transparent, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(children: [
            Icon(icon, color: selected ? cs.primary : cs.onSurfaceVariant),
            const SizedBox(width: 10),
            Expanded(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
            ),
          ]),
        ),
      ),
    );
  }
}
