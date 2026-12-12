// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:convert';
import 'dart:io';

import '../app_info.dart';

/// Versiones semánticas sencillas: «1.2.0», «1.3.0-beta.1». Una versión sin sufijo va después que sus betas.
int compareVersions(String a, String b) {
  (List<int>, String?) split(String v) {
    // Guiones tipográficos → «-»: una etiqueta copiada de un texto puede traerlos.
    final clean = v.trim().replaceAll(RegExp('[‐-—]'), '-').replaceFirst(RegExp('^v'), '');
    final dash = clean.indexOf('-');
    final core = dash < 0 ? clean : clean.substring(0, dash);
    final pre = dash < 0 ? null : clean.substring(dash + 1);
    return ([for (final p in core.split('.')) int.tryParse(p) ?? 0], (pre?.isEmpty ?? true) ? null : pre);
  }

  int comparePre(String a, String b) {
    final xa = a.split('.'), xb = b.split('.');
    for (var i = 0; i < xa.length || i < xb.length; i++) {
      if (i >= xa.length) return -1;
      if (i >= xb.length) return 1;
      final p = int.tryParse(xa[i]), q = int.tryParse(xb[i]);
      final d = p != null && q != null ? p.compareTo(q) : xa[i].compareTo(xb[i]);
      if (d != 0) return d;
    }
    return 0;
  }

  final (ca, pa) = split(a);
  final (cb, pb) = split(b);
  for (var i = 0; i < ca.length || i < cb.length; i++) {
    final d = (i < ca.length ? ca[i] : 0).compareTo(i < cb.length ? cb[i] : 0);
    if (d != 0) return d;
  }
  if (pa == null && pb == null) return 0;
  if (pa == null) return 1;
  if (pb == null) return -1;
  return comparePre(pa, pb);
}

/// Una versión publicada en GitHub Releases con su APK.
class AppRelease {
  const AppRelease({
    required this.version,
    required this.prerelease,
    required this.notes,
    required this.apkName,
    required this.apkUrl,
    required this.size,
    required this.sha256,
  });

  final String version;
  final bool prerelease;
  final String notes;
  final String apkName;
  final String apkUrl;
  final int size;

  /// SHA‑256 en hexadecimal minúsculo, del campo `digest` que calcula GitHub.
  final String sha256;
}

/// La versión más alta de la respuesta de `GET /repos/{repo}/releases` (estable, o también de prueba si
/// [includePrerelease]). Se ignoran los borradores y las versiones sin APK con `digest` SHA‑256.
AppRelease? latestRelease(List<dynamic> releases, {required bool includePrerelease}) {
  final found = <AppRelease>[];
  for (final r in releases.whereType<Map<String, dynamic>>()) {
    if (r['draft'] == true) continue;
    final pre = r['prerelease'] == true;
    if (pre && !includePrerelease) continue;
    final apk = (r['assets'] as List? ?? const []).whereType<Map<String, dynamic>>().where((a) {
      return '${a['name']}'.endsWith('.apk') && '${a['digest']}'.startsWith('sha256:');
    }).firstOrNull;
    if (apk == null) continue;
    final notes = '${r['body'] ?? ''}'.replaceAll('\r', '');
    found.add(AppRelease(
      version: '${r['tag_name']}'.replaceFirst(RegExp('^v'), ''),
      prerelease: pre,
      notes: notes.length > 1500 ? notes.substring(0, 1500) : notes,
      apkName: '${apk['name']}',
      apkUrl: '${apk['browser_download_url']}',
      size: (apk['size'] as num?)?.toInt() ?? 0,
      sha256: '${apk['digest']}'.substring('sha256:'.length).toLowerCase(),
    ));
  }
  if (found.isEmpty) return null;
  return found.reduce((a, b) => compareVersions(a.version, b.version) >= 0 ? a : b);
}

/// Error HTTP de la API de GitHub.
class ReleasesHttpError implements Exception {
  const ReleasesHttpError(this.status);
  final int status;
}

/// Consulta la API pública de GitHub (sin claves ni datos del usuario; solo el nombre y la versión de la app).
Future<List<dynamic>> fetchReleases(String installedVersion) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final req = await client.getUrl(Uri.https('api.github.com', '/repos/${AppInfo.githubRepo}/releases', {'per_page': '10'}));
    req.headers
      ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json')
      ..set(HttpHeaders.userAgentHeader, 'MagCooler/$installedVersion');
    final res = await req.close().timeout(const Duration(seconds: 15));
    final body = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw ReleasesHttpError(res.statusCode);
    return jsonDecode(body) as List<dynamic>;
  } finally {
    client.close(force: true);
  }
}
