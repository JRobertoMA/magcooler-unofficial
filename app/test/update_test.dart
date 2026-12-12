// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magcooler/update/releases.dart';
import 'package:magcooler/update/update_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _release(String tag, {bool pre = false, bool draft = false, bool digest = true, String asset = 'MagCooler.apk'}) => {
      'tag_name': tag,
      'prerelease': pre,
      'draft': draft,
      'body': 'Notas $tag',
      'assets': [
        {
          'name': asset,
          'size': 1000,
          'browser_download_url': 'https://github.com/x/y/releases/download/$tag/$asset',
          if (digest) 'digest': 'sha256:ABCDEF',
        },
      ],
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('comparación de versiones', () {
    expect(compareVersions('1.2.0', '1.1.1'), greaterThan(0));
    expect(compareVersions('v1.10.0', '1.9.9'), greaterThan(0));
    expect(compareVersions('1.2', '1.2.0'), 0);
    expect(compareVersions('1.3.0', '1.3.0-beta.2'), greaterThan(0));
    expect(compareVersions('1.3.0-beta.10', '1.3.0-beta.2'), greaterThan(0));
    expect(compareVersions('1.3.0‑beta.1', '1.3.0-beta.1'), 0); // guion tipográfico
    expect(compareVersions('1.1.1', '1.2.0'), lessThan(0));
  });

  test('elige la versión más alta con APK verificable', () {
    final list = [
      _release('v1.3.0-beta.1', pre: true),
      _release('v1.2.0'),
      _release('v1.4.0', draft: true),
      _release('v1.5.0', digest: false),
      _release('v1.6.0', asset: 'notas.zip'),
      _release('v1.1.1'),
    ];
    final stable = latestRelease(list, includePrerelease: false)!;
    expect(stable.version, '1.2.0');
    expect(stable.sha256, 'abcdef');
    expect(stable.apkUrl, endsWith('/v1.2.0/MagCooler.apk'));
    expect(latestRelease(list, includePrerelease: true)!.version, '1.3.0-beta.1');
    expect(latestRelease(const [], includePrerelease: true), isNull);
  });

  group('controlador', () {
    const ch = MethodChannel('magcooler/update');
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(ch, (call) async {
        if (call.method == 'appVersion') return '1.2.0';
        return null;
      });
    });

    test('sin versión nueva → al día; con versión nueva → disponible y banda', () async {
      var list = [_release('v1.2.0'), _release('v1.1.1')];
      final u = UpdateController(fetch: (_) async => list);
      await u.init();
      expect(u.step, UpdateStep.idle, reason: 'no comprueba solo si no se activó');
      await u.check();
      expect(u.step, UpdateStep.upToDate);
      list = [_release('v1.3.0'), ...list];
      await u.check();
      expect(u.step, UpdateStep.available);
      expect(u.release!.version, '1.3.0');
      expect(u.showBanner, isTrue);
      await u.dismiss();
      expect(u.showBanner, isFalse);
      u.dispose();
    });

    test('comprobación automática: solo si está activada y una vez al día', () async {
      var calls = 0;
      SharedPreferences.setMockInitialValues({'update_auto': true});
      final u = UpdateController(fetch: (_) async {
        calls++;
        return [_release('v1.2.0')];
      });
      await u.init();
      expect(calls, 1);
      final again = UpdateController(fetch: (_) async {
        calls++;
        return const [];
      });
      await again.init();
      expect(calls, 1, reason: 'menos de 24 h desde la última');
      u.dispose();
      again.dispose();
    });

    test('error de GitHub → código http', () async {
      final u = UpdateController(fetch: (_) async => throw const ReleasesHttpError(403));
      await u.init();
      await u.check();
      expect(u.step, UpdateStep.error);
      expect(u.failure!.code, 'http');
      expect(u.failure!.detail, '403');
      u.dispose();
    });
  });
}
