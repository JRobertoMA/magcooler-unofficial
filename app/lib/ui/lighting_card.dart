// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';

import '../cooler_controller.dart';
import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../protocol.dart';
import 'common.dart';
import 'pixel_canvas_editor.dart';

class LightingCard extends StatefulWidget {
  const LightingCard({super.key, required this.controller});
  final CoolerController controller;

  @override
  State<LightingCard> createState() => _LightingCardState();
}

class _LightingCardState extends State<LightingCard> {
  int _editingStd = 0;
  int _editingTemp = 0;

  CoolerController get c => widget.controller;
  StandardLight get l => c.standardLight;
  TemperatureLight get tl => c.temperatureLight;

  void _sendStd(StandardLight next) => c.setStandardLight(next);

  void _selectMode(LightMode m) {
    switch (m) {
      case LightMode.standard:
        c.setStandardLight(l);
      case LightMode.temperature:
        c.setTemperatureLight(tl);
      case LightMode.macro:
      case LightMode.off:
        c.setLightMode(m);
    }
  }

  AppLocalizations get tr => AppLocalizations.of(context);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final mode = c.lightMode;
    return SectionCard(
      title: tr.tabLighting,
      icon: Icons.light_mode_rounded,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<LightMode>(
            showSelectedIcon: false,
            segments: [
              for (final m in LightMode.values)
                ButtonSegment(
                  value: m,
                  label: FittedBox(fit: BoxFit.scaleDown, child: Text(m.label, maxLines: 1, softWrap: false)),
                ),
            ],
            selected: {?mode},
            emptySelectionAllowed: true,
            onSelectionChanged: (s) {
              if (s.isNotEmpty) _selectMode(s.first);
            },
          ),
        ),
        const SizedBox(height: 22),
        switch (mode) {
          LightMode.standard => _standard(t),
          LightMode.temperature => _temperature(t),
          LightMode.macro => PixelCanvasEditor(controller: c),
          LightMode.off => _note(t, tr.lightsOff),
          null => _note(t, tr.readingLightMode),
        },
      ]),
    );
  }

  Widget _note(ThemeData t, String text) =>
      Text(text, style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.outline));

  Widget _label(ThemeData t, String s, [Widget? trailing]) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          Text(s, style: t.textTheme.labelLarge),
          const Spacer(),
          ?trailing,
        ]),
      );

  // ---------------------------------------------------------------- estándar

  Widget _standard(ThemeData t) {
    final effect = effectFor(l.effect);
    final speeds = effect.speedsFor(l.effect);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _label(t, tr.effect),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final e in effects)
          ChoiceChip(
            label: Text(e.name),
            selected: identical(e, effect),
            onSelected: (_) {
              setState(() => _editingStd = 0);
              _sendStd(l.normalizedFor(e.ids.first));
            },
          ),
      ]),
      if (effect.hasPalettes) ...[
        const SizedBox(height: 20),
        _label(t, tr.palette),
        Row(children: [
          for (final (i, id) in effect.ids.indexed)
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i == effect.ids.length - 1 ? 0 : 10),
                child: _PaletteTile(
                  colors: _palettes[i],
                  selected: l.effect == id,
                  onTap: () => _sendStd(l.normalizedFor(id)),
                ),
              ),
            ),
        ]),
      ],
      if (effect.colorModes.length > 1) ...[
        const SizedBox(height: 20),
        _label(t, tr.color),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<ColorMode>(
            showSelectedIcon: false,
            segments: [
              for (final m in effect.colorModes) ButtonSegment(value: m, label: Text(m.label)),
            ],
            selected: {l.colorMode},
            onSelectionChanged: (s) {
              setState(() => _editingStd = 0);
              _sendStd(l.copyWith(colorMode: s.first, colors: StandardLight.colorsFor(s.first, l.colors)));
            },
          ),
        ),
      ],
      if (l.colors.isNotEmpty) ...[
        const SizedBox(height: 16),
        _ColorEditor(
          allowWhite: effect.allowsWhite,
          colors: l.colors,
          editing: _editingStd,
          onEditing: (i) => setState(() => _editingStd = i),
          onPreview: (cols) => c.preview(() => c.standardLight = l.copyWith(colors: cols)),
          onCommit: (cols) => _sendStd(l.copyWith(colors: cols)),
        ),
      ],
      const SizedBox(height: 20),
      _label(t, tr.brightness,
          Text('${l.brightness}%', style: t.textTheme.titleSmall?.copyWith(color: t.colorScheme.primary))),
      Slider(
        value: l.brightness.clamp(20, 100).toDouble(),
        min: 20,
        max: 100,
        divisions: 4,
        label: '${l.brightness}%',
        onChanged: (v) => c.preview(() => c.standardLight = l.copyWith(brightness: v.round())),
        onChangeEnd: (v) => _sendStd(l.copyWith(brightness: v.round())),
      ),
      if (speeds.isNotEmpty) ...[
        const SizedBox(height: 12),
        _label(t, tr.speed),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: speeds[0], label: Text(tr.speedSlow)),
              ButtonSegment(value: speeds[1], label: Text(tr.speedMedium)),
              ButtonSegment(value: speeds[2], label: Text(tr.speedFast)),
            ],
            selected: {_nearest(speeds, l.speed)},
            onSelectionChanged: (s) => _sendStd(l.copyWith(speed: s.first)),
          ),
        ),
      ],
      const SizedBox(height: 20),
      Align(
        alignment: Alignment.centerRight,
        child: TextButton.icon(
          onPressed: () => _sendStd(StandardLight.defaults),
          icon: const Icon(Icons.restart_alt_rounded),
          label: Text(tr.restoreDefaults),
        ),
      ),
    ]);
  }

  static int _nearest(List<int> options, int v) =>
      options.reduce((a, b) => (a - v).abs() <= (b - v).abs() ? a : b);

  // Aproximación visual de las 5 paletas de Rainbow Wave de la app oficial.
  static const _palettes = [
    [Color(0xFFFF0000), Color(0xFFFFEE00), Color(0xFF00FF66), Color(0xFF0066FF), Color(0xFFCC00FF)],
    [Color(0xFFFF00CC), Color(0xFFFF3366), Color(0xFFFF8800)],
    [Color(0xFF00E5FF), Color(0xFF00FF66), Color(0xFFEEFF00)],
    [Color(0xFFCC00FF), Color(0xFF6633FF), Color(0xFF0066FF)],
    [Color(0xFFFF00AA), Color(0xFF220044), Color(0xFF0088FF), Color(0xFF00FFEE)],
  ];

  // -------------------------------------------------------------- temperatura

  Widget _temperature(ThemeData t) {
    final names = [tr.tempCold, tr.tempWarm, tr.tempHot];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _note(t, tr.tempLightHelp),
      const SizedBox(height: 18),
      _label(t, tr.colors),
      _ColorEditor(
        colors: tl.colors,
        names: names,
        editing: _editingTemp,
        onEditing: (i) => setState(() => _editingTemp = i),
        onPreview: (cols) => c.preview(() => c.temperatureLight = tl.copyWith(colors: cols)),
        onCommit: (cols) => c.setTemperatureLight(tl.copyWith(colors: cols)),
      ),
      const SizedBox(height: 22),
      _label(
        t,
        tr.tempRanges,
        Text(tr.tempRangesValue(tl.low, tl.high),
            style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.outline)),
      ),
      SliderTheme(
        data: SliderTheme.of(context).copyWith(
          activeTrackColor: tl.colors.length > 1 ? tl.colors[1] : null,
          inactiveTrackColor: t.colorScheme.surfaceContainerHighest,
        ),
        child: RangeSlider(
          values: RangeValues(tl.low.toDouble(), tl.high.toDouble()),
          min: TemperatureLight.minTemp.toDouble(),
          max: TemperatureLight.maxTemp.toDouble(),
          divisions: TemperatureLight.maxTemp - TemperatureLight.minTemp,
          labels: RangeLabels('${tl.low}°', '${tl.high}°'),
          onChanged: (r) => c.preview(() =>
              c.temperatureLight = tl.copyWith(low: r.start.round(), high: r.end.round())),
          onChangeEnd: (r) =>
              c.setTemperatureLight(tl.copyWith(low: r.start.round(), high: r.end.round())),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (var v = TemperatureLight.minTemp; v <= TemperatureLight.maxTemp; v += 5)
            Text('$v°', style: t.textTheme.labelSmall?.copyWith(color: t.colorScheme.outline)),
        ]),
      ),
      const SizedBox(height: 20),
      Align(
        alignment: Alignment.centerRight,
        child: TextButton.icon(
          onPressed: () => c.setTemperatureLight(TemperatureLight.defaults),
          icon: const Icon(Icons.restart_alt_rounded),
          label: Text(tr.restoreDefaults),
        ),
      ),
    ]);
  }
}

