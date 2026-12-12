// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'about_sheet.dart';
import 'connect_panel.dart';

import '../cooler_controller.dart';
import '../update/update_controller.dart';
import '../l10n/app_localizations.dart';
import '../status_bridge.dart';
import '../tablet_thermal.dart';
import 'device_card.dart';
import 'extras_card.dart';
import 'lighting_card.dart';
import 'package:flutter/material.dart';
import 'screen_card.dart';
import 'status_card.dart';
import 'updates_card.dart';
import 'work_mode_card.dart';

class Dashboard extends StatelessWidget {
  const Dashboard({
    super.key,
    required this.controller,
    required this.bridge,
    required this.thermal,
    required this.updates,
  });
  final CoolerController controller;
  final UpdateController updates;
  final StatusBridge bridge;
  final TabletThermalMonitor thermal;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final c = controller;
        return Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            titleSpacing: 24,
            title: Row(children: [
              const Icon(Icons.ac_unit_rounded),
              const SizedBox(width: 12),
              const Text('MagCooler 6Pro'),
              const SizedBox(width: 16),
              _LinkChip(controller: c),
              if (c.firmware != null) ...[
                const SizedBox(width: 8),
                Text('FW ${c.firmware}',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: Theme.of(context).colorScheme.outline)),
              ],
            ]),
            actions: [
              if (c.isConnected)
                IconButton(
                  tooltip: l.tooltipRefresh,
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: c.refreshAll,
                ),
              ValueListenableBuilder(
                valueListenable: bridge.overlay,
                builder: (_, on, _) => IconButton(
                  tooltip: on ? l.tooltipHideBubble : l.tooltipShowBubble,
                  isSelected: on,
                  icon: const Icon(Icons.bubble_chart_outlined),
                  selectedIcon: const Icon(Icons.bubble_chart_rounded),
                  onPressed: () => bridge.setOverlay(!on),
                ),
              ),
              Builder(
                builder: (ctx) => IconButton(
                  tooltip: l.bleLog,
                  icon: const Icon(Icons.terminal_rounded),
                  onPressed: () => Scaffold.of(ctx).openEndDrawer(),
                ),
              ),
              IconButton(
                tooltip: l.about,
                icon: const Icon(Icons.info_outline_rounded),
                onPressed: () => showAbout(context, updates),
              ),
              if (c.isConnected)
                IconButton(
                  tooltip: l.disconnect,
                  icon: const Icon(Icons.link_off_rounded),
                  onPressed: c.disconnect,
                ),
              const SizedBox(width: 12),
            ],
          ),
          endDrawer: _LogDrawer(controller: c),
          body: SafeArea(
            top: false,
            child: Column(children: [
              if (c.lastError != null)
                MaterialBanner(
                  leading: const Icon(Icons.error_outline_rounded),
                  content: Text(c.lastError!),
                  actions: [TextButton(onPressed: c.clearError, child: Text(l.close))],
                ),
              UpdateBanner(updates: updates),
              Expanded(child: c.isConnected ? _Grid(controller: c, thermal: thermal, updates: updates) : ConnectPanel(controller: c)),
            ]),
          ),
        );
      },
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({required this.controller, required this.thermal, required this.updates});
  final CoolerController controller;
  final UpdateController updates;
  final TabletThermalMonitor thermal;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final l = AppLocalizations.of(context);
    const gap = SizedBox(width: 20, height: 20);
    return LayoutBuilder(builder: (context, box) {
      final status = StatusCard(controller: c, monitor: thermal);
      final work = WorkModeCard(controller: c);
      final extras = ExtrasCard(controller: c);
      final updatesCard = UpdatesCard(updates: updates);
      final light = LightingCard(controller: c);
      final screen = ScreenCard(controller: c);
      final tablet = DeviceCard(monitor: thermal);

      // Tablet horizontal: a la izquierda lo que se mira (estado, gráfico y dispositivo, sin
      // desplazarse); a la derecha lo que se toca, en pestañas.
      if (box.maxWidth >= 1100 && box.maxHeight >= 560) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              flex: 7,
              child: Column(children: [
                Expanded(child: StatusCard(controller: c, monitor: thermal, fill: true)),
                gap,
                DeviceCard(monitor: thermal, compact: true),
              ]),
            ),
            gap,
            Expanded(
              flex: 5,
              child: _ControlTabs(tabs: [
                (Icons.ac_unit_rounded, l.tabCooling, work),
                (Icons.light_mode_rounded, l.tabLighting, light),
                (Icons.circle_outlined, l.tabScreen, screen),
                (Icons.settings_rounded, l.tabOptions, Column(children: [extras, gap, updatesCard])),
              ]),
            ),
          ]),
        );
      }
      // Tablet vertical: dos columnas.
      if (box.maxWidth >= 700) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(children: [
            status,
            gap,
            tablet,
            gap,
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Column(children: [work, gap, extras, gap, screen, gap, updatesCard])),
              gap,
              Expanded(child: light),
            ]),
          ]),
        );
      }
      // Teléfono.
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        children: [status, gap, tablet, gap, work, gap, light, gap, extras, gap, screen, gap, updatesCard],
      );
    });
  }
}

class _LinkChip extends StatelessWidget {
  const _LinkChip({required this.controller});
  final CoolerController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (color, text) = switch (controller.link) {
      LinkState.connected => (const Color(0xFF2EE6A0), l.connConnected),
      LinkState.connecting => (Colors.amber, l.chipConnecting),
      LinkState.searching => (Colors.amber, l.chipSearching),
      LinkState.error => (Colors.redAccent, l.chipError),
      LinkState.idle => (Colors.grey, l.connDisconnected),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(text, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class _LogDrawer extends StatelessWidget {
  const _LogDrawer({required this.controller});
  final CoolerController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lines = controller.log.reversed.toList();
    return Drawer(
      width: 520,
      child: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(l.bleLog, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: lines.length,
              itemBuilder: (_, i) => Text(lines[i],
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12, height: 1.5)),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Controles en pestañas (horizontal). IndexedStack conserva el estado de cada pestaña
/// (p. ej. la pestaña interna de Iluminación) al cambiar entre ellas.
class _ControlTabs extends StatefulWidget {
  const _ControlTabs({required this.tabs});
  final List<(IconData, String, Widget)> tabs;

  @override
  State<_ControlTabs> createState() => _ControlTabsState();
}

class _ControlTabsState extends State<_ControlTabs> with SingleTickerProviderStateMixin {
  late final _tab = TabController(length: widget.tabs.length, vsync: this)
    ..addListener(() => setState(() {}));

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Card(
        child: TabBar(
          controller: _tab,
          dividerColor: Colors.transparent,
          indicatorSize: TabBarIndicatorSize.tab,
          splashBorderRadius: BorderRadius.circular(20),
          labelPadding: EdgeInsets.zero,
          tabs: [
            for (final (icon, label, _) in widget.tabs)
              Tab(
                height: 60,
                icon: Icon(icon, size: 20),
                iconMargin: const EdgeInsets.only(bottom: 4),
                child: FittedBox(child: Text(label)),
              ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Expanded(
        child: IndexedStack(
          index: _tab.index,
          sizing: StackFit.expand,
          children: [
            for (final (_, _, child) in widget.tabs) SingleChildScrollView(child: child),
          ],
        ),
      ),
    ]);
  }
}
