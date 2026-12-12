// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../cooler_controller.dart';
import '../pixel_profiles.dart';
import '../protocol.dart';
import 'common.dart';

/// Editor de animaciones PixelCanvas: anillo de 16 LED, fotogramas y brillo por fotograma.
class PixelCanvasEditor extends StatefulWidget {
  const PixelCanvasEditor({super.key, required this.controller});
  final CoolerController controller;

  @override
  State<PixelCanvasEditor> createState() => _PixelCanvasEditorState();
}

class _PixelCanvasEditorState extends State<PixelCanvasEditor> {
  late List<PixelFrame> _frames;
  int _current = 0;
  Color _paint = const Color(0xFFFF0000);
  bool _sending = false;
  List<PixelProfile> _profiles = const [];
  String? _profileName;

  static const _quick = [
    Color(0xFFFF0000),
    Color(0xFFFF8800),
    Color(0xFFFFEE00),
    Color(0xFF33FF00),
    Color(0xFF00FFCC),
    Color(0xFF0066FF),
    Color(0xFF8D00FF),
    Color(0xFFFF00E7),
  ];

  @override
  void initState() {
    super.initState();
    final stored = widget.controller.pixelCanvas;
    _frames = [stored?.copy() ?? PixelFrame()];
    PixelProfileStore.load().then((p) {
      if (mounted) setState(() => _profiles = p);
    });
  }

  void _load(PixelProfile p) => setState(() {
        _frames = p.copyFrames();
        _current = 0;
        _profileName = p.name;
      });

