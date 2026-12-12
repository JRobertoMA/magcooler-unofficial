// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';

import '../cooler_controller.dart';

class ConnectPanel extends StatelessWidget {
  const ConnectPanel({super.key, required this.controller});
  final CoolerController controller;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final c = controller;
    final waiting = c.waitingRetry;
    final busy = !waiting && (c.link == LinkState.searching || c.link == LinkState.connecting);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                width: 72,
                height: 72,
                child: busy || waiting
                    ? const CircularProgressIndicator(strokeWidth: 3)
                    : Icon(Icons.bluetooth_searching_rounded, size: 56, color: t.colorScheme.primary),
              ),
              const SizedBox(height: 24),
              Text(controller.statusText ?? 'Sin conectar',
                  textAlign: TextAlign.center, style: t.textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(
                'Conecta el cooler a una alimentación con carga rápida (USB-PD); sin ella solo funciona '
                'Silencioso. Cierra Shark Arsenal si está abierta: el cooler solo acepta una conexión.',
                textAlign: TextAlign.center,
                style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.outline),
              ),
              const SizedBox(height: 28),
              Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [
                FilledButton.icon(
                  onPressed: busy ? null : c.connect,
                  icon: const Icon(Icons.link_rounded),
                  label: Text(waiting ? 'Conectar ahora' : 'Conectar'),
                  style: FilledButton.styleFrom(minimumSize: const Size(200, 52)),
                ),
                if (waiting || busy)
                  OutlinedButton(
                    onPressed: c.disconnect,
                    style: OutlinedButton.styleFrom(minimumSize: const Size(140, 52)),
                    child: const Text('Cancelar'),
                  ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}
