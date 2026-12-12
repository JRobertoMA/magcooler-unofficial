// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:magcooler/l10n/l10n.dart';

Map<String, dynamic> _arb(String lang) =>
    jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>;

/// Nombres de los marcadores de un texto, sin las palabras de los casos plurales.
Set<String> _placeholders(String text) =>
    RegExp(r'\{(\w+)[},]').allMatches(text).map((m) => m.group(1)!).toSet();

void main() {
  final es = _arb('es'), en = _arb('en');
  Set<String> keys(Map<String, dynamic> m) => m.keys.where((k) => !k.startsWith('@')).toSet();

  test('español e inglés tienen las mismas claves', () {
    expect(keys(en).difference(keys(es)), isEmpty, reason: 'sobran en inglés');
    expect(keys(es).difference(keys(en)), isEmpty, reason: 'faltan en inglés');
  });

  test('cada texto usa los mismos marcadores en los dos idiomas', () {
    for (final k in keys(es)) {
      expect(_placeholders(en[k] as String), _placeholders(es[k] as String), reason: k);
    }
  });

  test('ningún texto está vacío', () {
    for (final m in [es, en]) {
      for (final k in keys(m)) {
        expect((m[k] as String).trim(), isNotEmpty, reason: k);
      }
    }
  });

  test('idioma: español para cualquier variante de es; inglés para el resto', () {
    expect(resolveLocale(const [Locale('es', 'MX')]), const Locale('es'));
    expect(resolveLocale(const [Locale('fr'), Locale('es')]), const Locale('es'));
    expect(resolveLocale(const [Locale('de')]), const Locale('en'));
    expect(resolveLocale(null), const Locale('en'));
  });
}