  Future<void> _saveAs() async {
    final ctrl = TextEditingController(text: _profileName ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Guardar perfil'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nombre'),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const Text('Guardar')),
        ],
      ),
    );
    final n = name?.trim() ?? '';
    if (n.isEmpty || !mounted) return;
    if (_profiles.any((p) => p.builtIn && p.name == n)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Ese nombre es del perfil de fábrica')));
      return;
    }
    final next = [
      for (final p in _profiles)
        if (p.name != n) p,
      PixelProfile(n, [for (final f in _frames) f.copy()]),
    ];
    await PixelProfileStore.save(next);
    if (!mounted) return;
    setState(() {
      _profiles = next;
      _profileName = n;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Perfil «$n» guardado')));
  }

  Future<void> _delete(PixelProfile p) async {
    final next = [..._profiles]..remove(p);
    await PixelProfileStore.save(next);
    if (!mounted) return;
    setState(() {
      _profiles = next;
      if (_profileName == p.name) _profileName = null;
    });
  }

  Widget _profileBar(ThemeData t) => Row(children: [
        Expanded(
          child: Text(
            _profileName == null ? 'Sin guardar' : 'Perfil: $_profileName',
            style: t.textTheme.titleSmall,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        MenuAnchor(
          builder: (context, menu, _) => OutlinedButton.icon(
            onPressed: () => menu.isOpen ? menu.close() : menu.open(),
            icon: const Icon(Icons.folder_open_rounded),
            label: const Text('Perfiles'),
          ),
          menuChildren: [
            for (final p in _profiles)
              MenuItemButton(
                onPressed: () => _load(p),
                leadingIcon: Icon(p.builtIn ? Icons.lock_outline_rounded : Icons.animation_rounded),
                trailingIcon: p.builtIn
                    ? null
                    : IconButton(
                        tooltip: 'Eliminar perfil',
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () => _delete(p),
                      ),
                child: Text('${p.name}  ·  ${p.frames.length} fot.'),
              ),
          ],
        ),
        const SizedBox(width: 8),
        IconButton.filledTonal(
          tooltip: 'Guardar como perfil',
          onPressed: _saveAs,
          icon: const Icon(Icons.save_rounded),
        ),
      ]);

  PixelFrame get _frame => _frames[_current];

  void _tapLed(int i) => setState(() {
        _frame.leds[i] = _frame.leds[i] == _paint ? PixelFrame.off : _paint;
      });

  Future<void> _apply() async {
    // Blanco puro no enciende los LED en PixelCanvas: se manda casi-blanco.
    for (final f in _frames) {
      for (var i = 0; i < f.leds.length; i++) {
        if (f.leds[i] == white) f.leds[i] = const Color(0xFFFFFFFE);
      }
    }
    setState(() => _sending = true);
    final ok = await widget.controller.applyPixelCanvas(_frames);
    if (!mounted) return;
    setState(() => _sending = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok
          ? 'Animación enviada (${_frames.length} fotograma${_frames.length == 1 ? '' : 's'})'
          : 'El cooler no aceptó la animación'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(
        'Toca un LED para pintarlo con el color elegido; tócalo otra vez para apagarlo. '
        'Al abrir se muestra el primer fotograma guardado en el cooler.',
        style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.outline),
      ),
      const SizedBox(height: 12),
      _profileBar(t),
      const SizedBox(height: 12),
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: AspectRatio(
            aspectRatio: 1,
            child: _Ring(frame: _frame, onTap: _tapLed),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Row(children: [
        Text('Fotogramas', style: t.textTheme.labelLarge),
        const Spacer(),
        IconButton(
          tooltip: 'Añadir fotograma vacío al final',
          icon: const Icon(Icons.add_rounded),
          onPressed: _frames.length >= PixelFrame.maxFrames
              ? null
              : () => setState(() {
                    _frames.add(PixelFrame(brightness: _frame.brightness));
                    _current = _frames.length - 1;
                  }),
        ),
        IconButton(
          tooltip: 'Copiar este fotograma al final',
          icon: const Icon(Icons.copy_rounded),
          onPressed: _frames.length >= PixelFrame.maxFrames
              ? null
              : () => setState(() {
                    _frames.add(_frame.copy());
                    _current = _frames.length - 1;
                  }),
        ),
        IconButton(
          tooltip: 'Eliminar fotograma',
          icon: const Icon(Icons.remove_rounded),
          onPressed: _frames.length <= 1
              ? null
              : () => setState(() {
                    _frames.removeAt(_current);
                    _current = _current.clamp(0, _frames.length - 1);
                  }),
        ),
      ]),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (var i = 0; i < _frames.length; i++)
          ChoiceChip(
            label: Text('${i + 1}'),
            selected: i == _current,
            onSelected: (_) => setState(() => _current = i),
          ),
      ]),
      const SizedBox(height: 16),
      Text('Color', style: t.textTheme.labelLarge),
      const SizedBox(height: 10),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final q in _quick)
          ColorDot(color: q, size: 36, selected: q == _paint, onTap: () => setState(() => _paint = q)),
      ]),
      HueSlider(
        color: _paint,
        onChanged: (col) => setState(() => _paint = col),
        onChangeEnd: (col) => setState(() => _paint = col),
      ),
      Row(children: [
        TextButton.icon(
          onPressed: () => setState(() => _frame.leds.fillRange(0, PixelFrame.ledCount, _paint)),
          icon: const Icon(Icons.format_color_fill_rounded),
          label: const Text('Pintar todos'),
        ),
        TextButton.icon(
          onPressed: () => setState(() => _frame.leds.fillRange(0, PixelFrame.ledCount, PixelFrame.off)),
          icon: const Icon(Icons.layers_clear_rounded),
          label: const Text('Apagar todos'),
        ),
      ]),
      const SizedBox(height: 8),
      Text('Brillo del fotograma ${_current + 1}', style: t.textTheme.labelLarge),
      const SizedBox(height: 8),
      SizedBox(
        width: double.infinity,
        child: SegmentedButton<int>(
          showSelectedIcon: false,
          segments: [
            for (final b in brightnessSteps) ButtonSegment(value: b, label: Text('$b')),
          ],
          selected: {_nearest(_frame.brightness)},
          onSelectionChanged: (s) => setState(() => _frame.brightness = s.first),
        ),
      ),
      const SizedBox(height: 18),
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: _sending ? null : _apply,
          icon: _sending
              ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.send_rounded),
          label: Text(_sending ? 'Enviando…' : 'Aplicar al cooler'),
        ),
      ),
    ]);
  }

  static int _nearest(int v) =>
      brightnessSteps.reduce((a, b) => (a - v).abs() <= (b - v).abs() ? a : b);
}

class _Ring extends StatelessWidget {
  const _Ring({required this.frame, required this.onTap});
  final PixelFrame frame;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return LayoutBuilder(builder: (context, box) {
      final size = box.maxWidth;
      final dot = size * 0.13;
      final r = (size - dot) / 2;
      return Stack(children: [
        Center(
          child: Container(
            width: size * 0.42,
            height: size * 0.42,
            decoration: BoxDecoration(shape: BoxShape.circle, color: cs.surfaceContainerHighest),
          ),
        ),
        for (var i = 0; i < PixelFrame.ledCount; i++)
          // LED 0 abajo, en sentido horario: ángulo 90° + 22,5° · i (eje y hacia abajo).
          Positioned(
            left: size / 2 + r * math.cos(math.pi / 2 + i * math.pi / 8) - dot / 2,
            top: size / 2 + r * math.sin(math.pi / 2 + i * math.pi / 8) - dot / 2,
            child: GestureDetector(
              onTap: () => onTap(i),
              child: Container(
                width: dot,
                height: dot,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: frame.leds[i] == PixelFrame.off ? cs.surface : frame.leds[i],
                  border: Border.all(color: cs.outlineVariant, width: 1.5),
                  boxShadow: frame.leds[i] == PixelFrame.off
                      ? null
                      : [BoxShadow(color: frame.leds[i].withValues(alpha: 0.6), blurRadius: 10)],
                ),
              ),
            ),
          ),
      ]);
    });
  }
}
