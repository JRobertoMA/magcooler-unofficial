// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

// Protocolo BLE del Black Shark MagCooler 6Pro (BR62).
// Ver ../PROTOCOL.md: todo lo de este archivo está confirmado con la captura HCI
// de la app oficial del 2026-12-06, salvo donde se indica.

import 'dart:typed_data';
import 'dart:ui' show Color;

class Br62Uuids {
  static const service = '0000f530-1212-efde-1523-785feabcd123';
  static const notify = '0000f531-1212-efde-1523-785feabcd123';
  static const write = '0000f532-1212-efde-1523-785feabcd123';
}

/// Nombres con los que se anuncia el cooler.
const coolerNameKeywords = ['MagCooler 6Pro', 'MagCooler 6pro', 'Skirk Heat Dissipator'];

class Cmd {
  static const firmware = 0x01;
  static const model = 0x02;
  static const heartbeat = 0x05;
  static const setDesktop = 0x06;
  static const getDesktop = 0x07;
  static const setShutdown = 0x08;
  static const getShutdown = 0x09;
  static const setLightMode = 0x10;
  static const getLightMode = 0x11;
  static const setLightParams = 0x12;
  static const lightModeEvent = 0x13;
  static const getLightParams = 0x14;
  static const getTec = 0x31;
  static const setWorkMode = 0x40;
  static const getWorkMode = 0x41;
  static const setProtect = 0x42;
  static const getProtect = 0x43;
  static const setProtectVal = 0x44;
  static const getProtectVal = 0x45;
  static const setScreen = 0xC0;
  static const getScreen = 0xC1;
  static const setWallpaper = 0xC2;
  static const getWallpaper = 0xC3;
  static const setImageInfo = 0xC4;
  static const imageData = 0xC6;
  static const setScreenParams = 0xC9;
  static const getScreenParams = 0xCA;

  /// Comandos «set»: el cooler responde `A5 05 CMD estado CS` (0 = aceptado).
  static const setters = {
    setDesktop, setShutdown, setLightMode, setLightParams, setWorkMode, setProtect, setProtectVal,
    setScreen, setWallpaper, setImageInfo, imageData, setScreenParams,
  };
}

enum WorkMode {
  overclock(0),
  smart(1),
  silent(2),
  custom(3);

  const WorkMode(this.wire);
  final int wire;

  static WorkMode? fromWire(int v) =>
      WorkMode.values.where((m) => m.wire == v).firstOrNull;
}

enum LightMode {
  standard(0),
  temperature(1),
  macro(2),
  off(3);

  const LightMode(this.wire);
  final int wire;

  static LightMode? fromWire(int v) =>
      LightMode.values.where((m) => m.wire == v).firstOrNull;
}

/// Byte 8 del modo estándar: cómo se colorea el efecto.
enum ColorMode {
  none(0),
  solid(1),
  duo(2),
  dynamic(16);

  const ColorMode(this.wire);
  final int wire;

  int get colorCount => switch (this) { solid => 1, duo => 2, _ => 0 };

  static ColorMode fromWire(int v) =>
      ColorMode.values.where((m) => m.wire == v).firstOrNull ?? ColorMode.none;
}

/// Efecto de la lista «Mode» de la app oficial.
class Effect {
  const Effect(this.name, this.ids, this.speeds, this.colorModes);

  final String name;

  /// Ids de firmware. Rainbow Wave usa 1-5, uno por cada paleta.
  final List<int> ids;

  /// Velocidades en ms: [lenta, media, rápida]. `null` = efecto estático.
  final List<int>? speeds;
  final List<ColorMode> colorModes;

  bool get hasPalettes => ids.length > 1;

  /// Con blanco puro (FF FF FF) Blink Pulse y Breathe Sync no encienden los LED.
  bool get allowsWhite => !ids.any((id) => id == 7 || id == 9);

  List<int> speedsFor(int id) =>
      id == 1 ? const [1800, 900, 360] : (speeds ?? const []);
}

