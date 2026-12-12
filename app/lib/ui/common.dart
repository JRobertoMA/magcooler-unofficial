// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';

class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
    this.expand = false,
    required this.child,
  });
  final String title;

  /// El contenido ocupa todo el alto disponible (la tarjeta debe tener altura acotada).
  final bool expand;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: t.colorScheme.primary),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text(title,
                  style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            ),
            ?trailing,
          ]),
          if (subtitle != null)
            Padding(
              padding: EdgeInsets.only(top: 4, left: icon == null ? 0 : 30),
              child: Text(subtitle!,
                  style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.outline)),
            ),
          const SizedBox(height: 18),
          if (expand) Expanded(child: child) else child,
        ]),
      ),
    );
  }
}

/// Fila etiqueta + control, con altura táctil cómoda.
class SettingRow extends StatelessWidget {
  const SettingRow({super.key, required this.label, this.subtitle, required this.control});
  final String label;
  final String? subtitle;
  final Widget control;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(label, style: t.textTheme.bodyLarge),
            if (subtitle != null)
              Text(subtitle!, style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.outline)),
          ]),
        ),
        control,
      ]),
    );
  }
}

class ColorDot extends StatelessWidget {
  const ColorDot({super.key, required this.color, required this.size, required this.selected, required this.onTap, this.label});
  final Color color;
  final double size;
  final bool selected;
  final VoidCallback onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: selected ? cs.onSurface : cs.outlineVariant, width: selected ? 3 : 1),
        ),
        child: label == null
            ? null
            : Text(label!,
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: color.computeLuminance() > 0.5 ? Colors.black : Colors.white)),
      ),
    );
  }
}

class HueSlider extends StatelessWidget {
  const HueSlider({super.key, required this.color, required this.onChanged, required this.onChangeEnd});
  final Color color;
  final ValueChanged<Color> onChanged;
  final ValueChanged<Color> onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final hue = HSVColor.fromColor(color).hue;
    Color at(double h) => HSVColor.fromAHSV(1, h, 1, 1).toColor();
    return Stack(alignment: Alignment.center, children: [
      Container(
        height: 14,
        margin: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(7),
          gradient: LinearGradient(colors: [for (var h = 0; h <= 360; h += 60) at(h.toDouble())]),
        ),
      ),
      SliderTheme(
        data: SliderTheme.of(context).copyWith(
          activeTrackColor: Colors.transparent,
          inactiveTrackColor: Colors.transparent,
          thumbColor: color,
          overlayColor: color.withValues(alpha: 0.2),
        ),
        child: Slider(
          value: hue,
          min: 0,
          max: 360,
          onChanged: (h) => onChanged(at(h)),
          onChangeEnd: (h) => onChangeEnd(at(h)),
        ),
      ),
    ]);
  }
}
