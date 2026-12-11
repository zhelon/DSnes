import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:get/get.dart';

/// A newer DSnes release on GitHub.
class AppRelease {
  const AppRelease({required this.version, required this.url, this.apkUrl});

  /// Version without a leading "v", e.g. "0.2.0".
  final String version;

  /// Release page.
  final String url;

  /// First .apk asset, when the release has one.
  final String? apkUrl;

  factory AppRelease.fromJson(Map<String, dynamic> j) {
    String? apk;
    for (final a in (j['assets'] as List?) ?? const []) {
      final name = (a as Map)['name'] as String? ?? '';
      if (name.toLowerCase().endsWith('.apk')) {
        apk = a['browser_download_url'] as String?;
        break;
      }
    }
    return AppRelease(
      version: UpdateService.clean(j['tag_name'] as String? ?? ''),
      url: j['html_url'] as String? ?? UpdateService.releasesPage,
      apkUrl: apk,
    );
  }
}

/// Checks once per start whether GitHub has a newer release than the
/// installed version. Only the public releases API is contacted; nothing
/// about the user is sent.
class UpdateService extends GetxService {
  UpdateService({this.fetchLatest, this.installedVersion});

  static const releasesPage = 'https://github.com/zhelon/DSnes/releases';
  static const _api = 'https://api.github.com/repos/zhelon/DSnes/releases/latest';
  static const _channel = MethodChannel('com.sebappz.dsnes/display');

  /// Test hooks.
  final Future<Map<String, dynamic>?> Function()? fetchLatest;
  final Future<String?> Function()? installedVersion;

  /// Newer release, null while unknown or up to date.
  final available = Rxn<AppRelease>();

  /// The user closed the message for this run.
  bool dismissed = false;

  Future<void> check() async {
    try {
      final current = await (installedVersion ?? _installed)();
      final json = await (fetchLatest ?? _fetch)();
      if (current == null || json == null) return;
      if (json['draft'] == true || json['prerelease'] == true) return;
      final r = AppRelease.fromJson(json);
      if (isNewer(r.version, current)) available.value = r;
    } catch (_) {
      // Offline or rate-limited: try again next start.
    }
  }

  static Future<String?> _installed() => _channel.invokeMethod<String>('appVersion');

  static Future<Map<String, dynamic>?> _fetch() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.getUrl(Uri.parse(_api));
      req.headers
        ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json')
        ..set(HttpHeaders.userAgentHeader, 'DSnes');
      final res = await req.close().timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final body = await res.transform(utf8.decoder).join();
      return jsonDecode(body) as Map<String, dynamic>;
    } finally {
      client.close();
    }
  }

  /// "v0.2.0" / "0.2.0+4" -> "0.2.0".
  static String clean(String v) =>
      v.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+').first.split('-').first;

  /// Whether [latest] is a higher x.y.z than [current].
  static bool isNewer(String latest, String current) {
    List<int> parts(String v) =>
        [for (final p in clean(v).split('.')) int.tryParse(p) ?? 0];
    final a = parts(latest), b = parts(current);
    if (clean(latest).isEmpty) return false;
    for (var i = 0; i < 3; i++) {
      final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
      if (x != y) return x > y;
    }
    return false;
  }
}