const effects = <Effect>[
  Effect('Rainbow Wave', [1, 2, 3, 4, 5], [1600, 800, 480], [ColorMode.none]),
  Effect('Rotating Colors', [6], [7200, 3600, 900], [ColorMode.none]),
  Effect('Blink Pulse', [7], [1280, 650, 400], [ColorMode.solid, ColorMode.duo, ColorMode.dynamic]),
  Effect('Steady Glow', [8], null, [ColorMode.solid]),
  Effect('Breathe Sync', [9], [3000, 1500, 500], [ColorMode.solid, ColorMode.duo, ColorMode.dynamic]),
  Effect('Chase', [10], [750, 500, 250], [ColorMode.duo]),
  Effect('Refresh', [11], [1500, 1000, 500], [ColorMode.none]),
  Effect('Buffer', [12], [2000, 1500, 1000], [ColorMode.none]),
];

Effect effectFor(int id) => effects.firstWhere((e) => e.ids.contains(id), orElse: () => effects.first);

/// Velocidad que manda la app oficial a los efectos estáticos (Steady Glow).
const staticSpeed = 255;
const List<int> brightnessSteps = [20, 40, 60, 80, 100];

const white = Color(0xFFFFFFFF);
const defaultSolid = Color(0xFF4DFF0C);
const defaultDuo = [Color(0xFFFF0000), Color(0xFF0000FF)];

class StandardLight {
  const StandardLight({
    this.effect = 1,
    this.speed = 4000,
    this.brightness = 80,
    this.colorMode = ColorMode.none,
    this.colors = const [],
  });

  /// Lo que envía «Restore to Default» en la app oficial.
  static const defaults = StandardLight();

  final int effect;
  final int speed;
  final int brightness;
  final ColorMode colorMode;
  final List<Color> colors;

  StandardLight copyWith({
    int? effect,
    int? speed,
    int? brightness,
    ColorMode? colorMode,
    List<Color>? colors,
  }) =>
      StandardLight(
        effect: effect ?? this.effect,
        speed: speed ?? this.speed,
        brightness: brightness ?? this.brightness,
        colorMode: colorMode ?? this.colorMode,
        colors: colors ?? this.colors,
      );

  /// Ajusta modo de color, colores y velocidad para que el efecto los acepte.
  StandardLight normalizedFor(int newEffect) {
    final e = effectFor(newEffect);
    final cm = e.colorModes.contains(colorMode) ? colorMode : e.colorModes.first;
    final sp = e.speedsFor(newEffect);
    final speed = sp.isEmpty ? staticSpeed : (sp.contains(this.speed) ? this.speed : sp[1]);
    var cols = colorsFor(cm, colors);
    if (!e.allowsWhite && cols.contains(white)) {
      // Se sustituye por el color por defecto de esa posición.
      final defs = colorsFor(cm, const []);
      cols = [for (var i = 0; i < cols.length; i++) cols[i] == white ? defs[i] : cols[i]];
    }
    return copyWith(effect: newEffect, colorMode: cm, speed: speed, colors: cols);
  }

  static List<Color> colorsFor(ColorMode cm, List<Color> current) {
    final n = cm.colorCount;
    if (n == 0) return const [];
    final defaults = n == 1 ? const [defaultSolid] : defaultDuo;
    return List.generate(n, (i) => i < current.length ? current[i] : defaults[i]);
  }

  @override
  String toString() =>
      'StandardLight(effect=$effect speed=$speed bright=$brightness $colorMode colors=${colors.length})';
}

class TemperatureLight {
  const TemperatureLight({
    this.low = -10,
    this.high = 0,
    this.colors = const [Color(0xFF356BFF), Color(0xFFFF9900), Color(0xFFFF001B)],
  });

  static const defaults = TemperatureLight();
  static const minTemp = -25;
  static const maxTemp = 10;

  /// Por debajo de [low] se usa el color 1; entre [low] y [high] el 2; por encima el 3.
  final int low;
  final int high;
  final List<Color> colors;

  TemperatureLight copyWith({int? low, int? high, List<Color>? colors}) => TemperatureLight(
        low: low ?? this.low,
        high: high ?? this.high,
        colors: colors ?? this.colors,
      );
}

/// Datos que la pantalla va rotando («Parameter Options»).
enum ScreenParam {
  cooler(1),
  rotary(2),
  power(3);

