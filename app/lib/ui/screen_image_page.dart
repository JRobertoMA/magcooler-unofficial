// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../cooler_controller.dart';
import '../l10n/app_localizations.dart';
import '../protocol.dart';

/// Lado máximo al que se guarda cada fotograma (la pantalla del cooler es de 160×160).
const _maxStill = 1280;
const _maxAnimated = 360;

/// Un GIF largo se muestrea para no llenar la memoria.
const _maxFrames = 80;

/// Abre el selector del sistema y, si se elige una imagen, la página de recorte.
Future<void> pickScreenImage(BuildContext context, CoolerController controller) async {
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  final l = AppLocalizations.of(context);
  final List<ui.Image> frames;
  try {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null) return;
    frames = await decodeFrames(await file.readAsBytes());
  } catch (e) {
    debugPrint('BR62 imagen ilegible: $e');
    messenger.showSnackBar(SnackBar(content: Text(l.imgUnreadable)));
    return;
  }
  if (!navigator.mounted) {
    for (final f in frames) {
      f.dispose();
    }
    return;
  }
  final sent = await navigator.push<bool>(MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => ScreenImagePage(controller: controller, frames: frames),
  ));
  if (sent == true) messenger.showSnackBar(SnackBar(content: Text(l.imgSent)));
}

/// Fotogramas de la imagen: uno si es fija, varios si es un GIF o WebP animado.
Future<List<ui.Image>> decodeFrames(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final out = <ui.Image>[];
  try {
    final total = codec.frameCount;
    final step = (total / _maxFrames).ceil().clamp(1, total);
    for (var i = 0; i < total; i++) {
      final image = (await codec.getNextFrame()).image;
      if (i % step == 0) {
        out.add(await _shrink(image, total > 1 ? _maxAnimated : _maxStill));
      } else {
        image.dispose();
      }
    }
    return out;
  } catch (_) {
    for (final f in out) {
      f.dispose();
    }
    rethrow;
  } finally {
    codec.dispose();
  }
}

/// Reduce la imagen si su lado corto pasa de [side]. Se queda con [image] y la libera si la cambia.
Future<ui.Image> _shrink(ui.Image image, int side) async {
  final short = math.min(image.width, image.height);
  if (short <= side) return image;
  final k = side / short;
  final w = (image.width * k).round(), h = (image.height * k).round();
  final out = await _draw(image, Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()), w, h);
  image.dispose();
  return out;
}

Future<ui.Image> _draw(ui.Image image, Rect src, int w, int h) async {
  final recorder = ui.PictureRecorder();
  final dst = Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble());
  Canvas(recorder)
    ..drawRect(dst, Paint()..color = Colors.black)
    ..drawImageRect(image, src, dst, Paint()..filterQuality = FilterQuality.medium);
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(w, h);
  } finally {
    picture.dispose();
  }
}

