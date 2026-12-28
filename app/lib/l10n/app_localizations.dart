import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @connPermissionMissing.
  ///
  /// In es, this message translates to:
  /// **'Falta el permiso de Bluetooth («Dispositivos cercanos»): abre la app y acéptalo.'**
  String get connPermissionMissing;

  /// No description provided for @connBleUnsupported.
  ///
  /// In es, this message translates to:
  /// **'Este dispositivo no soporta Bluetooth LE'**
  String get connBleUnsupported;

  /// No description provided for @connWaitingBluetooth.
  ///
  /// In es, this message translates to:
  /// **'Esperando a que se active el Bluetooth…'**
  String get connWaitingBluetooth;

  /// No description provided for @connNotFound.
  ///
  /// In es, this message translates to:
  /// **'No se encontró el MagCooler.'**
  String get connNotFound;

  /// No description provided for @connNoService.
  ///
  /// In es, this message translates to:
  /// **'El dispositivo no expone el servicio del cooler (¿modelo distinto?)'**
  String get connNoService;

  /// No description provided for @connNoResponse.
  ///
  /// In es, this message translates to:
  /// **'El cooler no respondió.'**
  String get connNoResponse;

  /// No description provided for @connBluetoothOff.
  ///
  /// In es, this message translates to:
  /// **'El Bluetooth está apagado.'**
  String get connBluetoothOff;

  /// No description provided for @connFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo conectar.'**
  String get connFailed;

  /// No description provided for @connUnavailable.
  ///
  /// In es, this message translates to:
  /// **'Cooler no disponible. {reason}'**
  String connUnavailable(String reason);

  /// No description provided for @connRetryIn.
  ///
  /// In es, this message translates to:
  /// **'{reason} Reintentando en {seconds} s…'**
  String connRetryIn(String reason, int seconds);

  /// No description provided for @connSearching.
  ///
  /// In es, this message translates to:
  /// **'Buscando el MagCooler 6Pro…'**
  String get connSearching;

  /// No description provided for @connConnectingTo.
  ///
  /// In es, this message translates to:
  /// **'Conectando a {name}…'**
  String connConnectingTo(String name);

  /// No description provided for @connConnected.
  ///
  /// In es, this message translates to:
  /// **'Conectado'**
  String get connConnected;

  /// No description provided for @connDisconnected.
  ///
  /// In es, this message translates to:
  /// **'Desconectado'**
  String get connDisconnected;

  /// No description provided for @connLost.
  ///
  /// In es, this message translates to:
  /// **'Conexión perdida.'**
  String get connLost;

  /// No description provided for @chargerNoFastCharge.
  ///
  /// In es, this message translates to:
  /// **'Sin carga rápida: la alimentación no da energía suficiente, solo funciona Silencioso.'**
  String get chargerNoFastCharge;

  /// No description provided for @chargerAllModes.
  ///
  /// In es, this message translates to:
  /// **'Todos los modos disponibles.'**
  String get chargerAllModes;

  /// No description provided for @chargerUpToLevel4.
  ///
  /// In es, this message translates to:
  /// **'Hasta el nivel 4 de Personalizado: el nivel 5 necesita más energía ({volts} V).'**
  String chargerUpToLevel4(int volts);

  /// No description provided for @warnNoFastCharge.
  ///
  /// In es, this message translates to:
  /// **'La alimentación no da carga rápida (0 V): el cooler solo funciona en Silencioso.'**
  String get warnNoFastCharge;

  /// No description provided for @warnLevel5NeedsVolts.
  ///
  /// In es, this message translates to:
  /// **'La alimentación solo da {volts} V: el nivel 5 necesita {required} V. Se queda en el nivel 4.'**
  String warnLevel5NeedsVolts(int volts, int required);

  /// No description provided for @warnModeRejectedPower.
  ///
  /// In es, this message translates to:
  /// **'El cooler no aceptó {mode}: la alimentación no da energía suficiente ({volts} V).'**
  String warnModeRejectedPower(String mode, int volts);

  /// No description provided for @warnModeRejected.
  ///
  /// In es, this message translates to:
  /// **'El cooler no aceptó el modo {mode}.'**
  String warnModeRejected(String mode);

  /// No description provided for @warnPixelRejected.
  ///
  /// In es, this message translates to:
  /// **'El cooler no aceptó la animación PixelCanvas'**
  String get warnPixelRejected;

  /// No description provided for @warnCommandRejected.
  ///
  /// In es, this message translates to:
  /// **'El cooler rechazó el comando 0x{cmd} (estado {status})'**
  String warnCommandRejected(String cmd, int status);

  /// No description provided for @workSilent.
  ///
  /// In es, this message translates to:
  /// **'Silencioso'**
  String get workSilent;

  /// No description provided for @workCustom.
  ///
  /// In es, this message translates to:
  /// **'Personalizado'**
  String get workCustom;

  /// No description provided for @workCustomLevel.
  ///
  /// In es, this message translates to:
  /// **'Custom {level}'**
  String workCustomLevel(int level);

  /// No description provided for @workOverclockDesc.
  ///
  /// In es, this message translates to:
  /// **'Máxima potencia (fuente de 15 V)'**
  String get workOverclockDesc;

  /// No description provided for @workSmartDesc.
  ///
  /// In es, this message translates to:
  /// **'Ajuste automático por temperatura'**
  String get workSmartDesc;

  /// No description provided for @workSilentDesc.
  ///
  /// In es, this message translates to:
  /// **'Ventilador optimizado para ruido'**
  String get workSilentDesc;

  /// No description provided for @workCustomDesc.
  ///
  /// In es, this message translates to:
  /// **'Nivel de potencia manual'**
  String get workCustomDesc;

  /// No description provided for @lightStandard.
  ///
  /// In es, this message translates to:
  /// **'Estándar'**
  String get lightStandard;

  /// No description provided for @lightTemperature.
  ///
  /// In es, this message translates to:
  /// **'Temperatura'**
  String get lightTemperature;

  /// No description provided for @lightOff.
  ///
  /// In es, this message translates to:
  /// **'Apagado'**
  String get lightOff;

  /// No description provided for @colorPalette.
  ///
  /// In es, this message translates to:
  /// **'Paleta del efecto'**
  String get colorPalette;

  /// No description provided for @colorSolid.
  ///
  /// In es, this message translates to:
  /// **'Sólido'**
  String get colorSolid;

  /// No description provided for @colorDuo.
  ///
  /// In es, this message translates to:
  /// **'Dos tonos'**
  String get colorDuo;

  /// No description provided for @colorDynamic.
  ///
  /// In es, this message translates to:
  /// **'Dinámico'**
  String get colorDynamic;

  /// No description provided for @screenParamTemperature.
  ///
  /// In es, this message translates to:
  /// **'Temperatura'**
  String get screenParamTemperature;

  /// No description provided for @screenParamFan.
  ///
  /// In es, this message translates to:
  /// **'Ventilador'**
  String get screenParamFan;

  /// No description provided for @screenParamPower.
  ///
  /// In es, this message translates to:
  /// **'Potencia'**
  String get screenParamPower;

  /// No description provided for @sensorBack.
  ///
  /// In es, this message translates to:
  /// **'Trasera'**
  String get sensorBack;

  /// No description provided for @sensorBattery.
  ///
  /// In es, this message translates to:
  /// **'Batería'**
  String get sensorBattery;

  /// No description provided for @sensorFront.
  ///
  /// In es, this message translates to:
  /// **'Frontal'**
  String get sensorFront;

  /// No description provided for @sensorScreen.
  ///
  /// In es, this message translates to:
  /// **'Pantalla'**
  String get sensorScreen;

  /// No description provided for @thermalNone.
  ///
  /// In es, this message translates to:
  /// **'Normal'**
  String get thermalNone;

  /// No description provided for @thermalLight.
  ///
  /// In es, this message translates to:
  /// **'Leve'**
  String get thermalLight;

  /// No description provided for @thermalModerate.
  ///
  /// In es, this message translates to:
  /// **'Moderado'**
  String get thermalModerate;

  /// No description provided for @thermalSevere.
  ///
  /// In es, this message translates to:
  /// **'Severo'**
  String get thermalSevere;

  /// No description provided for @thermalCritical.
  ///
  /// In es, this message translates to:
  /// **'Crítico'**
  String get thermalCritical;

  /// No description provided for @thermalEmergency.
  ///
  /// In es, this message translates to:
  /// **'Emergencia'**
  String get thermalEmergency;

  /// No description provided for @thermalShutdown.
  ///
  /// In es, this message translates to:
  /// **'Apagado'**
  String get thermalShutdown;

  /// No description provided for @thisDevice.
  ///
  /// In es, this message translates to:
  /// **'Este dispositivo'**
  String get thisDevice;

  /// No description provided for @tooltipRefresh.
  ///
  /// In es, this message translates to:
  /// **'Releer estado'**
  String get tooltipRefresh;

  /// No description provided for @tooltipHideBubble.
  ///
  /// In es, this message translates to:
  /// **'Ocultar burbuja flotante'**
  String get tooltipHideBubble;

  /// No description provided for @tooltipShowBubble.
  ///
  /// In es, this message translates to:
  /// **'Mostrar burbuja flotante'**
  String get tooltipShowBubble;

  /// No description provided for @bleLog.
  ///
  /// In es, this message translates to:
  /// **'Registro BLE'**
  String get bleLog;

  /// No description provided for @about.
  ///
  /// In es, this message translates to:
  /// **'Acerca de'**
  String get about;

  /// No description provided for @disconnect.
  ///
  /// In es, this message translates to:
  /// **'Desconectar'**
  String get disconnect;

  /// No description provided for @close.
  ///
  /// In es, this message translates to:
  /// **'Cerrar'**
  String get close;

  /// No description provided for @tabCooling.
  ///
  /// In es, this message translates to:
  /// **'Enfriamiento'**
  String get tabCooling;

  /// No description provided for @tabLighting.
  ///
  /// In es, this message translates to:
  /// **'Iluminación'**
  String get tabLighting;

  /// No description provided for @tabScreen.
  ///
  /// In es, this message translates to:
  /// **'Pantalla'**
  String get tabScreen;

  /// No description provided for @tabOptions.
  ///
  /// In es, this message translates to:
  /// **'Opciones'**
  String get tabOptions;

  /// No description provided for @chipConnecting.
  ///
  /// In es, this message translates to:
  /// **'Conectando'**
  String get chipConnecting;

  /// No description provided for @chipSearching.
  ///
  /// In es, this message translates to:
  /// **'Buscando'**
  String get chipSearching;

  /// No description provided for @chipError.
  ///
  /// In es, this message translates to:
  /// **'Error'**
  String get chipError;

  /// No description provided for @rangeSession.
  ///
  /// In es, this message translates to:
  /// **'Sesión'**
  String get rangeSession;

  /// No description provided for @metricFan.
  ///
  /// In es, this message translates to:
  /// **'Ventilador'**
  String get metricFan;

  /// No description provided for @metricPower.
  ///
  /// In es, this message translates to:
  /// **'Potencia'**
  String get metricPower;

  /// No description provided for @metricVoltage.
  ///
  /// In es, this message translates to:
  /// **'Voltaje'**
  String get metricVoltage;

  /// No description provided for @noFastChargeShort.
  ///
  /// In es, this message translates to:
  /// **'Sin carga rápida'**
  String get noFastChargeShort;

  /// No description provided for @hotSide.
  ///
  /// In es, this message translates to:
  /// **'Lado caliente'**
  String get hotSide;

  /// No description provided for @coldSide.
  ///
  /// In es, this message translates to:
  /// **'Lado frío'**
  String get coldSide;

  /// No description provided for @coldSidePeltier.
  ///
  /// In es, this message translates to:
  /// **'Lado frío (placa Peltier)'**
  String get coldSidePeltier;

  /// No description provided for @temperatures.
  ///
  /// In es, this message translates to:
  /// **'Temperaturas'**
  String get temperatures;

  /// No description provided for @statusTitle.
  ///
  /// In es, this message translates to:
  /// **'Estado'**
  String get statusTitle;

  /// No description provided for @chooseSensor.
  ///
  /// In es, this message translates to:
  /// **'Elegir sensor'**
  String get chooseSensor;

  /// No description provided for @newSession.
  ///
  /// In es, this message translates to:
  /// **'Nueva sesión'**
  String get newSession;

  /// No description provided for @sessionOf.
  ///
  /// In es, this message translates to:
  /// **'Sesión de {duration}'**
  String sessionOf(String duration);

  /// No description provided for @thermalStatusValue.
  ///
  /// In es, this message translates to:
  /// **'Estado térmico: {value}'**
  String thermalStatusValue(String value);

  /// No description provided for @readableSensors.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 sensor legible} other{{count} sensores legibles}}'**
  String readableSensors(int count);

  /// No description provided for @readingSensors.
  ///
  /// In es, this message translates to:
  /// **'Leyendo sensores…'**
  String get readingSensors;

  /// No description provided for @statStart.
  ///
  /// In es, this message translates to:
  /// **'Al empezar'**
  String get statStart;

  /// No description provided for @statChange.
  ///
  /// In es, this message translates to:
  /// **'Cambio'**
  String get statChange;

  /// No description provided for @statMin.
  ///
  /// In es, this message translates to:
  /// **'Mínimo'**
  String get statMin;

  /// No description provided for @statMax.
  ///
  /// In es, this message translates to:
  /// **'Máximo'**
  String get statMax;

  /// No description provided for @statStable.
  ///
  /// In es, this message translates to:
  /// **'Estable (±1 °C)'**
  String get statStable;

  /// No description provided for @thermalStatus.
  ///
  /// In es, this message translates to:
  /// **'Estado térmico'**
  String get thermalStatus;

  /// No description provided for @thermalHelp.
  ///
  /// In es, this message translates to:
  /// **'El porcentaje indica lo cerca que está el dispositivo de su límite térmico (100% = Android empieza a limitar el rendimiento).'**
  String get thermalHelp;

  /// No description provided for @coolingModeTitle.
  ///
  /// In es, this message translates to:
  /// **'Modo de enfriamiento'**
  String get coolingModeTitle;

  /// No description provided for @powerLevel.
  ///
  /// In es, this message translates to:
  /// **'Nivel de potencia'**
  String get powerLevel;

  /// No description provided for @powerLevelHelp.
  ///
  /// In es, this message translates to:
  /// **'Los niveles altos enfrían más y hacen más ruido.'**
  String get powerLevelHelp;

  /// No description provided for @lightsOff.
  ///
  /// In es, this message translates to:
  /// **'Las luces están apagadas.'**
  String get lightsOff;

  /// No description provided for @readingLightMode.
  ///
  /// In es, this message translates to:
  /// **'Leyendo el modo de luz…'**
  String get readingLightMode;

  /// No description provided for @effect.
  ///
  /// In es, this message translates to:
  /// **'Efecto'**
  String get effect;

  /// No description provided for @palette.
  ///
  /// In es, this message translates to:
  /// **'Paleta'**
  String get palette;

  /// No description provided for @color.
  ///
  /// In es, this message translates to:
  /// **'Color'**
  String get color;

  /// No description provided for @brightness.
  ///
  /// In es, this message translates to:
  /// **'Brillo'**
  String get brightness;

  /// No description provided for @speed.
  ///
  /// In es, this message translates to:
  /// **'Velocidad'**
  String get speed;

  /// No description provided for @speedSlow.
  ///
  /// In es, this message translates to:
  /// **'Lenta'**
  String get speedSlow;

  /// No description provided for @speedMedium.
  ///
  /// In es, this message translates to:
  /// **'Media'**
  String get speedMedium;

  /// No description provided for @speedFast.
  ///
  /// In es, this message translates to:
  /// **'Rápida'**
  String get speedFast;

  /// No description provided for @tempCold.
  ///
  /// In es, this message translates to:
  /// **'Frío'**
  String get tempCold;

  /// No description provided for @tempWarm.
  ///
  /// In es, this message translates to:
  /// **'Templado'**
  String get tempWarm;

  /// No description provided for @tempHot.
  ///
  /// In es, this message translates to:
  /// **'Caliente'**
  String get tempHot;

  /// No description provided for @tempLightHelp.
  ///
  /// In es, this message translates to:
  /// **'El color cambia según la temperatura del lado frío.'**
  String get tempLightHelp;

  /// No description provided for @colors.
  ///
  /// In es, this message translates to:
  /// **'Colores'**
  String get colors;

  /// No description provided for @tempRanges.
  ///
  /// In es, this message translates to:
  /// **'Rangos de temperatura'**
  String get tempRanges;

  /// No description provided for @tempRangesValue.
  ///
  /// In es, this message translates to:
  /// **'< {low}°  ·  {low}° a {high}°  ·  > {high}°'**
  String tempRangesValue(int low, int high);

  /// No description provided for @restoreDefaults.
  ///
  /// In es, this message translates to:
  /// **'Restaurar valores de fábrica'**
  String get restoreDefaults;

  /// No description provided for @saveProfile.
  ///
  /// In es, this message translates to:
  /// **'Guardar perfil'**
  String get saveProfile;

  /// No description provided for @name.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get name;

  /// No description provided for @cancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get save;

  /// No description provided for @profileNameReserved.
  ///
  /// In es, this message translates to:
  /// **'Ese nombre es del perfil de fábrica'**
  String get profileNameReserved;

  /// No description provided for @profileSaved.
  ///
  /// In es, this message translates to:
  /// **'Perfil «{name}» guardado'**
  String profileSaved(String name);

  /// No description provided for @unsaved.
  ///
  /// In es, this message translates to:
  /// **'Sin guardar'**
  String get unsaved;

  /// No description provided for @profileNamed.
  ///
  /// In es, this message translates to:
  /// **'Perfil: {name}'**
  String profileNamed(String name);

  /// No description provided for @profiles.
  ///
  /// In es, this message translates to:
  /// **'Perfiles'**
  String get profiles;

  /// No description provided for @deleteProfile.
  ///
  /// In es, this message translates to:
  /// **'Eliminar perfil'**
  String get deleteProfile;

  /// No description provided for @framesShort.
  ///
  /// In es, this message translates to:
  /// **'{count} fot.'**
  String framesShort(int count);

  /// No description provided for @saveAsProfile.
  ///
  /// In es, this message translates to:
  /// **'Guardar como perfil'**
  String get saveAsProfile;

  /// No description provided for @animationSent.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{Animación enviada (1 fotograma)} other{Animación enviada ({count} fotogramas)}}'**
  String animationSent(int count);

  /// No description provided for @animationRejected.
  ///
  /// In es, this message translates to:
  /// **'El cooler no aceptó la animación'**
  String get animationRejected;

  /// No description provided for @pixelHelp.
  ///
  /// In es, this message translates to:
  /// **'Toca un LED para pintarlo con el color elegido; tócalo otra vez para apagarlo. Al abrir se muestra el primer fotograma guardado en el cooler.'**
  String get pixelHelp;

  /// No description provided for @frames.
  ///
  /// In es, this message translates to:
  /// **'Fotogramas'**
  String get frames;

  /// No description provided for @addEmptyFrame.
  ///
  /// In es, this message translates to:
  /// **'Añadir fotograma vacío al final'**
  String get addEmptyFrame;

  /// No description provided for @duplicateFrame.
  ///
  /// In es, this message translates to:
  /// **'Copiar este fotograma al final'**
  String get duplicateFrame;

  /// No description provided for @deleteFrame.
  ///
  /// In es, this message translates to:
  /// **'Eliminar fotograma'**
  String get deleteFrame;

  /// No description provided for @paintAll.
  ///
  /// In es, this message translates to:
  /// **'Pintar todos'**
  String get paintAll;

  /// No description provided for @clearAll.
  ///
  /// In es, this message translates to:
  /// **'Apagar todos'**
  String get clearAll;

  /// No description provided for @frameBrightness.
  ///
  /// In es, this message translates to:
  /// **'Brillo del fotograma {frame}'**
  String frameBrightness(int frame);

  /// No description provided for @sending.
  ///
  /// In es, this message translates to:
  /// **'Enviando…'**
  String get sending;

  /// No description provided for @applyToCooler.
  ///
  /// In es, this message translates to:
  /// **'Aplicar al cooler'**
  String get applyToCooler;

  /// No description provided for @screenOn.
  ///
  /// In es, this message translates to:
  /// **'Pantalla encendida'**
  String get screenOn;

  /// No description provided for @reading.
  ///
  /// In es, this message translates to:
  /// **'Leyendo…'**
  String get reading;

  /// No description provided for @screenSaver.
  ///
  /// In es, this message translates to:
  /// **'Salvapantallas'**
  String get screenSaver;

  /// No description provided for @screenSaverHelp.
  ///
  /// In es, this message translates to:
  /// **'Muestra en pantalla los datos activados (temperatura, ventilador, potencia)'**
  String get screenSaverHelp;

  /// No description provided for @screenData.
  ///
  /// In es, this message translates to:
  /// **'Datos en pantalla'**
  String get screenData;

  /// No description provided for @screenDataHelp.
  ///
  /// In es, this message translates to:
  /// **'Se muestran en el orden en que los actives'**
  String get screenDataHelp;

  /// No description provided for @background.
  ///
  /// In es, this message translates to:
  /// **'Fondo'**
  String get background;

  /// No description provided for @animations.
  ///
  /// In es, this message translates to:
  /// **'Animaciones'**
  String get animations;

  /// No description provided for @images.
  ///
  /// In es, this message translates to:
  /// **'Imágenes'**
  String get images;

  /// No description provided for @customImage.
  ///
  /// In es, this message translates to:
  /// **'Personalizada'**
  String get customImage;

  /// No description provided for @desktopMode.
  ///
  /// In es, this message translates to:
  /// **'Modo escritorio'**
  String get desktopMode;

  /// No description provided for @desktopModeHelp.
  ///
  /// In es, this message translates to:
  /// **'Luz y ventilador sin la placa Peltier'**
  String get desktopModeHelp;

  /// No description provided for @lowTempProtection.
  ///
  /// In es, this message translates to:
  /// **'Protección por baja temperatura'**
  String get lowTempProtection;

  /// No description provided for @lowTempProtectionHelp.
  ///
  /// In es, this message translates to:
  /// **'Limita lo que enfría el Peltier para evitar condensación'**
  String get lowTempProtectionHelp;

  /// No description provided for @minTemperature.
  ///
  /// In es, this message translates to:
  /// **'Temperatura mínima'**
  String get minTemperature;

  /// No description provided for @scheduledShutdown.
  ///
  /// In es, this message translates to:
  /// **'Apagado programado'**
  String get scheduledShutdown;

  /// No description provided for @disabled.
  ///
  /// In es, this message translates to:
  /// **'Desactivado'**
  String get disabled;

  /// No description provided for @shutdownAfter.
  ///
  /// In es, this message translates to:
  /// **'Se apagará tras {duration}'**
  String shutdownAfter(String duration);

  /// No description provided for @factoryRainbow.
  ///
  /// In es, this message translates to:
  /// **'Arcoíris (fábrica)'**
  String get factoryRainbow;

  /// No description provided for @notConnected.
  ///
  /// In es, this message translates to:
  /// **'Sin conectar'**
  String get notConnected;

  /// No description provided for @connectHelp.
  ///
  /// In es, this message translates to:
  /// **'Conecta el cooler a una alimentación con carga rápida (USB-PD); sin ella solo funciona Silencioso. Cierra Shark Arsenal si está abierta: el cooler solo acepta una conexión.'**
  String get connectHelp;

  /// No description provided for @connectNow.
  ///
  /// In es, this message translates to:
  /// **'Conectar ahora'**
  String get connectNow;

  /// No description provided for @connect.
  ///
  /// In es, this message translates to:
  /// **'Conectar'**
  String get connect;

  /// No description provided for @aboutDisclaimer.
  ///
  /// In es, this message translates to:
  /// **'App no oficial para controlar el Black Shark MagCooler 6Pro. Black Shark y MagCooler son marcas de sus dueños; se citan solo para indicar compatibilidad.'**
  String get aboutDisclaimer;

  /// No description provided for @aboutLicense.
  ///
  /// In es, this message translates to:
  /// **'Código abierto bajo la {license}.'**
  String aboutLicense(String license);

  /// No description provided for @aboutDonate.
  ///
  /// In es, this message translates to:
  /// **'La app es y seguirá siendo gratuita. Si te resulta útil, puedes apoyar su desarrollo con un donativo.'**
  String get aboutDonate;

  /// No description provided for @thirdPartyLicenses.
  ///
  /// In es, this message translates to:
  /// **'Licencias de terceros'**
  String get thirdPartyLicenses;

  /// No description provided for @sourceCode.
  ///
  /// In es, this message translates to:
  /// **'Código fuente'**
  String get sourceCode;

  /// No description provided for @donatePaypal.
  ///
  /// In es, this message translates to:
  /// **'Donar con PayPal'**
  String get donatePaypal;

  /// No description provided for @updTitle.
  ///
  /// In es, this message translates to:
  /// **'Actualizaciones de la app'**
  String get updTitle;

  /// No description provided for @updInstalled.
  ///
  /// In es, this message translates to:
  /// **'Versión instalada: {version}'**
  String updInstalled(String version);

  /// No description provided for @updHelp.
  ///
  /// In es, this message translates to:
  /// **'Las actualizaciones vienen de GitHub Releases del proyecto. Antes de instalar, MagCooler comprueba que el archivo es exactamente el publicado y que está firmado con la misma clave. Se conservan tus ajustes y perfiles. Solo se consulta GitHub cuando lo pides o, si lo activas, al abrir la app como mucho una vez al día.'**
  String get updHelp;

  /// No description provided for @updCheck.
  ///
  /// In es, this message translates to:
  /// **'Buscar actualizaciones'**
  String get updCheck;

  /// No description provided for @updAuto.
  ///
  /// In es, this message translates to:
  /// **'Comprobar al abrir la app (como mucho una vez al día)'**
  String get updAuto;

  /// No description provided for @updPre.
  ///
  /// In es, this message translates to:
  /// **'Incluir versiones de prueba (beta)'**
  String get updPre;

  /// No description provided for @updChecking.
  ///
  /// In es, this message translates to:
  /// **'Consultando GitHub…'**
  String get updChecking;

  /// No description provided for @updUpToDate.
  ///
  /// In es, this message translates to:
  /// **'Tienes la última versión.'**
  String get updUpToDate;

  /// No description provided for @updAvailable.
  ///
  /// In es, this message translates to:
  /// **'Versión {version} disponible ({kind}, {size})'**
  String updAvailable(String version, String kind, String size);

  /// No description provided for @updKindTest.
  ///
  /// In es, this message translates to:
  /// **'versión de prueba'**
  String get updKindTest;

  /// No description provided for @updKindStable.
  ///
  /// In es, this message translates to:
  /// **'estable'**
  String get updKindStable;

  /// No description provided for @updInstall.
  ///
  /// In es, this message translates to:
  /// **'Descargar e instalar'**
  String get updInstall;

  /// No description provided for @updDownloading.
  ///
  /// In es, this message translates to:
  /// **'Descargando… {percent}%'**
  String updDownloading(int percent);

  /// No description provided for @updVerifying.
  ///
  /// In es, this message translates to:
  /// **'Verificando la descarga…'**
  String get updVerifying;

  /// No description provided for @updInstalling.
  ///
  /// In es, this message translates to:
  /// **'Confirma la instalación en la ventana de Android.'**
  String get updInstalling;

  /// No description provided for @updRetry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get updRetry;

  /// No description provided for @updBanner.
  ///
  /// In es, this message translates to:
  /// **'Hay una versión nueva: {version}'**
  String updBanner(String version);

  /// No description provided for @updBannerView.
  ///
  /// In es, this message translates to:
  /// **'Ver'**
  String get updBannerView;

  /// No description provided for @updBannerDismiss.
  ///
  /// In es, this message translates to:
  /// **'Descartar'**
  String get updBannerDismiss;

  /// No description provided for @updDebugOnly.
  ///
  /// In es, this message translates to:
  /// **'La versión de depuración no se actualiza sola: instala la versión release.'**
  String get updDebugOnly;

  /// No description provided for @updNeedPermission.
  ///
  /// In es, this message translates to:
  /// **'Permite a MagCooler instalar apps en el ajuste que se acaba de abrir. Al volver, la instalación sigue sola.'**
  String get updNeedPermission;

  /// No description provided for @updOpenPermission.
  ///
  /// In es, this message translates to:
  /// **'Abrir el ajuste'**
  String get updOpenPermission;

  /// No description provided for @updErrNetwork.
  ///
  /// In es, this message translates to:
  /// **'No se pudo conectar con GitHub. Revisa la conexión a internet.'**
  String get updErrNetwork;

  /// No description provided for @updErrHttp.
  ///
  /// In es, this message translates to:
  /// **'GitHub respondió HTTP {code}'**
  String updErrHttp(String code);

  /// No description provided for @updErrDigest.
  ///
  /// In es, this message translates to:
  /// **'La descarga no coincide con el archivo publicado (SHA-256). No se instaló.'**
  String get updErrDigest;

  /// No description provided for @updErrNotApk.
  ///
  /// In es, this message translates to:
  /// **'La descarga no es una APK válida. No se instaló.'**
  String get updErrNotApk;

  /// No description provided for @updErrPackage.
  ///
  /// In es, this message translates to:
  /// **'La APK es de otra app ({package}). No se instaló.'**
  String updErrPackage(String package);

  /// No description provided for @updErrSignature.
  ///
  /// In es, this message translates to:
  /// **'La APK no está firmada con la clave de MagCooler. No se instaló.'**
  String get updErrSignature;

  /// No description provided for @updErrVersion.
  ///
  /// In es, this message translates to:
  /// **'La APK no es más nueva que la versión instalada.'**
  String get updErrVersion;

  /// No description provided for @updErrInstall.
  ///
  /// In es, this message translates to:
  /// **'La instalación falló: {detail}'**
  String updErrInstall(String detail);

  /// No description provided for @updErrOther.
  ///
  /// In es, this message translates to:
  /// **'Error: {detail}'**
  String updErrOther(String detail);

  /// No description provided for @updInstallCancelled.
  ///
  /// In es, this message translates to:
  /// **'Instalación cancelada.'**
  String get updInstallCancelled;

  /// No description provided for @updCancelled.
  ///
  /// In es, this message translates to:
  /// **'Descarga cancelada.'**
  String get updCancelled;

  /// No description provided for @updates.
  ///
  /// In es, this message translates to:
  /// **'Actualizaciones'**
  String get updates;

  /// No description provided for @imgChoose.
  ///
  /// In es, this message translates to:
  /// **'Elegir imagen…'**
  String get imgChoose;

  /// No description provided for @imgChooseHelp.
  ///
  /// In es, this message translates to:
  /// **'Sustituye a la imagen personalizada guardada en el cooler. De un GIF se envía un solo fotograma.'**
  String get imgChooseHelp;

  /// No description provided for @imgTitle.
  ///
  /// In es, this message translates to:
  /// **'Imagen para la pantalla'**
  String get imgTitle;

  /// No description provided for @imgAdjustHelp.
  ///
  /// In es, this message translates to:
  /// **'Arrastra para mover y pellizca para ampliar. El círculo es lo que se verá en el cooler.'**
  String get imgAdjustHelp;

  /// No description provided for @imgFrame.
  ///
  /// In es, this message translates to:
  /// **'Fotograma {current} de {total}'**
  String imgFrame(int current, int total);

  /// No description provided for @imgFrameHelp.
  ///
  /// In es, this message translates to:
  /// **'El cooler no reproduce GIF: elige qué fotograma enviar.'**
  String get imgFrameHelp;

  /// No description provided for @imgSend.
  ///
  /// In es, this message translates to:
  /// **'Enviar al cooler'**
  String get imgSend;

  /// No description provided for @imgSending.
  ///
  /// In es, this message translates to:
  /// **'Enviando… {percent} %'**
  String imgSending(int percent);

  /// No description provided for @imgSendingHelp.
  ///
  /// In es, this message translates to:
  /// **'Tarda unos 20 segundos. No te alejes del cooler.'**
  String get imgSendingHelp;

  /// No description provided for @imgSent.
  ///
  /// In es, this message translates to:
  /// **'Imagen enviada al cooler'**
  String get imgSent;

  /// No description provided for @imgFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo enviar la imagen completa. Comprueba la conexión e inténtalo de nuevo.'**
  String get imgFailed;

  /// No description provided for @imgUnreadable.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir esa imagen.'**
  String get imgUnreadable;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