  const ScreenParam(this.wire);
  final int wire;

  static ScreenParam? fromWire(int v) =>
      ScreenParam.values.where((p) => p.wire == v).firstOrNull;
}

/// Fondos de la pantalla: 0-4 animaciones, 5-9 imágenes, 10 la imagen personalizada.
class Wallpaper {
  static const animations = [0, 1, 2, 3, 4];
  static const images = [5, 6, 7, 8, 9];
  static const custom = 10;
}

/// Imagen personalizada de la pantalla: 160×160 en RGB565 little-endian, sin comprimir.
class ScreenImage {
  static const side = 160;
  static const byteCount = side * side * 2;

  /// Datos de imagen que caben en cada paquete `C6`.
  static const chunk = 249;

  /// Número con el que se guarda. La app oficial usa uno por imagen; este es uno de los
  /// que se vieron en sus capturas.
  static const id = 0x15;

  /// Convierte píxeles RGBA de 8 bits (160×160, opacos) al formato del cooler.
  static Uint8List fromRgba(Uint8List rgba) {
    if (rgba.length != side * side * 4) throw ArgumentError.value(rgba.length, 'rgba.length');
    final out = Uint8List(byteCount);
    for (var i = 0, o = 0; i < rgba.length; i += 4, o += 2) {
      final v = ((rgba[i] >> 3) << 11) | ((rgba[i + 1] >> 2) << 5) | (rgba[i + 2] >> 3);
      out[o] = v & 0xff;
      out[o + 1] = v >> 8;
    }
    return out;
  }
}

/// Un fotograma PixelCanvas: 16 LED, el 0 abajo y en sentido horario (el 8 arriba).
class PixelFrame {
  PixelFrame({List<Color>? leds, this.brightness = 100})
      : leds = leds ?? List.filled(PixelFrame.ledCount, off);

  static const ledCount = 16;
  static const off = Color(0xFF000000);
  static const maxFrames = 15;

  final List<Color> leds;
  int brightness;

  PixelFrame copy() => PixelFrame(leds: [...leds], brightness: brightness);
}

class Shutdown {
  static const minutesPerStep = 30;

  /// La app oficial deja elegir 12 h 30 min (25), pero el cooler lo rechaza.
  static const maxSteps = 24;
}

class Protection {
  static const minTemp = -25;
  static const maxTemp = 0;
}

int _c8(double channel) => (channel * 255).round() & 0xff;
List<int> _rgb(Color c) => [_c8(c.r), _c8(c.g), _c8(c.b)];

class Br62Commands {
  static List<int> withChecksum(List<int> body) {
    final sum = body.fold<int>(0, (a, b) => (a + b) & 0xff);
    return [...body, sum];
  }

  static List<int> _query(int cmd) => withChecksum([0xA5, 0x04, cmd]);
  static List<int> _set1(int cmd, int v) => withChecksum([0xA5, 0x05, cmd, v & 0xff]);

  static List<int> firmware() => _query(Cmd.firmware);
  static List<int> model() => _query(Cmd.model);
  static List<int> heartbeat() => _query(Cmd.heartbeat);
  static List<int> getDesktop() => _query(Cmd.getDesktop);
  static List<int> getShutdown() => _query(Cmd.getShutdown);
  static List<int> getLightMode() => _query(Cmd.getLightMode);
  static List<int> getWorkMode() => _query(Cmd.getWorkMode);
  static List<int> getProtect() => _query(Cmd.getProtect);
  static List<int> getProtectVal() => _query(Cmd.getProtectVal);

  static List<int> getLightParams(LightMode m) => _set1(Cmd.getLightParams, m.wire);

  /// Personalizado: niveles 0-4 (la app oficial los muestra como 1-5).
  static List<int> setWorkMode(WorkMode mode, [int level = 0]) => withChecksum(
      [0xA5, 0x06, Cmd.setWorkMode, mode.wire, mode == WorkMode.custom ? level.clamp(0, 4) : 0]);

  /// Para encender las luces otra vez basta con enviar el modo o los parámetros.
  static List<int> setLightMode(LightMode m) => _set1(Cmd.setLightMode, m.wire);

