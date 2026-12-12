// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../update/update_controller.dart';
import 'common.dart';

String _size(int bytes) => '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

String failureText(AppLocalizations l, UpdateFailure f) => switch (f.code) {
      'network' => l.updErrNetwork,
      'http' => l.updErrHttp(f.detail),
      'digest' => l.updErrDigest,
      'notApk' => l.updErrNotApk,
      'package' => l.updErrPackage(f.detail),
      'signature' => l.updErrSignature,
      'version' => l.updErrVersion,
      'aborted' => l.updInstallCancelled,
      'cancelled' => l.updCancelled,
      'debugBuild' => l.updDebugOnly,
      'install' => l.updErrInstall(f.detail),
      _ => l.updErrOther(f.detail.isEmpty ? f.code : f.detail),
    };

/// Contenido del actualizador: versión instalada, ajustes, cada paso y la versión disponible con sus notas.
class UpdatesPanel extends StatelessWidget {
  const UpdatesPanel({super.key, required this.updates});
  final UpdateController updates;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final l = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: updates,
      builder: (context, _) {
        final u = updates;
        final r = u.release;
        final step = u.step;
        Widget busyRow(String text) => Row(children: [
              const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5)),
              const SizedBox(width: 12),
              Expanded(child: Text(text)),
            ]);
        final showRelease = r != null &&
            const {UpdateStep.available, UpdateStep.error, UpdateStep.installing, UpdateStep.needsPermission}
                .contains(step);
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.updInstalled(u.installedVersion.isEmpty ? '…' : u.installedVersion), style: t.textTheme.bodyLarge),
          const SizedBox(height: 8),
          SettingRow(
            label: l.updAuto,
            control: Switch(value: u.autoCheck, onChanged: u.setAutoCheck),
          ),
          SettingRow(
            label: l.updPre,
            control: Switch(value: u.includePrerelease, onChanged: u.busy ? null : u.setIncludePrerelease),
          ),
          const SizedBox(height: 8),
          switch (step) {
            UpdateStep.checking => busyRow(l.updChecking),
            UpdateStep.upToDate => Text(l.updUpToDate, style: TextStyle(color: t.colorScheme.primary)),
            UpdateStep.downloading => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.updDownloading((u.progress * 100).round())),
                const SizedBox(height: 8),
                LinearProgressIndicator(value: u.progress),
                TextButton(onPressed: u.cancelDownload, child: Text(l.cancel)),
              ]),
            UpdateStep.verifying => busyRow(l.updVerifying),
            UpdateStep.installing => Text(l.updInstalling, style: TextStyle(color: t.colorScheme.primary)),
            UpdateStep.needsPermission => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.updNeedPermission, style: TextStyle(color: t.colorScheme.tertiary)),
                TextButton(onPressed: u.openPermissionSettings, child: Text(l.updOpenPermission)),
              ]),
            UpdateStep.error when u.failure != null =>
              Text(failureText(l, u.failure!), style: TextStyle(color: t.colorScheme.error)),
            _ => const SizedBox.shrink(),
          },
          if (showRelease) ...[
            const SizedBox(height: 12),
            Text(
              l.updAvailable(r.version, r.prerelease ? l.updKindTest : l.updKindStable, _size(r.size)),
              style: t.textTheme.titleMedium,
            ),
            if (r.notes.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 200),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: t.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SingleChildScrollView(child: Text(r.notes.trim(), style: t.textTheme.bodySmall)),
              ),
            ],
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: step == UpdateStep.installing || step == UpdateStep.needsPermission
                  ? null
                  : u.downloadAndInstall,
              icon: const Icon(Icons.system_update_rounded),
              label: Text(step == UpdateStep.error ? l.updRetry : l.updInstall),
            ),
          ],
          const SizedBox(height: 8),
          FilledButton.tonal(onPressed: u.busy ? null : u.check, child: Text(l.updCheck)),
          const SizedBox(height: 8),
          Text(l.updHelp, style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.outline)),
        ]);
      },
    );
  }
}

/// Tarjeta «Actualizaciones de la app» (pestaña Opciones).
class UpdatesCard extends StatelessWidget {
  const UpdatesCard({super.key, required this.updates});
  final UpdateController updates;

  @override
  Widget build(BuildContext context) => SectionCard(
        title: AppLocalizations.of(context).updTitle,
        icon: Icons.system_update_rounded,
        child: UpdatesPanel(updates: updates),
      );
}

/// El actualizador en un diálogo: desde «Acerca de» y desde la banda de versión nueva (también sin cooler).
Future<void> showUpdates(BuildContext context, UpdateController updates) {
  final l = AppLocalizations.of(context);
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.system_update_rounded),
      title: Text(l.updTitle),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(child: UpdatesPanel(updates: updates)),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.close))],
    ),
  );
}

/// Banda arriba cuando la comprobación automática encuentra una versión nueva.
class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key, required this.updates});
  final UpdateController updates;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: updates,
      builder: (context, _) => !updates.showBanner
          ? const SizedBox.shrink()
          : MaterialBanner(
              leading: const Icon(Icons.system_update_rounded),
              content: Text(l.updBanner(updates.release!.version)),
              actions: [
                TextButton(onPressed: updates.dismiss, child: Text(l.updBannerDismiss)),
                TextButton(onPressed: () => showUpdates(context, updates), child: Text(l.updBannerView)),
              ],
            ),
    );
  }
}
