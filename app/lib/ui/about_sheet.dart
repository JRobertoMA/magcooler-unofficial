// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_info.dart';

const _ch = MethodChannel('magcooler/status');

Future<void> _open(String url) => _ch.invokeMethod('openUrl', url);

/// «Acerca de»: versión, licencia, repositorio, donativo y licencias de terceros.
Future<void> showAbout(BuildContext context) async {
  final version = await _ch.invokeMethod<String>('appVersion').catchError((_) => null) ?? '';
  if (!context.mounted) return;
  final t = Theme.of(context);
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Icon(Icons.ac_unit_rounded, color: t.colorScheme.primary),
      title: Text('MagCooler${version.isEmpty ? '' : ' $version'}'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('App no oficial para controlar el Black Shark MagCooler 6Pro. '
              'Black Shark y MagCooler son marcas de sus dueños; se citan solo para indicar compatibilidad.'),
          const SizedBox(height: 12),
          Text('Código abierto bajo la ${AppInfo.license}.', style: t.textTheme.bodySmall),
          const SizedBox(height: 16),
          const Text('La app es y seguirá siendo gratuita. Si te resulta útil, puedes apoyar su desarrollo con un donativo.'),
        ]),
      ),
      actionsOverflowButtonSpacing: 8,
      actions: [
        TextButton(
          onPressed: () => showLicensePage(context: ctx, applicationName: 'MagCooler', applicationVersion: version),
          child: const Text('Licencias de terceros'),
        ),
        TextButton.icon(
          onPressed: () => _open(AppInfo.repoUrl),
          icon: const Icon(Icons.code_rounded),
          label: const Text('Código fuente'),
        ),
        FilledButton.icon(
          onPressed: () => _open(AppInfo.donateUrl),
          icon: const Icon(Icons.favorite_rounded),
          label: const Text('Donar con PayPal'),
        ),
      ],
    ),
  );
}