  static List<int> setDesktop(bool on) => _set1(Cmd.setDesktop, on ? 1 : 0);

  static List<int> setProtect(bool on) => _set1(Cmd.setProtect, on ? 1 : 0);

  /// Temperatura mínima del Peltier en °C, con signo (la app oficial: −25…0).
  static List<int> setProtectVal(int celsius) =>
      _set1(Cmd.setProtectVal, celsius.clamp(Protection.minTemp, Protection.maxTemp));

  /// Apagado programado en pasos de 30 min (0 = desactivado, máx. 24 = 12 h).
  static List<int> setShutdown(int steps) =>
      _set1(Cmd.setShutdown, steps.clamp(0, Shutdown.maxSteps));

  static List<int> getScreen() => _query(Cmd.getScreen);
  static List<int> getWallpaper() => _query(Cmd.getWallpaper);
  static List<int> getScreenParams() => _query(Cmd.getScreenParams);

  /// `A5 06 C0 pantalla salvapantallas`.
  static List<int> setScreen({required bool on, required bool saver}) =>
      withChecksum([0xA5, 0x06, Cmd.setScreen, on ? 1 : 0, saver ? 1 : 0]);

  static List<int> setWallpaper(int id) => _set1(Cmd.setWallpaper, id);

  /// Anuncia la subida de una imagen: `A5 0A C4 id tamaño(u24 LE) id+3 00`.
  static List<int> setImageInfo() => withChecksum([
        0xA5, 0x0A, Cmd.setImageInfo, ScreenImage.id,
        ScreenImage.byteCount & 0xff, (ScreenImage.byteCount >> 8) & 0xff, ScreenImage.byteCount >> 16,
        ScreenImage.id + 3, 0x00,
      ]);

  /// Paquetes `A4 LEN C6 índice marca datos CS`: el índice baja hasta 1 y la marca `80`
  /// señala el primero. El cooler confirma cada uno.
  static List<List<int>> imagePackets(Uint8List rgb565) {
    if (rgb565.length != ScreenImage.byteCount) throw ArgumentError.value(rgb565.length, 'rgb565.length');
    final n = (rgb565.length / ScreenImage.chunk).ceil();
    return [
      for (var i = 0; i < n; i++)
        () {
          final start = i * ScreenImage.chunk;
          final data = rgb565.sublist(start, (start + ScreenImage.chunk).clamp(0, rgb565.length));
          return withChecksum([0xA4, data.length + 6, Cmd.imageData, n - i, i == 0 ? 0x80 : 0x00, ...data]);
        }(),
    ];
  }

  /// `A5 08 C9 n p1 p2 p3`: cuántos datos muestra la pantalla y en qué orden.
  static List<int> setScreenParams(List<ScreenParam> order) {
    final ids = [for (final p in order.take(3)) p.wire];
    return withChecksum([
      0xA5, 0x08, Cmd.setScreenParams, ids.length,
      for (var i = 0; i < 3; i++) i < ids.length ? ids[i] : 0,
    ]);
  }

  /// Una trama de 60 bytes por fotograma:
  /// `A5 3C 12 02 total índice C8 00 00 00 brillo RGB×16 CS`.
  static List<List<int>> setPixelCanvas(List<PixelFrame> frames) {
    final n = frames.length.clamp(1, PixelFrame.maxFrames);
    return [
      for (var i = 0; i < n; i++)
        withChecksum([
          0xA5, 0x3C, Cmd.setLightParams, 0x02, n, i, 0xC8, 0x00, 0x00, 0x00,
          frames[i].brightness.clamp(0, 100),
          for (var k = 0; k < PixelFrame.ledCount; k++)
            ..._rgb(k < frames[i].leds.length ? frames[i].leds[k] : PixelFrame.off),
        ]),
    ];
  }