/// Casillas de color + paleta rápida + barra de tono (Warm→Cool en la app oficial).
class _ColorEditor extends StatelessWidget {
  const _ColorEditor({
    required this.colors,
    required this.editing,
    required this.onEditing,
    required this.onPreview,
    required this.onCommit,
    this.names,
    this.allowWhite = true,
  });

  final List<Color> colors;
  final List<String>? names;
  final bool allowWhite;
  final int editing;
  final ValueChanged<int> onEditing;
  final ValueChanged<List<Color>> onPreview;
  final ValueChanged<List<Color>> onCommit;

  static const _quick = [
    Color(0xFFFF0000),
    Color(0xFFFF8800),
    Color(0xFFFFEE00),
    Color(0xFF4DFF0C),
    Color(0xFF00FFCC),
    Color(0xFF00AAFF),
    Color(0xFF0000FF),
    Color(0xFF8D00FF),
    Color(0xFFFF00E7),
    Color(0xFFFFFFFF),
  ];

  List<Color> _with(Color col) {
    final next = [...colors];
    next[editing.clamp(0, next.length - 1)] = col;
    return next;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final current = colors[editing.clamp(0, colors.length - 1)];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        for (var i = 0; i < colors.length; i++)
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Column(children: [
              ColorDot(
                color: colors[i],
                size: 54,
                selected: editing == i,
                label: names == null ? '${i + 1}' : null,
                onTap: () => onEditing(i),
              ),
              if (names != null) ...[
                const SizedBox(height: 4),
                Text(names![i], style: t.textTheme.labelSmall),
              ],
            ]),
          ),
      ]),
      const SizedBox(height: 14),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final q in _quick)
          if (allowWhite || q != white)
          ColorDot(color: q, size: 38, selected: false, onTap: () => onCommit(_with(q))),
      ]),
      const SizedBox(height: 8),
      HueSlider(
        color: current,
        onChanged: (col) => onPreview(_with(col)),
        onChangeEnd: (col) => onCommit(_with(col)),
      ),
    ]);
  }
}

class _PaletteTile extends StatelessWidget {
  const _PaletteTile({required this.colors, required this.selected, required this.onTap});
  final List<Color> colors;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 52,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? cs.primary : cs.outlineVariant, width: selected ? 2.5 : 1),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            gradient: LinearGradient(colors: colors),
          ),
        ),
      ),
    );
  }
}
