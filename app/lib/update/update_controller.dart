// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'releases.dart';

enum UpdateStep { idle, checking, upToDate, available, downloading, verifying, needsPermission, installing, error }

/// Motivo de un error del actualizador; la interfaz lo traduce (ui/updates_card.dart).
class UpdateFailure {
  const UpdateFailure(this.code, [this.detail = '']);

  /// network, http, digest, notApk, package, signature, version, install, aborted, cancelled, debugBuild, io.
  final String code;
  final String detail;
}

/// Actualizaciones de la propia app desde GitHub Releases. La búsqueda va en Dart; la descarga, la verificación
/// (SHA‑256, paquete, firma y versionCode) y la instalación, en Android (update/AppUpdater.kt).
class UpdateController extends ChangeNotifier with WidgetsBindingObserver {
  UpdateController({Future<List<dynamic>> Function(String version)? fetch, MethodChannel? channel})
      : _fetch = fetch ?? fetchReleases,
        _ch = channel ?? const MethodChannel('magcooler/update') {
    _ch.setMethodCallHandler(_onNative);
    WidgetsBinding.instance.addObserver(this);
  }

  final Future<List<dynamic>> Function(String version) _fetch;
  final MethodChannel _ch;

  static const _kAuto = 'update_auto';
  static const _kPre = 'update_pre';
  static const _kLast = 'update_last';
  static const _kDismissed = 'update_dismissed';
  static const _day = Duration(hours: 24);

  UpdateStep step = UpdateStep.idle;
  AppRelease? release;
  double progress = 0;
  UpdateFailure? failure;

  /// Versión instalada (sin «-debug»); vacía hasta que responde Android.
  String installedVersion = '';
  bool autoCheck = false;
  bool includePrerelease = false;
  String? dismissedVersion;

  /// APK ya verificada que espera el permiso «Instalar apps desconocidas».
  String? _pendingApk;

  bool get busy =>
      step == UpdateStep.checking || step == UpdateStep.downloading || step == UpdateStep.verifying;

  /// Banda de aviso: versión nueva encontrada que el usuario no descartó.
  bool get showBanner => step == UpdateStep.available && release != null && release!.version != dismissedVersion;

  /// Carga los ajustes y, solo si el usuario activó la comprobación automática, busca como mucho una vez al día.
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    installedVersion =
        (await _ch.invokeMethod<String>('appVersion').catchError((_) => null) ?? '').replaceAll('-debug', '');
    autoCheck = prefs.getBool(_kAuto) ?? false;
    includePrerelease = prefs.getBool(_kPre) ?? installedVersion.contains('-');
    dismissedVersion = prefs.getString(_kDismissed);
    notifyListeners();
    final last = DateTime.fromMillisecondsSinceEpoch(prefs.getInt(_kLast) ?? 0);
    if (autoCheck && DateTime.now().difference(last) >= _day) await check();
  }

  Future<void> setAutoCheck(bool on) async {
    autoCheck = on;
    notifyListeners();
    (await SharedPreferences.getInstance()).setBool(_kAuto, on);
  }

  Future<void> setIncludePrerelease(bool on) async {
    includePrerelease = on;
    notifyListeners();
    (await SharedPreferences.getInstance()).setBool(_kPre, on);
  }

  Future<void> dismiss() async {
    dismissedVersion = release?.version;
    notifyListeners();
    if (dismissedVersion != null) (await SharedPreferences.getInstance()).setString(_kDismissed, dismissedVersion!);
  }

  /// Busca una versión más nueva que la instalada.
  Future<void> check() async {
    if (busy) return;
    _set(UpdateStep.checking);
    try {
      final list = await _fetch(installedVersion);
      (await SharedPreferences.getInstance()).setInt(_kLast, DateTime.now().millisecondsSinceEpoch);
      final found = latestRelease(list, includePrerelease: includePrerelease);
      if (found != null && compareVersions(found.version, installedVersion) > 0) {
        release = found;
        _set(UpdateStep.available);
      } else {
        release = null;
        _set(UpdateStep.upToDate);
      }
    } on ReleasesHttpError catch (e) {
      _fail(UpdateFailure('http', '${e.status}'));
    } on SocketException catch (_) {
      _fail(const UpdateFailure('network'));
    } on TimeoutException catch (_) {
      _fail(const UpdateFailure('network'));
    } on HandshakeException catch (_) {
      _fail(const UpdateFailure('network'));
    } catch (e) {
      _fail(UpdateFailure('io', '$e'));
    }
  }

  /// Descarga, verifica e instala la versión encontrada.
  Future<void> downloadAndInstall() async {
    final r = release;
    if (r == null || busy) return;
    if (await _ch.invokeMethod<bool>('canSelfUpdate') != true) {
      _fail(const UpdateFailure('debugBuild'));
      return;
    }
    progress = 0;
    _set(UpdateStep.downloading);
    try {
      final path = await _ch.invokeMethod<String>('download', {
        'url': r.apkUrl,
        'name': r.apkName,
        'size': r.size,
        'sha256': r.sha256,
      });
      if (path == null) throw PlatformException(code: 'io');
      await _install(path);
    } on PlatformException catch (e) {
      _fail(UpdateFailure(e.code, e.message ?? ''));
    }
  }

  Future<void> _install(String path) async {
    final res = await _ch.invokeMethod<String>('install', path);
    if (res == 'needsPermission') {
      _pendingApk = path;
      _set(UpdateStep.needsPermission);
    } else {
      _set(UpdateStep.installing);
    }
  }

  void cancelDownload() => _ch.invokeMethod('cancel');

  Future<void> openPermissionSettings() => _ch.invokeMethod('openPermissionSettings');

  /// Tras un error, volver a la versión disponible para reintentar.
  void backToAvailable() {
    failure = null;
    _set(release != null ? UpdateStep.available : UpdateStep.idle);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Vuelta del ajuste «Instalar apps desconocidas»: si ya hay permiso, la instalación sigue sola.
    if (state != AppLifecycleState.resumed || step != UpdateStep.needsPermission) return;
    final apk = _pendingApk;
    if (apk == null) return;
    _ch.invokeMethod<bool>('canInstall').then((ok) {
      if (ok == true && step == UpdateStep.needsPermission) {
        _pendingApk = null;
        _install(apk).catchError((Object e) => _fail(UpdateFailure('install', '$e')));
      }
    });
  }

  Future<dynamic> _onNative(MethodCall call) async {
    switch (call.method) {
      case 'progress':
        progress = (call.arguments as num).toDouble().clamp(0, 1);
        notifyListeners();
      case 'verifying':
        _set(UpdateStep.verifying);
      case 'installFailed':
        final m = Map<String, dynamic>.from(call.arguments as Map);
        _fail(UpdateFailure('${m['code']}', '${m['detail'] ?? ''}'));
    }
  }

  void _set(UpdateStep s) {
    step = s;
    if (s != UpdateStep.error) failure = null;
    notifyListeners();
  }

  void _fail(UpdateFailure f) {
    debugPrint('actualizador: ${f.code} ${f.detail}');
    failure = f;
    step = UpdateStep.error;
    notifyListeners();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ch.setMethodCallHandler(null);
    super.dispose();
  }
}
