// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:magcooler/pixel_profiles.dart';
import 'package:magcooler/protocol.dart';

List<int> h(String s) => [for (final p in s.split(' ')) int.parse(p, radix: 16)];

void main() {
  test('consultas: A5 04 CMD + suma', () {
    expect(Br62Commands.getLightMode(), [0xA5, 0x04, 0x11, 0xBA]);
    expect(Br62Commands.heartbeat(), [0xA5, 0x04, 0x05, 0xAE]);
    expect(Br62Commands.getWorkMode(), [0xA5, 0x04, 0x41, 0xEA]);
  });

  test('modo de trabajo (tramas de la app oficial)', () {
    expect(Br62Commands.setWorkMode(WorkMode.overclock), h('A5 06 40 00 00 EB'));
    expect(Br62Commands.setWorkMode(WorkMode.silent, 3), h('A5 06 40 02 00 ED'));
    expect(Br62Commands.setWorkMode(WorkMode.custom, 4), h('A5 06 40 03 04 F2'));
    expect(Br62Commands.setWorkMode(WorkMode.custom, 9), h('A5 06 40 03 04 F2'));
  });

  test('protección, escritorio y apagado (tramas de la app oficial)', () {
    expect(Br62Commands.setProtect(true), h('A5 05 42 01 ED'));
    expect(Br62Commands.setProtect(false), h('A5 05 42 00 EC'));
    expect(Br62Commands.setProtectVal(-25), h('A5 05 44 E7 D5'));
    expect(Br62Commands.setProtectVal(-10), h('A5 05 44 F6 E4'));
    expect(Br62Commands.setProtectVal(5), h('A5 05 44 00 EE')); // máx. 0 °C
    expect(Br62Commands.setDesktop(true), h('A5 05 06 01 B1'));
    expect(Br62Commands.setShutdown(1), h('A5 05 08 01 B3')); // 30 min
    expect(Br62Commands.setShutdown(6), h('A5 05 08 06 B8')); // 3 h
    expect(Br62Commands.setShutdown(0), h('A5 05 08 00 B2'));
    expect(Br62Commands.setShutdown(25), h('A5 05 08 18 CA')); // el cooler rechaza 25
  });

  test('PixelCanvas: tramas reales del editor oficial (LED 8 rojo, LED 9 verde)', () {
    final f0 = PixelFrame(brightness: 100)..leds[8] = const Color(0xFFFF0000);
    final f1 = PixelFrame(brightness: 20)..leds[9] = const Color(0xFF30FF00);
    final frames = Br62Commands.setPixelCanvas([f0, f1]);
    expect(frames[0], h('A5 3C 12 02 02 00 C8 00 00 00 64 ${List.filled(8, '00 00 00').join(' ')} FF 00 00 '
        '${List.filled(7, '00 00 00').join(' ')} 22'));
    expect(frames[1], h('A5 3C 12 02 02 01 C8 00 00 00 14 ${List.filled(9, '00 00 00').join(' ')} 30 FF 00 '
        '${List.filled(6, '00 00 00').join(' ')} 03'));

    final back = parsePixelFrame(parseFrames(frames[1]).single);
    expect(back.brightness, 20);
    expect(back.leds[9].toARGB32(), 0xFF30FF00);
    expect(back.leds.where((c) => c != PixelFrame.off).length, 1);
  });

  test('perfil de fábrica = tramas reales de «配置A»', () {
    final frames = Br62Commands.setPixelCanvas(PixelProfile.factory.frames);
    expect(frames.length, 15);
    expect(frames[0], h('A5 3C 12 02 0F 00 C8 00 00 00 28 ${List.filled(16, 'FF 00 55').join(' ')} 34'));
    expect(frames[14], h('A5 3C 12 02 0F 0E C8 00 00 00 28 ${List.filled(16, 'FF 00 00').join(' ')} F2'));
  });

  test('perfil PixelCanvas: JSON ida y vuelta', () {
    final f = PixelFrame(brightness: 60)..leds[3] = const Color(0xFF12AB34);
    final back = PixelProfile.fromJson(PixelProfile('prueba', [f, PixelFrame()]).toJson())!;
    expect(back.name, 'prueba');
    expect(back.frames.length, 2);
    expect(back.frames[0].brightness, 60);
    expect(back.frames[0].leds[3].toARGB32(), 0xFF12AB34);
    expect(back.frames[1].leds.length, PixelFrame.ledCount);
  });

  test('pantalla (tramas de la app oficial)', () {
    expect(Br62Commands.setScreen(on: false, saver: true), h('A5 06 C0 00 01 6C'));
    expect(Br62Commands.setScreen(on: true, saver: true), h('A5 06 C0 01 01 6D'));
    expect(Br62Commands.setWallpaper(1), h('A5 05 C2 01 6D'));
    expect(Br62Commands.setWallpaper(Wallpaper.custom), h('A5 05 C2 0A 76'));
    expect(Br62Commands.setScreenParams([ScreenParam.rotary, ScreenParam.cooler]), h('A5 08 C9 02 02 01 00 7B'));
    expect(Br62Commands.setScreenParams([ScreenParam.rotary, ScreenParam.cooler, ScreenParam.power]),
        h('A5 08 C9 03 02 01 03 7F'));
    expect(parseScreenParams(parseFrames(h('A5 08 CA 03 02 03 01 80')).single),
        [ScreenParam.rotary, ScreenParam.power, ScreenParam.cooler]);
  });

  test('Restore to Default de la app oficial', () {
    expect(Br62Commands.setStandardLight(StandardLight.defaults),
        h('A5 10 12 00 01 A0 0F 50 00 00 00 00 00 00 00 C7'));
  });

  test('Blink Pulse sólido rojo (app oficial)', () {
    const l = StandardLight(
      effect: 7,
      speed: 650,
      brightness: 80,
      colorMode: ColorMode.solid,
      colors: [Color(0xFFFF0000)],
    );
    expect(Br62Commands.setStandardLight(l), h('A5 10 12 00 07 8A 02 50 01 FF 00 00 00 00 00 AA'));
  });

  test('dos tonos: byte8 = 2 y ambos colores', () {
    const l = StandardLight(
      effect: 7,
      speed: 650,
      brightness: 80,
      colorMode: ColorMode.duo,
      colors: [Color(0xFFFF0000), Color(0xFF0000FF)],
    );
    expect(Br62Commands.setStandardLight(l), h('A5 10 12 00 07 8A 02 50 02 FF 00 00 00 00 FF AA'));
  });

  test('normalizedFor ajusta modo de color, colores y velocidad', () {
    final chase = StandardLight.defaults.normalizedFor(10);
    expect(chase.colorMode, ColorMode.duo);
    expect(chase.colors.length, 2);
    expect(chase.speed, 500);

    final glow = chase.normalizedFor(8);
    expect(glow.colorMode, ColorMode.solid);
    expect(glow.colors.map((c) => c.toARGB32()), [0xFFFF0000]);
    expect(glow.speed, staticSpeed);

    final rainbow = glow.normalizedFor(3);
    expect(rainbow.colorMode, ColorMode.none);
    expect(rainbow.colors, isEmpty);
    expect(rainbow.speed, 800);
  });

  test('blanco: se cambia al pasar a Blink Pulse / Breathe Sync', () {
    const glow = StandardLight(effect: 8, speed: 255, colorMode: ColorMode.solid, colors: [white]);
    expect(effectFor(8).allowsWhite, isTrue);
    expect(effectFor(7).allowsWhite, isFalse);
    expect(glow.normalizedFor(7).colors, [defaultSolid]);
    expect(glow.normalizedFor(9).colors, [defaultSolid]);
    expect(glow.normalizedFor(10).colors, [white, defaultDuo[1]]);
  });

  test('luz por temperatura (app oficial, valores de fábrica)', () {
    expect(Br62Commands.setTemperatureLight(TemperatureLight.defaults),
        h('A5 12 12 01 02 F6 00 03 35 6B FF FF 99 00 FF 00 1B 16'));
  });

  test('parser: luz por temperatura', () {
    final f = parseFrames(h('A5 12 14 01 02 F6 00 03 35 6B FF FF 99 00 FF 00 1B 18')).single;
    final t = parseTemperatureLight(f);
    expect(t.low, -10);
    expect(t.high, 0);
    expect(t.colors.map((c) => c.toARGB32()), [0xFF356BFF, 0xFFFF9900, 0xFFFF001B]);
  });

  test('parser: heartbeat real', () {
    final f = parseFrames(h('A5 0A 05 17 1E C4 0E 19 0F E3')).single;
    expect(f.s8(3), 23); // lado frío
    expect(f.s8(4), 30); // lado caliente
    expect(f[5] | (f[6] << 8), 3780); // rpm
    expect(f[7], 25); // W
    expect(f[8], 15); // V
  });

  test('parser: luz estándar ida y vuelta + ACK', () {
    const l = StandardLight(
      effect: 9,
      speed: 1500,
      brightness: 60,
      colorMode: ColorMode.duo,
      colors: [Color(0xFFFF0000), Color(0xFF00FF00)],
    );
    final bytes = Br62Commands.setStandardLight(l);
    bytes[2] = Cmd.getLightParams;
    final frames = parseFrames([
      ...Br62Commands.withChecksum(bytes.sublist(0, 15)),
      ...h('A5 05 12 01 BD'),
    ]);
    final back = parseStandardLight(frames[0]);
    expect(back.effect, 9);
    expect(back.speed, 1500);
    expect(back.brightness, 60);
    expect(back.colorMode, ColorMode.duo);
    expect(back.colors.map((c) => c.toARGB32()), [0xFFFF0000, 0xFF00FF00]);
    expect(Cmd.setters.contains(frames[1].cmd), isTrue);
    expect(frames[1].status, 1);
  });
}
