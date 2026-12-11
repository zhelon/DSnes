import 'package:flutter/services.dart';

import 'game_entry.dart';

/// Folder chosen in the system picker.
class PickedFolder {
  const PickedFolder({required this.uri, this.path, this.label});
  final String uri;
  final String? path;
  final String? label;
}

class RetroArchInstall {
  const RetroArchInstall(this.package, this.label);
  final String package;
  final String label;
}

/// Dart side of `LibraryBridge.kt` (channel `com.sebappz.dsnes/library`).
class LibraryBridge {
  const LibraryBridge();

  static const _channel = MethodChannel('com.sebappz.dsnes/library');

  Future<PickedFolder?> pickFolder() async {
    final m = await _channel.invokeMapMethod<String, dynamic>('pickFolder');
    if (m == null) return null;
    return PickedFolder(
      uri: m['uri'] as String,
      path: m['path'] as String?,
      label: m['label'] as String?,
    );
  }

  Future<List<GameEntry>> scan(String treeUri) async {
    final list =
        await _channel.invokeListMethod<Map>('scanFolder', {'uri': treeUri}) ?? [];
    return list.map(GameEntry.fromMap).toList();
  }

  Future<Uint8List?> readBytes(String uri) =>
      _channel.invokeMethod<Uint8List>('readBytes', {'uri': uri});

  /// RetroAchievements MD5 of the ROM (inside the zip for .zip files).
  Future<String?> hashRom(GameEntry g) =>
      _channel.invokeMethod<String>('hashRom', {'uri': g.uri, 'zip': g.isZip});

  Future<List<RetroArchInstall>> retroArchPackages() async {
    try {
      final list = await _channel.invokeListMethod<Map>('retroArchPackages') ?? [];
      return list
          .map((m) => RetroArchInstall(m['package'] as String, m['label'] as String))
          .toList();
    } on MissingPluginException {
      return const [];
    }
  }

  /// Launches [path] in RetroArch. Returns null or an error code (a
  /// translation key).
  Future<String?> launch({
    required String path,
    required String package,
    required String core,
    String? corePath,
  }) =>
      _channel.invokeMethod<String>('launch', {
        'path': path,
        'package': package,
        'core': core,
        'corePath': corePath,
      });

  /// Plays [g] in the in-app emulator (bsnes, phase 5.0). [errorText] is
  /// shown natively if the core cannot load the ROM. Returns null or an error
  /// code (a translation key).
  /// With [showBottom], the emulator shows the bottom screen with [config]
  /// (`AppConfig.encode()`). [texts] are the translated strings of the pause
  /// menu (`emu_menu_*`, `emu_state_*`).
  Future<String?> playInternal(
    GameEntry g, {
    required String errorText,
    required bool showBottom,
    required String config,
    required Map<String, String> texts,
    bool showStats = false,
    Map<int, int> keys = const {},
  }) =>
      _channel.invokeMethod<String>('playInternal', {
        'uri': g.uri,
        'zip': g.isZip,
        'errorText': errorText,
        'showBottom': showBottom,
        'config': config,
        'texts': texts,
        'showStats': showStats,
        'keys': {for (final e in keys.entries) '${e.key}': e.value},
      });
}