  /// `A5 10 12 00 efecto velLo velHi brillo modoColor R G B R G B CS`.
  /// Enviarlo también activa el modo de luz estándar.
  static List<int> setStandardLight(StandardLight l) {
    final b = List<int>.filled(15, 0);
    b[0] = 0xA5;
    b[1] = 0x10;
    b[2] = Cmd.setLightParams;
    b[3] = 0x00;
    b[4] = l.effect;
    b[5] = l.speed & 0xff;
    b[6] = (l.speed >> 8) & 0xff;
    b[7] = l.brightness;
    b[8] = l.colorMode.wire;
    final n = l.colorMode.colorCount.clamp(0, l.colors.length);
    for (var i = 0; i < n; i++) {
      b.setRange(9 + i * 3, 12 + i * 3, _rgb(l.colors[i]));
    }
    return withChecksum(b);
  }

  /// `A5 12 12 01 02 tBaja tAlta 03 R1 G1 B1 R2 G2 B2 R3 G3 B3 CS`.
  /// Enviarlo también activa el modo de luz por temperatura.
  static List<int> setTemperatureLight(TemperatureLight t) => withChecksum([
        0xA5, 0x12, Cmd.setLightParams, 0x01, 0x02,
        t.low & 0xff, t.high & 0xff, 0x03,
        for (final c in t.colors.take(3)) ..._rgb(c),
      ]);
}

/// Respuesta ya validada (cabecera y longitud).
class Frame {
  Frame(this.bytes);
  final List<int> bytes;
  int get cmd => bytes[2];
  int operator [](int i) => i < bytes.length ? bytes[i] : 0;
  int s8(int i) {
    final v = this[i];
    return v >= 0x80 ? v - 0x100 : v;
  }

  /// En las respuestas a comandos «set»: 0 = aceptado.
  int get status => this[3];

  @override
  String toString() => hex(bytes);
}

String hex(List<int> b) =>
    b.map((e) => e.toRadixString(16).padLeft(2, '0').toUpperCase()).join(' ');

/// Separa una notificación en tramas (puede traer varias o venir truncada).
List<Frame> parseFrames(List<int> data) {
  final out = <Frame>[];
  var i = 0;
  while (i + 4 <= data.length) {
    if (data[i] != 0xA5) {
      i++;
      continue;
    }
    final len = data[i + 1];
    if (len < 4 || i + len > data.length) break;
    final f = data.sublist(i, i + len);
    final sum = f.sublist(0, len - 1).fold<int>(0, (a, b) => (a + b) & 0xff);
    if (sum != f.last) {
      // ignore: avoid_print
      print('BR62 checksum mismatch: ${hex(f)}');
    }
    out.add(Frame(f));
    i += len;
  }
  return out;
}

Color _colorAt(Frame f, int i) => Color.fromARGB(255, f[i], f[i + 1], f[i + 2]);

/// Respuesta a `A5 05 14 00`: mismo layout que el comando 0x12 estándar.
StandardLight parseStandardLight(Frame f) {
  final cm = ColorMode.fromWire(f[8]);
  return StandardLight(
    effect: f[4],
    speed: f[5] | (f[6] << 8),
    brightness: f[7],
    colorMode: cm,
    colors: [for (var i = 0; i < cm.colorCount; i++) _colorAt(f, 9 + i * 3)],
  );
}

/// Fotograma PixelCanvas (respuesta a `14 02` o evento `13 02`).
PixelFrame parsePixelFrame(Frame f) {
  final n = ((f.bytes.length - 12) ~/ 3).clamp(0, PixelFrame.ledCount);
  final leds = [for (var i = 0; i < n; i++) _colorAt(f, 11 + i * 3)];
  while (leds.length < PixelFrame.ledCount) {
    leds.add(PixelFrame.off);
  }
  return PixelFrame(leds: leds, brightness: f[10]);
}

/// Respuesta a `CA`: `n p1 p2 p3`.
List<ScreenParam> parseScreenParams(Frame f) => [
      for (var i = 0; i < f[3].clamp(0, 3); i++) ?ScreenParam.fromWire(f[4 + i]),
    ];

/// Respuesta a `A5 05 14 01`: mismo layout que el comando 0x12 de temperatura.
TemperatureLight parseTemperatureLight(Frame f) {
  final n = f[7].clamp(0, 3);
  return TemperatureLight(
    low: f.s8(5),
    high: f.s8(6),
    colors: [for (var i = 0; i < n; i++) _colorAt(f, 8 + i * 3)],
  );
}
