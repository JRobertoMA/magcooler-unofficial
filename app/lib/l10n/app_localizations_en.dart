// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get connPermissionMissing =>
      'Bluetooth permission missing (\"Nearby devices\"): open the app and allow it.';

  @override
  String get connBleUnsupported => 'This device doesn\'t support Bluetooth LE';

  @override
  String get connWaitingBluetooth => 'Waiting for Bluetooth to turn on…';

  @override
  String get connNotFound => 'MagCooler not found.';

  @override
  String get connNoService =>
      'The device doesn\'t expose the cooler service (different model?)';

  @override
  String get connNoResponse => 'The cooler didn\'t respond.';

  @override
  String get connBluetoothOff => 'Bluetooth is off.';

  @override
  String get connFailed => 'Couldn\'t connect.';

  @override
  String connUnavailable(String reason) {
    return 'Cooler unavailable. $reason';
  }

  @override
  String connRetryIn(String reason, int seconds) {
    return '$reason Retrying in $seconds s…';
  }

  @override
  String get connSearching => 'Looking for the MagCooler 6Pro…';

  @override
  String connConnectingTo(String name) {
    return 'Connecting to $name…';
  }

  @override
  String get connConnected => 'Connected';

  @override
  String get connDisconnected => 'Disconnected';

  @override
  String get connLost => 'Connection lost.';

  @override
  String get chargerNoFastCharge =>
      'No fast charging: the power supply can\'t deliver enough power, only Silent works.';

  @override
  String get chargerAllModes => 'All modes available.';

  @override
  String chargerUpToLevel4(int volts) {
    return 'Up to Custom level 4: level 5 needs more power ($volts V).';
  }

  @override
  String get warnNoFastCharge =>
      'The power supply has no fast charging (0 V): the cooler only works in Silent.';

  @override
  String warnLevel5NeedsVolts(int volts, int required) {
    return 'The power supply only gives $volts V: level 5 needs $required V. Staying at level 4.';
  }

  @override
  String warnModeRejectedPower(String mode, int volts) {
    return 'The cooler didn\'t accept $mode: the power supply can\'t deliver enough power ($volts V).';
  }

  @override
  String warnModeRejected(String mode) {
    return 'The cooler didn\'t accept $mode mode.';
  }

  @override
  String get warnPixelRejected =>
      'The cooler didn\'t accept the PixelCanvas animation';

  @override
  String warnCommandRejected(String cmd, int status) {
    return 'The cooler rejected command 0x$cmd (status $status)';
  }

  @override
  String get workSilent => 'Silent';

  @override
  String get workCustom => 'Custom';

  @override
  String workCustomLevel(int level) {
    return 'Custom $level';
  }

  @override
  String get workOverclockDesc => 'Maximum power (15 V supply)';

  @override
  String get workSmartDesc => 'Automatic, based on temperature';

  @override
  String get workSilentDesc => 'Fan tuned for low noise';

  @override
  String get workCustomDesc => 'Manual power level';

  @override
  String get lightStandard => 'Standard';

  @override
  String get lightTemperature => 'Temperature';

  @override
  String get lightOff => 'Off';

  @override
  String get colorPalette => 'Effect palette';

  @override
  String get colorSolid => 'Solid';

  @override
  String get colorDuo => 'Two tones';

  @override
  String get colorDynamic => 'Dynamic';

  @override
  String get screenParamTemperature => 'Temperature';

  @override
  String get screenParamFan => 'Fan';

  @override
  String get screenParamPower => 'Power';

  @override
  String get sensorBack => 'Back';

  @override
  String get sensorBattery => 'Battery';

  @override
  String get sensorFront => 'Front';

  @override
  String get sensorScreen => 'Screen';

  @override
  String get thermalNone => 'Normal';

  @override
  String get thermalLight => 'Light';

  @override
  String get thermalModerate => 'Moderate';

  @override
  String get thermalSevere => 'Severe';

  @override
  String get thermalCritical => 'Critical';

  @override
  String get thermalEmergency => 'Emergency';

  @override
  String get thermalShutdown => 'Shutdown';

  @override
  String get thisDevice => 'This device';

  @override
  String get tooltipRefresh => 'Reload status';

  @override
  String get tooltipHideBubble => 'Hide floating bubble';

  @override
  String get tooltipShowBubble => 'Show floating bubble';

  @override
  String get bleLog => 'BLE log';

  @override
  String get about => 'About';

  @override
  String get disconnect => 'Disconnect';

  @override
  String get close => 'Close';

  @override
  String get tabCooling => 'Cooling';

  @override
  String get tabLighting => 'Lighting';

  @override
  String get tabScreen => 'Screen';

  @override
  String get tabOptions => 'Options';

  @override
  String get chipConnecting => 'Connecting';

  @override
  String get chipSearching => 'Searching';

  @override
  String get chipError => 'Error';

  @override
  String get rangeSession => 'Session';

  @override
  String get metricFan => 'Fan';

  @override
  String get metricPower => 'Power';

  @override
  String get metricVoltage => 'Voltage';

  @override
  String get noFastChargeShort => 'No fast charging';

  @override
  String get hotSide => 'Hot side';

  @override
  String get coldSide => 'Cold side';

  @override
  String get coldSidePeltier => 'Cold side (Peltier plate)';

  @override
  String get temperatures => 'Temperatures';

  @override
  String get statusTitle => 'Status';

  @override
  String get chooseSensor => 'Choose sensor';

  @override
  String get newSession => 'New session';

  @override
  String sessionOf(String duration) {
    return 'Session: $duration';
  }

  @override
  String thermalStatusValue(String value) {
    return 'Thermal status: $value';
  }

  @override
  String readableSensors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count readable sensors',
      one: '1 readable sensor',
    );
    return '$_temp0';
  }

  @override
  String get readingSensors => 'Reading sensors…';

  @override
  String get statStart => 'At start';

  @override
  String get statChange => 'Change';

  @override
  String get statMin => 'Minimum';

  @override
  String get statMax => 'Maximum';

  @override
  String get statStable => 'Stable (±1 °C)';

  @override
  String get thermalStatus => 'Thermal status';

  @override
  String get thermalHelp =>
      'The percentage shows how close the device is to its thermal limit (100% = Android starts throttling performance).';

  @override
  String get coolingModeTitle => 'Cooling mode';

  @override
  String get powerLevel => 'Power level';

  @override
  String get powerLevelHelp => 'Higher levels cool more and are louder.';

  @override
  String get lightsOff => 'The lights are off.';

  @override
  String get readingLightMode => 'Reading the light mode…';

  @override
  String get effect => 'Effect';

  @override
  String get palette => 'Palette';

  @override
  String get color => 'Color';

  @override
  String get brightness => 'Brightness';

  @override
  String get speed => 'Speed';

  @override
  String get speedSlow => 'Slow';

  @override
  String get speedMedium => 'Medium';

  @override
  String get speedFast => 'Fast';

  @override
  String get tempCold => 'Cold';

  @override
  String get tempWarm => 'Warm';

  @override
  String get tempHot => 'Hot';

  @override
  String get tempLightHelp => 'The color follows the cold-side temperature.';

  @override
  String get colors => 'Colors';

  @override
  String get tempRanges => 'Temperature ranges';

  @override
  String tempRangesValue(int low, int high) {
    return '< $low°  ·  $low° to $high°  ·  > $high°';
  }

  @override
  String get restoreDefaults => 'Restore factory defaults';

  @override
  String get saveProfile => 'Save profile';

  @override
  String get name => 'Name';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get profileNameReserved => 'That name belongs to the factory profile';

  @override
  String profileSaved(String name) {
    return 'Profile \"$name\" saved';
  }

  @override
  String get unsaved => 'Unsaved';

  @override
  String profileNamed(String name) {
    return 'Profile: $name';
  }

  @override
  String get profiles => 'Profiles';

  @override
  String get deleteProfile => 'Delete profile';

  @override
  String framesShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count frames',
      one: '1 frame',
    );
    return '$_temp0';
  }

  @override
  String get saveAsProfile => 'Save as profile';

  @override
  String animationSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Animation sent ($count frames)',
      one: 'Animation sent (1 frame)',
    );
    return '$_temp0';
  }

  @override
  String get animationRejected => 'The cooler didn\'t accept the animation';

  @override
  String get pixelHelp =>
      'Tap an LED to paint it with the chosen color; tap it again to turn it off. When opened, it shows the first frame stored on the cooler.';

  @override
  String get frames => 'Frames';

  @override
  String get addEmptyFrame => 'Add an empty frame at the end';

  @override
  String get duplicateFrame => 'Copy this frame to the end';

  @override
  String get deleteFrame => 'Delete frame';

  @override
  String get paintAll => 'Paint all';

  @override
  String get clearAll => 'Turn all off';

  @override
  String frameBrightness(int frame) {
    return 'Frame $frame brightness';
  }

  @override
  String get sending => 'Sending…';

  @override
  String get applyToCooler => 'Apply to cooler';

  @override
  String get screenOn => 'Screen on';

  @override
  String get reading => 'Reading…';

  @override
  String get screenSaver => 'Screen saver';

  @override
  String get screenSaverHelp =>
      'Shows the enabled data on screen (temperature, fan, power)';

  @override
  String get screenData => 'On-screen data';

  @override
  String get screenDataHelp => 'Shown in the order you enable them';

  @override
  String get background => 'Background';

  @override
  String get animations => 'Animations';

  @override
  String get images => 'Images';

  @override
  String get customImage => 'Custom';

  @override
  String get desktopMode => 'Desktop mode';

  @override
  String get desktopModeHelp => 'Light and fan without the Peltier plate';

  @override
  String get lowTempProtection => 'Low-temperature protection';

  @override
  String get lowTempProtectionHelp =>
      'Limits how cold the Peltier gets to avoid condensation';

  @override
  String get minTemperature => 'Minimum temperature';

  @override
  String get scheduledShutdown => 'Scheduled shutdown';

  @override
  String get disabled => 'Off';

  @override
  String shutdownAfter(String duration) {
    return 'Turns off after $duration';
  }

  @override
  String get factoryRainbow => 'Rainbow (factory)';

  @override
  String get notConnected => 'Not connected';

  @override
  String get connectHelp =>
      'Plug the cooler into a fast-charging (USB-PD) power supply; without it only Silent works. Close Shark Arsenal if it is open: the cooler accepts a single connection.';

  @override
  String get connectNow => 'Connect now';

  @override
  String get connect => 'Connect';

  @override
  String get aboutDisclaimer =>
      'Unofficial app to control the Black Shark MagCooler 6Pro. Black Shark and MagCooler are trademarks of their owners, mentioned only to indicate compatibility.';

  @override
  String aboutLicense(String license) {
    return 'Open source under the $license.';
  }

  @override
  String get aboutDonate =>
      'The app is and will stay free. If you find it useful, you can support its development with a donation.';

  @override
  String get thirdPartyLicenses => 'Third-party licenses';

  @override
  String get sourceCode => 'Source code';

  @override
  String get donatePaypal => 'Donate with PayPal';

  @override
  String get updTitle => 'App updates';

  @override
  String updInstalled(String version) {
    return 'Installed version: $version';
  }

  @override
  String get updHelp =>
      'Updates come from the project\'s GitHub Releases. Before installing, MagCooler checks that the file is exactly the published one and that it is signed with the same key. Your settings and profiles are kept. GitHub is only contacted when you ask or, if you turn it on, when the app opens, at most once a day.';

  @override
  String get updCheck => 'Check for updates';

  @override
  String get updAuto => 'Check when the app opens (at most once a day)';

  @override
  String get updPre => 'Include test versions (beta)';

  @override
  String get updChecking => 'Checking GitHub…';

  @override
  String get updUpToDate => 'You have the latest version.';

  @override
  String updAvailable(String version, String kind, String size) {
    return 'Version $version available ($kind, $size)';
  }

  @override
  String get updKindTest => 'test version';

  @override
  String get updKindStable => 'stable';

  @override
  String get updInstall => 'Download and install';

  @override
  String updDownloading(int percent) {
    return 'Downloading… $percent%';
  }

  @override
  String get updVerifying => 'Verifying the download…';

  @override
  String get updInstalling => 'Confirm the installation in the Android window.';

  @override
  String get updRetry => 'Try again';

  @override
  String updBanner(String version) {
    return 'New version available: $version';
  }

  @override
  String get updBannerView => 'View';

  @override
  String get updBannerDismiss => 'Dismiss';

  @override
  String get updDebugOnly =>
      'The debug version cannot update itself: install the release version.';

  @override
  String get updNeedPermission =>
      'Allow MagCooler to install apps in the settings screen that just opened. When you come back, the installation continues on its own.';

  @override
  String get updOpenPermission => 'Open settings';

  @override
  String get updErrNetwork =>
      'Couldn\'t reach GitHub. Check your internet connection.';

  @override
  String updErrHttp(String code) {
    return 'GitHub answered HTTP $code';
  }

  @override
  String get updErrDigest =>
      'The download does not match the published file (SHA-256). It was not installed.';

  @override
  String get updErrNotApk =>
      'The download is not a valid APK. It was not installed.';

  @override
  String updErrPackage(String package) {
    return 'The APK is for another app ($package). It was not installed.';
  }

  @override
  String get updErrSignature =>
      'The APK is not signed with MagCooler\'s key. It was not installed.';

  @override
  String get updErrVersion =>
      'The APK is not newer than the installed version.';

  @override
  String updErrInstall(String detail) {
    return 'The installation failed: $detail';
  }

  @override
  String updErrOther(String detail) {
    return 'Error: $detail';
  }

  @override
  String get updInstallCancelled => 'Installation cancelled.';

  @override
  String get updCancelled => 'Download cancelled.';

  @override
  String get updates => 'Updates';

  @override
  String get imgChoose => 'Choose image…';

  @override
  String get imgChooseHelp =>
      'Replaces the custom image stored in the cooler. For a GIF, a single frame is sent.';

  @override
  String get imgTitle => 'Screen image';

  @override
  String get imgAdjustHelp =>
      'Drag to move and pinch to zoom. The circle is what the cooler will show.';

  @override
  String imgFrame(int current, int total) {
    return 'Frame $current of $total';
  }

  @override
  String get imgFrameHelp =>
      'The cooler doesn\'t play GIFs: choose which frame to send.';

  @override
  String get imgSend => 'Send to cooler';

  @override
  String imgSending(int percent) {
    return 'Sending… $percent%';
  }

  @override
  String get imgSendingHelp =>
      'This takes about 20 seconds. Keep the device near the cooler.';

  @override
  String get imgSent => 'Image sent to the cooler';

  @override
  String get imgFailed =>
      'The whole image couldn\'t be sent. Check the connection and try again.';

  @override
  String get imgUnreadable => 'That image couldn\'t be opened.';
}
