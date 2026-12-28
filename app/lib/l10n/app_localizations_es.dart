// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get connPermissionMissing =>
      'Falta el permiso de Bluetooth («Dispositivos cercanos»): abre la app y acéptalo.';

  @override
  String get connBleUnsupported => 'Este dispositivo no soporta Bluetooth LE';

  @override
  String get connWaitingBluetooth => 'Esperando a que se active el Bluetooth…';

  @override
  String get connNotFound => 'No se encontró el MagCooler.';

  @override
  String get connNoService =>
      'El dispositivo no expone el servicio del cooler (¿modelo distinto?)';

  @override
  String get connNoResponse => 'El cooler no respondió.';

  @override
  String get connBluetoothOff => 'El Bluetooth está apagado.';

  @override
  String get connFailed => 'No se pudo conectar.';

  @override
  String connUnavailable(String reason) {
    return 'Cooler no disponible. $reason';
  }

  @override
  String connRetryIn(String reason, int seconds) {
    return '$reason Reintentando en $seconds s…';
  }

  @override
  String get connSearching => 'Buscando el MagCooler 6Pro…';

  @override
  String connConnectingTo(String name) {
    return 'Conectando a $name…';
  }

  @override
  String get connConnected => 'Conectado';

  @override
  String get connDisconnected => 'Desconectado';

  @override
  String get connLost => 'Conexión perdida.';

  @override
  String get chargerNoFastCharge =>
      'Sin carga rápida: la alimentación no da energía suficiente, solo funciona Silencioso.';

  @override
  String get chargerAllModes => 'Todos los modos disponibles.';

  @override
  String chargerUpToLevel4(int volts) {
    return 'Hasta el nivel 4 de Personalizado: el nivel 5 necesita más energía ($volts V).';
  }

  @override
  String get warnNoFastCharge =>
      'La alimentación no da carga rápida (0 V): el cooler solo funciona en Silencioso.';

  @override
  String warnLevel5NeedsVolts(int volts, int required) {
    return 'La alimentación solo da $volts V: el nivel 5 necesita $required V. Se queda en el nivel 4.';
  }

  @override
  String warnModeRejectedPower(String mode, int volts) {
    return 'El cooler no aceptó $mode: la alimentación no da energía suficiente ($volts V).';
  }

  @override
  String warnModeRejected(String mode) {
    return 'El cooler no aceptó el modo $mode.';
  }

  @override
  String get warnPixelRejected =>
      'El cooler no aceptó la animación PixelCanvas';

  @override
  String warnCommandRejected(String cmd, int status) {
    return 'El cooler rechazó el comando 0x$cmd (estado $status)';
  }

  @override
  String get workSilent => 'Silencioso';

  @override
  String get workCustom => 'Personalizado';

  @override
  String workCustomLevel(int level) {
    return 'Custom $level';
  }

  @override
  String get workOverclockDesc => 'Máxima potencia (fuente de 15 V)';

  @override
  String get workSmartDesc => 'Ajuste automático por temperatura';

  @override
  String get workSilentDesc => 'Ventilador optimizado para ruido';

  @override
  String get workCustomDesc => 'Nivel de potencia manual';

  @override
  String get lightStandard => 'Estándar';

  @override
  String get lightTemperature => 'Temperatura';

  @override
  String get lightOff => 'Apagado';

  @override
  String get colorPalette => 'Paleta del efecto';

  @override
  String get colorSolid => 'Sólido';

  @override
  String get colorDuo => 'Dos tonos';

  @override
  String get colorDynamic => 'Dinámico';

  @override
  String get screenParamTemperature => 'Temperatura';

  @override
  String get screenParamFan => 'Ventilador';

  @override
  String get screenParamPower => 'Potencia';

  @override
  String get sensorBack => 'Trasera';

  @override
  String get sensorBattery => 'Batería';

  @override
  String get sensorFront => 'Frontal';

  @override
  String get sensorScreen => 'Pantalla';

  @override
  String get thermalNone => 'Normal';

  @override
  String get thermalLight => 'Leve';

  @override
  String get thermalModerate => 'Moderado';

  @override
  String get thermalSevere => 'Severo';

  @override
  String get thermalCritical => 'Crítico';

  @override
  String get thermalEmergency => 'Emergencia';

  @override
  String get thermalShutdown => 'Apagado';

  @override
  String get thisDevice => 'Este dispositivo';

  @override
  String get tooltipRefresh => 'Releer estado';

  @override
  String get tooltipHideBubble => 'Ocultar burbuja flotante';

  @override
  String get tooltipShowBubble => 'Mostrar burbuja flotante';

  @override
  String get bleLog => 'Registro BLE';

  @override
  String get about => 'Acerca de';

  @override
  String get disconnect => 'Desconectar';

  @override
  String get close => 'Cerrar';

  @override
  String get tabCooling => 'Enfriamiento';

  @override
  String get tabLighting => 'Iluminación';

  @override
  String get tabScreen => 'Pantalla';

  @override
  String get tabOptions => 'Opciones';

  @override
  String get chipConnecting => 'Conectando';

  @override
  String get chipSearching => 'Buscando';

  @override
  String get chipError => 'Error';

  @override
  String get rangeSession => 'Sesión';

  @override
  String get metricFan => 'Ventilador';

  @override
  String get metricPower => 'Potencia';

  @override
  String get metricVoltage => 'Voltaje';

  @override
  String get noFastChargeShort => 'Sin carga rápida';

  @override
  String get hotSide => 'Lado caliente';

  @override
  String get coldSide => 'Lado frío';

  @override
  String get coldSidePeltier => 'Lado frío (placa Peltier)';

  @override
  String get temperatures => 'Temperaturas';

  @override
  String get statusTitle => 'Estado';

  @override
  String get chooseSensor => 'Elegir sensor';

  @override
  String get newSession => 'Nueva sesión';

  @override
  String sessionOf(String duration) {
    return 'Sesión de $duration';
  }

  @override
  String thermalStatusValue(String value) {
    return 'Estado térmico: $value';
  }

  @override
  String readableSensors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sensores legibles',
      one: '1 sensor legible',
    );
    return '$_temp0';
  }

  @override
  String get readingSensors => 'Leyendo sensores…';

  @override
  String get statStart => 'Al empezar';

  @override
  String get statChange => 'Cambio';

  @override
  String get statMin => 'Mínimo';

  @override
  String get statMax => 'Máximo';

  @override
  String get statStable => 'Estable (±1 °C)';

  @override
  String get thermalStatus => 'Estado térmico';

  @override
  String get thermalHelp =>
      'El porcentaje indica lo cerca que está el dispositivo de su límite térmico (100% = Android empieza a limitar el rendimiento).';

  @override
  String get coolingModeTitle => 'Modo de enfriamiento';

  @override
  String get powerLevel => 'Nivel de potencia';

  @override
  String get powerLevelHelp =>
      'Los niveles altos enfrían más y hacen más ruido.';

  @override
  String get lightsOff => 'Las luces están apagadas.';

  @override
  String get readingLightMode => 'Leyendo el modo de luz…';

  @override
  String get effect => 'Efecto';

  @override
  String get palette => 'Paleta';

  @override
  String get color => 'Color';

  @override
  String get brightness => 'Brillo';

  @override
  String get speed => 'Velocidad';

  @override
  String get speedSlow => 'Lenta';

  @override
  String get speedMedium => 'Media';

  @override
  String get speedFast => 'Rápida';

  @override
  String get tempCold => 'Frío';

  @override
  String get tempWarm => 'Templado';

  @override
  String get tempHot => 'Caliente';

  @override
  String get tempLightHelp =>
      'El color cambia según la temperatura del lado frío.';

  @override
  String get colors => 'Colores';

  @override
  String get tempRanges => 'Rangos de temperatura';

  @override
  String tempRangesValue(int low, int high) {
    return '< $low°  ·  $low° a $high°  ·  > $high°';
  }

  @override
  String get restoreDefaults => 'Restaurar valores de fábrica';

  @override
  String get saveProfile => 'Guardar perfil';

  @override
  String get name => 'Nombre';

  @override
  String get cancel => 'Cancelar';

  @override
  String get save => 'Guardar';

  @override
  String get profileNameReserved => 'Ese nombre es del perfil de fábrica';

  @override
  String profileSaved(String name) {
    return 'Perfil «$name» guardado';
  }

  @override
  String get unsaved => 'Sin guardar';

  @override
  String profileNamed(String name) {
    return 'Perfil: $name';
  }

  @override
  String get profiles => 'Perfiles';

  @override
  String get deleteProfile => 'Eliminar perfil';

  @override
  String framesShort(int count) {
    return '$count fot.';
  }

  @override
  String get saveAsProfile => 'Guardar como perfil';

  @override
  String animationSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Animación enviada ($count fotogramas)',
      one: 'Animación enviada (1 fotograma)',
    );
    return '$_temp0';
  }

  @override
  String get animationRejected => 'El cooler no aceptó la animación';

  @override
  String get pixelHelp =>
      'Toca un LED para pintarlo con el color elegido; tócalo otra vez para apagarlo. Al abrir se muestra el primer fotograma guardado en el cooler.';

  @override
  String get frames => 'Fotogramas';

  @override
  String get addEmptyFrame => 'Añadir fotograma vacío al final';

  @override
  String get duplicateFrame => 'Copiar este fotograma al final';

  @override
  String get deleteFrame => 'Eliminar fotograma';

  @override
  String get paintAll => 'Pintar todos';

  @override
  String get clearAll => 'Apagar todos';

  @override
  String frameBrightness(int frame) {
    return 'Brillo del fotograma $frame';
  }

  @override
  String get sending => 'Enviando…';

  @override
  String get applyToCooler => 'Aplicar al cooler';

  @override
  String get screenOn => 'Pantalla encendida';

  @override
  String get reading => 'Leyendo…';

  @override
  String get screenSaver => 'Salvapantallas';

  @override
  String get screenSaverHelp =>
      'Muestra en pantalla los datos activados (temperatura, ventilador, potencia)';

  @override
  String get screenData => 'Datos en pantalla';

  @override
  String get screenDataHelp => 'Se muestran en el orden en que los actives';

  @override
  String get background => 'Fondo';

  @override
  String get animations => 'Animaciones';

  @override
  String get images => 'Imágenes';

  @override
  String get customImage => 'Personalizada';

  @override
  String get desktopMode => 'Modo escritorio';

  @override
  String get desktopModeHelp => 'Luz y ventilador sin la placa Peltier';

  @override
  String get lowTempProtection => 'Protección por baja temperatura';

  @override
  String get lowTempProtectionHelp =>
      'Limita lo que enfría el Peltier para evitar condensación';

  @override
  String get minTemperature => 'Temperatura mínima';

  @override
  String get scheduledShutdown => 'Apagado programado';

  @override
  String get disabled => 'Desactivado';

  @override
  String shutdownAfter(String duration) {
    return 'Se apagará tras $duration';
  }

  @override
  String get factoryRainbow => 'Arcoíris (fábrica)';

  @override
  String get notConnected => 'Sin conectar';

  @override
  String get connectHelp =>
      'Conecta el cooler a una alimentación con carga rápida (USB-PD); sin ella solo funciona Silencioso. Cierra Shark Arsenal si está abierta: el cooler solo acepta una conexión.';

  @override
  String get connectNow => 'Conectar ahora';

  @override
  String get connect => 'Conectar';

  @override
  String get aboutDisclaimer =>
      'App no oficial para controlar el Black Shark MagCooler 6Pro. Black Shark y MagCooler son marcas de sus dueños; se citan solo para indicar compatibilidad.';

  @override
  String aboutLicense(String license) {
    return 'Código abierto bajo la $license.';
  }

  @override
  String get aboutDonate =>
      'La app es y seguirá siendo gratuita. Si te resulta útil, puedes apoyar su desarrollo con un donativo.';

  @override
  String get thirdPartyLicenses => 'Licencias de terceros';

  @override
  String get sourceCode => 'Código fuente';

  @override
  String get donatePaypal => 'Donar con PayPal';

  @override
  String get updTitle => 'Actualizaciones de la app';

  @override
  String updInstalled(String version) {
    return 'Versión instalada: $version';
  }

  @override
  String get updHelp =>
      'Las actualizaciones vienen de GitHub Releases del proyecto. Antes de instalar, MagCooler comprueba que el archivo es exactamente el publicado y que está firmado con la misma clave. Se conservan tus ajustes y perfiles. Solo se consulta GitHub cuando lo pides o, si lo activas, al abrir la app como mucho una vez al día.';

  @override
  String get updCheck => 'Buscar actualizaciones';

  @override
  String get updAuto => 'Comprobar al abrir la app (como mucho una vez al día)';

  @override
  String get updPre => 'Incluir versiones de prueba (beta)';

  @override
  String get updChecking => 'Consultando GitHub…';

  @override
  String get updUpToDate => 'Tienes la última versión.';

  @override
  String updAvailable(String version, String kind, String size) {
    return 'Versión $version disponible ($kind, $size)';
  }

  @override
  String get updKindTest => 'versión de prueba';

  @override
  String get updKindStable => 'estable';

  @override
  String get updInstall => 'Descargar e instalar';

  @override
  String updDownloading(int percent) {
    return 'Descargando… $percent%';
  }

  @override
  String get updVerifying => 'Verificando la descarga…';

  @override
  String get updInstalling =>
      'Confirma la instalación en la ventana de Android.';

  @override
  String get updRetry => 'Reintentar';

  @override
  String updBanner(String version) {
    return 'Hay una versión nueva: $version';
  }

  @override
  String get updBannerView => 'Ver';

  @override
  String get updBannerDismiss => 'Descartar';

  @override
  String get updDebugOnly =>
      'La versión de depuración no se actualiza sola: instala la versión release.';

  @override
  String get updNeedPermission =>
      'Permite a MagCooler instalar apps en el ajuste que se acaba de abrir. Al volver, la instalación sigue sola.';

  @override
  String get updOpenPermission => 'Abrir el ajuste';

  @override
  String get updErrNetwork =>
      'No se pudo conectar con GitHub. Revisa la conexión a internet.';

  @override
  String updErrHttp(String code) {
    return 'GitHub respondió HTTP $code';
  }

  @override
  String get updErrDigest =>
      'La descarga no coincide con el archivo publicado (SHA-256). No se instaló.';

  @override
  String get updErrNotApk => 'La descarga no es una APK válida. No se instaló.';

  @override
  String updErrPackage(String package) {
    return 'La APK es de otra app ($package). No se instaló.';
  }

  @override
  String get updErrSignature =>
      'La APK no está firmada con la clave de MagCooler. No se instaló.';

  @override
  String get updErrVersion =>
      'La APK no es más nueva que la versión instalada.';

  @override
  String updErrInstall(String detail) {
    return 'La instalación falló: $detail';
  }

  @override
  String updErrOther(String detail) {
    return 'Error: $detail';
  }

  @override
  String get updInstallCancelled => 'Instalación cancelada.';

  @override
  String get updCancelled => 'Descarga cancelada.';

  @override
  String get updates => 'Actualizaciones';

  @override
  String get imgChoose => 'Elegir imagen…';

  @override
  String get imgChooseHelp =>
      'Sustituye a la imagen personalizada guardada en el cooler. De un GIF se envía un solo fotograma.';

  @override
  String get imgTitle => 'Imagen para la pantalla';

  @override
  String get imgAdjustHelp =>
      'Arrastra para mover y pellizca para ampliar. El círculo es lo que se verá en el cooler.';

  @override
  String imgFrame(int current, int total) {
    return 'Fotograma $current de $total';
  }

  @override
  String get imgFrameHelp =>
      'El cooler no reproduce GIF: elige qué fotograma enviar.';

  @override
  String get imgSend => 'Enviar al cooler';

  @override
  String imgSending(int percent) {
    return 'Enviando… $percent %';
  }

  @override
  String get imgSendingHelp =>
      'Tarda unos 20 segundos. No te alejes del cooler.';

  @override
  String get imgSent => 'Imagen enviada al cooler';

  @override
  String get imgFailed =>
      'No se pudo enviar la imagen completa. Comprueba la conexión e inténtalo de nuevo.';

  @override
  String get imgUnreadable => 'No se pudo abrir esa imagen.';
}
