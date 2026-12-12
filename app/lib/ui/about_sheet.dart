// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_info.dart';
import '../l10n/app_localizations.dart';
import '../update/update_controller.dart';
import 'updates_card.dart';

const _ch = MethodChannel('magcooler/status');

Future<void> _open(String url) => _ch.invokeMethod('openUrl', url);

/// «Acerca de»: versión, licencia, repositorio, donativo y licencias de terceros.
Future<void> showAbout(BuildContext context, UpdateController updates) async {
  final version = await _ch.invokeMethod<String>('appVersion').catchError((_) => null) ?? '';
  if (!context.mounted) return;
  final t = Theme.of(context);
  final l = AppLocalizations.of(context);
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Icon(Icons.ac_unit_rounded, color: t.colorScheme.primary),
      title: Text('MagCooler${version.isEmpty ? '' : ' $version'}'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.aboutDisclaimer),
          const SizedBox(height: 12),
          Text(l.aboutLicense(AppInfo.license), style: t.textTheme.bodySmall),
          const SizedBox(height: 16),
          Text(l.aboutDonate),
        ]),
      ),
      actionsOverflowButtonSpacing: 8,
      actions: [
        TextButton.icon(
          onPressed: () => showUpdates(ctx, updates),
          icon: const Icon(Icons.system_update_rounded),
          label: Text(l.updates),
        ),
        TextButton(
          onPressed: () => showLicensePage(context: ctx, applicationName: 'MagCooler', applicationVersion: version),
          child: Text(l.thirdPartyLicenses),
        ),
        TextButton.icon(
          onPressed: () => _open(AppInfo.repoUrl),
          icon: const Icon(Icons.code_rounded),
          label: Text(l.sourceCode),
        ),
        FilledButton.icon(
          onPressed: () => _open(AppInfo.donateUrl),
          icon: const Icon(Icons.favorite_rounded),
          label: Text(l.donatePaypal),
        ),
      ],
    ),
  );
}
