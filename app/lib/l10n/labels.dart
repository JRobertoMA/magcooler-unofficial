// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import '../protocol.dart';
import '../tablet_thermal.dart';
import 'app_localizations.dart';
import 'l10n.dart';

/// Nombres visibles de los valores del protocolo. El getter usa el idioma actual de la app;
/// `labelFor` permite fijar el idioma (tests, controlador).
extension WorkModeL10n on WorkMode {
  String labelFor(AppLocalizations l) => switch (this) {
        WorkMode.overclock => 'OC',
        WorkMode.smart => 'Smart',
        WorkMode.silent => l.workSilent,
        WorkMode.custom => l.workCustom,
      };
  String descriptionFor(AppLocalizations l) => switch (this) {
        WorkMode.overclock => l.workOverclockDesc,
        WorkMode.smart => l.workSmartDesc,
        WorkMode.silent => l.workSilentDesc,
        WorkMode.custom => l.workCustomDesc,
      };
  String get label => labelFor(l10n);
  String get description => descriptionFor(l10n);
}

extension LightModeL10n on LightMode {
  String labelFor(AppLocalizations l) => switch (this) {
        LightMode.standard => l.lightStandard,
        LightMode.temperature => l.lightTemperature,
        LightMode.macro => 'PixelCanvas',
        LightMode.off => l.lightOff,
      };
  String get label => labelFor(l10n);
}

extension ColorModeL10n on ColorMode {
  String labelFor(AppLocalizations l) => switch (this) {
        ColorMode.none => l.colorPalette,
        ColorMode.solid => l.colorSolid,
        ColorMode.duo => l.colorDuo,
        ColorMode.dynamic => l.colorDynamic,
      };
  String get label => labelFor(l10n);
}

extension ScreenParamL10n on ScreenParam {
  String labelFor(AppLocalizations l) => switch (this) {
        ScreenParam.cooler => l.screenParamTemperature,
        ScreenParam.rotary => l.screenParamFan,
        ScreenParam.power => l.screenParamPower,
      };
  String get label => labelFor(l10n);
}

extension TabletSensorL10n on TabletSensor {
  String labelFor(AppLocalizations l) => switch (this) {
        TabletSensor.back => l.sensorBack,
        TabletSensor.battery => l.sensorBattery,
        TabletSensor.cpu => 'CPU',
        TabletSensor.gpu => 'GPU',
        TabletSensor.skin => l.sensorFront,
        TabletSensor.screen => l.sensorScreen,
      };
  String get label => labelFor(l10n);
}

/// Estado térmico de Android (PowerManager.THERMAL_STATUS_*).
String thermalStatusLabel(AppLocalizations l, int status) => switch (status.clamp(0, 6)) {
      0 => l.thermalNone,
      1 => l.thermalLight,
      2 => l.thermalModerate,
      3 => l.thermalSevere,
      4 => l.thermalCritical,
      5 => l.thermalEmergency,
      _ => l.thermalShutdown,
    };

/// Duración corta: «45 s», «2m 15s», «1h 05m».
String formatDuration(Duration d) {
  if (d.inHours > 0) return '${d.inHours}h ${(d.inMinutes % 60).toString().padLeft(2, '0')}m';
  if (d.inMinutes > 0) return '${d.inMinutes}m ${(d.inSeconds % 60).toString().padLeft(2, '0')}s';
  return '${d.inSeconds} s';
}
