// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magcooler/cooler_controller.dart';
import 'package:magcooler/l10n/app_localizations.dart';
import 'package:magcooler/protocol.dart';
import 'package:magcooler/ui/screen_image_page.dart';

/// Mitad izquierda roja, mitad derecha azul.
Future<ui.Image> _twoColors(int w, int h) {
  final rec = ui.PictureRecorder();
  Canvas(rec)
    ..drawRect(Rect.fromLTWH(0, 0, w / 2, h.toDouble()), Paint()..color = const Color(0xFFFF0000))
    ..drawRect(Rect.fromLTWH(w / 2, 0, w / 2, h.toDouble()), Paint()..color = const Color(0xFF0000FF));
  return rec.endRecording().toImage(w, h);
}

/// GIF de 1×1 con dos fotogramas: rojo y azul.
final _gif = base64Decode('R0lGODlhAQABAIAAAP8AAAAA/yH5BAAKAAAALAAAAAABAAEAAAICRAEAIfkEAAoAAAAsAAAAAAEAAQAAAgJMAQA7');

void main() {
  test('RGB565 little-endian', () {
    final rgba = Uint8List(160 * 160 * 4);
    rgba.setAll(0, [255, 0, 0, 255, 0, 255, 0, 255, 0, 0, 255, 255]);
    final out = ScreenImage.fromRgba(rgba);
    expect(out.length, 51200);
    expect(out.sublist(0, 8), [0x00, 0xF8, 0xE0, 0x07, 0x1F, 0x00, 0, 0]);
  });

  test('cabecera igual a la capturada de la app oficial', () {
    expect(Br62Commands.setImageInfo(), [165, 10, 196, 21, 0, 200, 0, 24, 0, 104]);
  });

  test('206 paquetes que reconstruyen la imagen', () {
    final data = Uint8List.fromList([for (var i = 0; i < 51200; i++) (i * 7) & 0xff]);
    final p = Br62Commands.imagePackets(data);
    expect(p, hasLength(206));
    expect(p.first.take(5), [0xA4, 0xFF, 0xC6, 0xCE, 0x80]);
    expect(p[1].take(5), [0xA4, 0xFF, 0xC6, 0xCD, 0x00]);
    expect(p.last.take(5), [0xA4, 0xA1, 0xC6, 0x01, 0x00]); // 161 bytes, como en la captura
    expect([for (final x in p) ...x.sublist(5, x.length - 1)], data);
    for (final x in p) {
      expect(x.length, x[1]);
      expect(x.last, x.take(x.length - 1).fold<int>(0, (a, b) => (a + b) & 0xff));
    }
  });

  testWidgets('recorta la zona pedida', (tester) async {
    await tester.runAsync(() async {
      final img = await _twoColors(320, 160);
      final right = await renderForCooler(img, const Rect.fromLTWH(160, 0, 160, 160));
      expect(right.sublist(1000, 1002), [0x1F, 0x00]);
      final left = await renderForCooler(img, const Rect.fromLTWH(0, 0, 160, 160));
      expect(left.sublist(1000, 1002), [0x00, 0xF8]);
      img.dispose();
    });
  });

  testWidgets('separa los fotogramas de un GIF', (tester) async {
    await tester.runAsync(() async {
      final frames = await decodeFrames(_gif);
      expect(frames, hasLength(2));
      const all = Rect.fromLTWH(0, 0, 1, 1);
      expect((await renderForCooler(frames[0], all)).take(2), [0x00, 0xF8]);
      expect((await renderForCooler(frames[1], all)).take(2), [0x1F, 0x00]);
    });
  });

  for (final size in const [Size(1200, 800), Size(800, 1200), Size(360, 640), Size(640, 360)]) {
    testWidgets('la página cabe en $size y aguanta un giro', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final frames = (await tester.runAsync(() async => [await _twoColors(300, 200), await _twoColors(300, 200)]))!;
      final c = CoolerController(strings: () => lookupAppLocalizations(const Locale('es')));
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ScreenImagePage(controller: c, frames: frames),
      ));
      expect(find.text('Fotograma 1 de 2'), findsOneWidget);
      await tester.drag(find.byType(InteractiveViewer), const Offset(-40, 0));
      tester.view.physicalSize = size.flipped;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    });
  }
}