/// Recorta [src] (en píxeles de la imagen) y lo convierte al formato del cooler.
Future<Uint8List> renderForCooler(ui.Image image, Rect src) async {
  final out = await _draw(image, src, ScreenImage.side, ScreenImage.side);
  try {
    final data = await out.toByteData(format: ui.ImageByteFormat.rawRgba);
    return ScreenImage.fromRgba(data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
  } finally {
    out.dispose();
  }
}

/// Encuadre circular, elección de fotograma y envío. Devuelve `true` si se envió.
/// Se encarga de liberar [frames].
class ScreenImagePage extends StatefulWidget {
  const ScreenImagePage({super.key, required this.controller, required this.frames});
  final CoolerController controller;
  final List<ui.Image> frames;

  @override
  State<ScreenImagePage> createState() => _ScreenImagePageState();
}

class _ScreenImagePageState extends State<ScreenImagePage> {
  var _view = TransformationController();
  int _frame = 0;
  double _side = 0;
  double? _progress;
  bool _failed = false;

  ui.Image get _image => widget.frames[_frame];

  /// Escala con la que el lado corto de la imagen llena el visor.
  double get _baseScale => _side / math.min(_image.width, _image.height);

  @override
  void dispose() {
    _view.dispose();
    for (final f in widget.frames) {
      f.dispose();
    }
    super.dispose();
  }

  /// Centra la imagen la primera vez y cuando cambia el tamaño del visor (p. ej. al girar).
  /// Se llama mientras se construye la página: cambia de controlador en vez de avisar al actual.
  void _layout(double side) {
    if (side == _side) return;
    _side = side;
    final k = _baseScale;
    final old = _view;
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    _view = TransformationController(
        Matrix4.translationValues((side - _image.width * k) / 2, (side - _image.height * k) / 2, 0));
  }

  Future<void> _send() async {
    final zoom = _view.value.getMaxScaleOnAxis();
    final topLeft = _view.toScene(Offset.zero) / _baseScale;
    final src = topLeft & Size.square(_side / zoom / _baseScale);
    setState(() {
      _progress = 0;
      _failed = false;
    });
    var ok = false;
    try {
      final data = await renderForCooler(_image, src);
      ok = await widget.controller.uploadScreenImage(data, onProgress: (p) {
        if (mounted) setState(() => _progress = p);
      });
    } catch (e) {
      debugPrint('BR62 error al enviar la imagen: $e');
    }
    if (!mounted) return;
    setState(() {
      _progress = null;
      _failed = !ok;
    });
    if (ok) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context);
    final muted = t.textTheme.bodySmall?.copyWith(color: t.colorScheme.outline);
    final sending = _progress != null;
    final total = widget.frames.length;

    final controls = Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l.imgAdjustHelp, style: t.textTheme.bodyMedium),
      if (total > 1) ...[
        const SizedBox(height: 20),
        Text(l.imgFrame(_frame + 1, total), style: t.textTheme.labelLarge),
        Slider(
          value: _frame.toDouble(),
          max: (total - 1).toDouble(),
          divisions: total - 1,
          onChanged: sending ? null : (v) => setState(() => _frame = v.round()),
        ),
        Text(l.imgFrameHelp, style: muted),
      ],
      const SizedBox(height: 24),
      if (sending) ...[
        LinearProgressIndicator(value: _progress),
        const SizedBox(height: 10),
        Text(l.imgSending((_progress! * 100).floor()), style: t.textTheme.labelLarge),
        Text(l.imgSendingHelp, style: muted),
      ] else ...[
        if (_failed) ...[
          Text(l.imgFailed, style: TextStyle(color: t.colorScheme.error)),
          const SizedBox(height: 12),
        ],
        ListenableBuilder(
          listenable: widget.controller,
          builder: (_, _) => FilledButton.icon(
            onPressed: widget.controller.isConnected ? _send : null,
            icon: const Icon(Icons.send),
            label: Text(l.imgSend),
          ),
        ),
      ],
    ]);

    return PopScope(
      canPop: !sending,
      child: Scaffold(
        appBar: AppBar(title: Text(l.imgTitle)),
        body: SafeArea(
          child: LayoutBuilder(builder: (context, box) {
            final wide = box.maxWidth > box.maxHeight;
            final side = math.max(120.0,
                math.min(480.0, wide ? math.min(box.maxHeight - 48, box.maxWidth * 0.5) : math.min(box.maxWidth - 48, box.maxHeight * 0.55)));
            _layout(side);
            final viewer = _viewer(side, sending);
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: wide
                    ? Row(mainAxisSize: MainAxisSize.min, children: [
                        viewer,
                        const SizedBox(width: 32),
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: math.min(360, box.maxWidth - side - 80)),
                          child: controls,
                        ),
                      ])
                    : Column(mainAxisSize: MainAxisSize.min, children: [
                        viewer,
                        const SizedBox(height: 24),
                        ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480), child: controls),
                      ]),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _viewer(double side, bool sending) {
    final k = _baseScale;
    return SizedBox.square(
      dimension: side,
      child: Stack(fit: StackFit.expand, children: [
        const ColoredBox(color: Colors.black),
        InteractiveViewer(
          transformationController: _view,
          constrained: false,
          minScale: 1,
          maxScale: 8,
          panEnabled: !sending,
          scaleEnabled: !sending,
          child: SizedBox(
            width: _image.width * k,
            height: _image.height * k,
            child: RawImage(image: _image, fit: BoxFit.fill, filterQuality: FilterQuality.medium),
          ),
        ),
        IgnorePointer(child: CustomPaint(painter: _RoundMask(Theme.of(context).colorScheme))),
      ]),
    );
  }
}

/// Oscurece lo que queda fuera de la pantalla redonda.
class _RoundMask extends CustomPainter {
  _RoundMask(this.colors);
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(rect)
        ..addOval(rect),
      Paint()..color = colors.surface.withValues(alpha: 0.8),
    );
    canvas.drawOval(
      rect.deflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = colors.primary,
    );
  }

  @override
  bool shouldRepaint(_RoundMask old) => old.colors != colors;
}
