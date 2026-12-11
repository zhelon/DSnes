import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

import 'cover_matcher.dart';
import 'game_entry.dart';
import 'library_bridge.dart';

/// Box art for the library grid.
///
/// Order: image next to the ROM ("Game.png") → disk cache → libretro
/// thumbnails by exact name → libretro thumbnails by the closest title
/// (index of the repo, cached 7 days). Misses are remembered for 7 days too.
class CoverService extends GetxService {
  CoverService({this.bridge = const LibraryBridge()});

  final LibraryBridge bridge;
  final _memory = <String, Uint8List?>{};
  final _inFlight = <String, Future<Uint8List?>>{};
  Future<List<String>?>? _index;
  Directory? _dir;
  int _active = 0;
  final _waiting = <Completer<void>>[];

  static const _maxParallel = 4;
  static const _ttl = Duration(days: 7);
  static const _userAgent = 'DSnes (open-source SNES companion app)';

  Future<Uint8List?> cover(GameEntry g, {required bool download}) {
    final key = '${g.uri}|$download';
    if (_memory.containsKey(key)) return Future.value(_memory[key]);
    return _inFlight[key] ??= _load(g, download).then((v) {
      _memory[key] = v;
      _inFlight.remove(key);
      return v;
    });
  }

  /// Cached box art for a game [title] (ROM name without extension), as
  /// the library stored it. For the bottom engine, which has no library: it
  /// matches the running game by the name the emulator reports.
  static Future<Uint8List?> cachedFor(String title) async {
    try {
      final dir = '${(await getApplicationCacheDirectory()).path}/covers';
      final f = File('$dir/${_fnv(title)}.png');
      return await f.exists() ? await f.readAsBytes() : null;
    } catch (_) {
      return null;
    }
  }

  Future<Uint8List?> _load(GameEntry g, bool download) async {
    final dir = await _cacheDir();
    final base = '${dir.path}/${_fnv(g.title)}';
    final hit = File('$base.png');
    if (g.localCoverUri != null) {
      try {
        final b = await bridge.readBytes(g.localCoverUri!);
        if (b != null && b.isNotEmpty) {
          // Also cached, so the bottom screen finds it by title.
          await hit.writeAsBytes(b, flush: true);
          return b;
        }
      } catch (_) {}
    }
    if (await hit.exists()) return hit.readAsBytes();
    if (!download) return null;
    final miss = File('$base.none');
    if (await miss.exists() &&
        DateTime.now().difference(await miss.lastModified()) < _ttl) {
      return null;
    }

    Uint8List? bytes;
    for (final name in g.names) {
      bytes = await _fetchFirst(CoverMatcher.urlsFor(name));
      if (bytes != null) break;
    }
    if (bytes == null) {
      final index = await (_index ??= _loadIndex());
      if (index != null) {
        for (final name in g.names) {
          final match = CoverMatcher.bestMatch(name, index);
          if (match != null) {
            bytes = await _fetchFirst(CoverMatcher.urlsFor(match));
            if (bytes != null) break;
          }
        }
      }
    }
    if (bytes != null) {
      await hit.writeAsBytes(bytes, flush: true);
    } else {
      await miss.writeAsString('');
    }
    return bytes;
  }

  Future<Uint8List?> _fetchFirst(List<Uri> urls) async {
    for (final u in urls) {
      final b = await _get(u, image: true);
      if (b != null) return b;
    }
    return null;
  }

  /// GET with a small concurrency limit; null on any failure.
  Future<Uint8List?> _get(Uri url, {bool image = false}) async {
    if (_active >= _maxParallel) {
      final c = Completer<void>();
      _waiting.add(c);
      await c.future;
    }
    _active++;
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 8)
      ..userAgent = _userAgent;
    try {
      final req = await client.getUrl(url);
      final res = await req.close().timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) {
        await res.drain<void>();
        return null;
      }
      if (image && !(res.headers.contentType?.primaryType == 'image')) {
        await res.drain<void>();
        return null;
      }
      final builder = BytesBuilder(copy: false);
      await for (final chunk in res) {
        builder.add(chunk);
      }
      return builder.takeBytes();
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
      _active--;
      if (_waiting.isNotEmpty) _waiting.removeAt(0).complete();
    }
  }

  /// Names of every box art in the repo (without ".png"), cached on disk.
  Future<List<String>?> _loadIndex() async {
    final file = File('${(await _cacheDir()).path}/index.txt');
    if (await file.exists() &&
        DateTime.now().difference(await file.lastModified()) < _ttl) {
      return (await file.readAsString()).split('\n').where((l) => l.isNotEmpty).toList();
    }
    final body = await _get(Uri.https(
        'api.github.com', '/repos/${CoverMatcher.repo}/git/trees/master', {'recursive': '1'}));
    if (body == null) return null;
    try {
      final tree = (jsonDecode(utf8.decode(body)) as Map)['tree'] as List;
      final names = <String>[];
      for (final e in tree) {
        final p = (e as Map)['path'] as String;
        if (p.startsWith('Named_Boxarts/') && p.endsWith('.png')) {
          names.add(p.substring('Named_Boxarts/'.length, p.length - 4));
        }
      }
      await file.writeAsString(names.join('\n'));
      return names;
    } catch (_) {
      return null;
    }
  }

  Future<Directory> _cacheDir() async {
    if (_dir != null) return _dir!;
    final d = Directory('${(await getApplicationCacheDirectory()).path}/covers');
    await d.create(recursive: true);
    return _dir = d;
  }

  /// Forgets misses so a new scan retries downloads.
  Future<void> clearMisses() async {
    _memory.removeWhere((_, v) => v == null);
    final d = await _cacheDir();
    await for (final f in d.list()) {
      if (f.path.endsWith('.none')) await f.delete();
    }
  }

  /// Stable FNV-1a hash for cache file names.
  static String _fnv(String s) {
    var h = 0x811c9dc5;
    for (final b in utf8.encode(s.toLowerCase())) {
      h ^= b;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return h.toRadixString(16).padLeft(8, '0');
  }
}
