// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:convert';
import 'dart:ui' show Color;

import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/l10n.dart';
import 'protocol.dart';

/// Animación PixelCanvas con nombre, guardada en la tablet (el cooler solo guarda la activa).
class PixelProfile {
  PixelProfile(this.name, this.frames, {this.builtIn = false});

  final String name;
  final List<PixelFrame> frames;
  final bool builtIn;

  List<PixelFrame> copyFrames() => [for (final f in frames) f.copy()];

  Map<String, Object> toJson() => {
        'name': name,
        'frames': [
          for (final f in frames)
            {
              'b': f.brightness,
              'leds': [for (final c in f.leds) c.toARGB32()],
            },
        ],
      };

  static PixelProfile? fromJson(Object? j) {
    if (j is! Map) return null;
    final frames = <PixelFrame>[];
    for (final f in (j['frames'] as List? ?? const [])) {
      if (f is! Map) continue;
      final leds = [for (final v in (f['leds'] as List? ?? const [])) Color(v as int)];
      while (leds.length < PixelFrame.ledCount) {
        leds.add(PixelFrame.off);
      }
      frames.add(PixelFrame(leds: leds.take(PixelFrame.ledCount).toList(), brightness: f['b'] as int? ?? 100));
    }
    final name = j['name'];
    if (name is! String || frames.isEmpty) return null;
    return PixelProfile(name, frames);
  }

  /// «配置A» de Shark Arsenal tal como lo envía al cooler: 15 fotogramas de un solo color, brillo 40.
  static PixelProfile get factory => PixelProfile(
    l10n.factoryRainbow,
    [
      for (final rgb in const [
        0xFF0055, 0xAA00FF, 0x5500FF, 0x0000FF, 0x0055FF, 0x00AAFF, 0x00FFFF, 0x00FF55, //
        0x00FF00, 0x55FF00, 0xAAFF00, 0xFFFF00, 0xFFAA00, 0xFF5500, 0xFF0000,
      ])
        PixelFrame(leds: List.filled(PixelFrame.ledCount, Color(0xFF000000 | rgb)), brightness: 40),
    ],
    builtIn: true,
  );
}

class PixelProfileStore {
  static const _key = 'pixel_profiles';

  static Future<List<PixelProfile>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    final saved = <PixelProfile>[];
    if (raw != null) {
      try {
        for (final j in jsonDecode(raw) as List) {
          final p = PixelProfile.fromJson(j);
          if (p != null) saved.add(p);
        }
      } on FormatException {
        // Datos corruptos: se ignoran.
      }
    }
    return [PixelProfile.factory, ...saved];
  }

  /// Guarda solo los perfiles del usuario (el de fábrica va en el código).
  static Future<void> save(List<PixelProfile> all) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, jsonEncode([for (final p in all.where((p) => !p.builtIn)) p.toJson()]));
  }
}
