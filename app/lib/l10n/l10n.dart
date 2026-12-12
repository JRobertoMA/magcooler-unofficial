// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:ui';

import 'app_localizations.dart';

/// Idioma de la app: español si el sistema (o el idioma por app de Android 13+) está en español;
/// en cualquier otro caso, inglés.
Locale resolveLocale(List<Locale>? preferred) {
  for (final l in preferred ?? const <Locale>[]) {
    if (l.languageCode == 'es') return const Locale('es');
    if (l.languageCode == 'en') return const Locale('en');
  }
  return const Locale('en');
}

/// Textos para el código sin `BuildContext` (controlador, puente con la parte nativa).
AppLocalizations get l10n => lookupAppLocalizations(resolveLocale(PlatformDispatcher.instance.locales));
