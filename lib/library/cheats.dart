import 'dart:convert';

/// One cheat of a game: a name and one or more codes joined by "+".
class Cheat {
  const Cheat({required this.name, required this.code, this.enabled = false});

  final String name;

  /// Normalized by [CheatCode.normalize].
  final String code;
  final bool enabled;

  Cheat copyWith({String? name, String? code, bool? enabled}) => Cheat(
        name: name ?? this.name,
        code: code ?? this.code,
        enabled: enabled ?? this.enabled,
      );

  Map<String, dynamic> toJson() => {'name': name, 'code': code, 'enabled': enabled};

  static Cheat? fromJson(Object? j) {
    if (j is! Map) return null;
    final code = j['code'];
    if (code is! String || code.isEmpty) return null;
    final name = j['name'];
    return Cheat(
      name: name is String ? name : '',
      code: code,
      enabled: j['enabled'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Cheat && other.name == name && other.code == code && other.enabled == enabled;

  @override
  int get hashCode => Object.hash(name, code, enabled);
}

/// A game's cheat list as stored by `CheatStore.kt`.
class CheatList {
  static List<Cheat> decode(String? json) {
    if (json == null || json.isEmpty) return const [];
    try {
      final root = jsonDecode(json);
      final list = root is Map ? root['cheats'] : null;
      if (list is! List) return const [];
      return [for (final j in list) ?Cheat.fromJson(j)];
    } on FormatException {
      return const [];
    }
  }

  static String encode(List<Cheat> cheats) =>
      jsonEncode({'cheats': [for (final c in cheats) c.toJson()]});
}

/// SNES cheat codes as the built-in emulator (bsnes) reads them.
class CheatCode {
  static final _gameGenie = RegExp(r'^[0-9A-F]{4}-[0-9A-F]{4}$');
  static final _actionReplay = RegExp(r'^[0-9A-F]{8}$');
  static final _raw = RegExp(r'^([0-9A-F]{6})[=:]([0-9A-F]{2})$');
  static final _rawCompare = RegExp(r'^([0-9A-F]{6})=([0-9A-F]{2})\?([0-9A-F]{2})$');
  static final _separators = RegExp(r'[+\s,;]+');

  /// The code in upper case, several joined by "+", or null when a part is
  /// not a Game Genie (`DD62-3B1F`), Pro Action Replay (`7E0DBE05`) or
  /// address=value (`7E0DBE=05`, also `7E0DBE:05`, or with a compare value
  /// `7E0DBE=05?01`) code. Codes may be separated by "+", spaces, commas or
  /// new lines.
  static String? normalize(String input) {
    final parts = input.toUpperCase().split(_separators).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return null;
    final out = <String>[];
    for (final p in parts) {
      if (_gameGenie.hasMatch(p) || _actionReplay.hasMatch(p) || _rawCompare.hasMatch(p)) {
        out.add(p);
        continue;
      }
      final raw = _raw.firstMatch(p);
      if (raw == null) return null;
      out.add('${raw[1]}=${raw[2]}');
    }
    return out.join('+');
  }
}

/// Result of reading a RetroArch cheat file (.cht).
class ChtImport {
  const ChtImport(this.cheats, this.skipped);

  /// Cheats whose codes the emulator understands.
  final List<Cheat> cheats;

  /// Entries left out: codes of another kind (such as a RetroArch memory
  /// search entry) or not understood.
  final int skipped;
}

/// Reads a RetroArch .cht file: `cheatN_desc`, `cheatN_code` and
/// `cheatN_enable` lines, values optionally in quotes.
class ChtFile {
  static final _line = RegExp(r'^\s*cheat(\d+)_(desc|code|enable)\s*=\s*(.*?)\s*$');

  static ChtImport parse(String text) {
    final desc = <int, String>{};
    final code = <int, String>{};
    final enable = <int, bool>{};
    for (final line in const LineSplitter().convert(text)) {
      final m = _line.firstMatch(line);
      if (m == null) continue;
      final i = int.parse(m[1]!);
      var value = m[3]!;
      if (value.length >= 2 && value.startsWith('"') && value.endsWith('"')) {
        value = value.substring(1, value.length - 1);
      }
      switch (m[2]) {
        case 'desc':
          desc[i] = value.trim();
        case 'code':
          code[i] = value;
        case 'enable':
          enable[i] = value.toLowerCase() == 'true';
      }
    }
    final cheats = <Cheat>[];
    var skipped = 0;
    for (final i in (code.keys.toList()..sort())) {
      final normalized = CheatCode.normalize(code[i]!);
      if (normalized == null) {
        skipped++;
        continue;
      }
      cheats.add(Cheat(name: desc[i] ?? '', code: normalized, enabled: enable[i] ?? false));
    }
    return ChtImport(cheats, skipped);
  }
}
