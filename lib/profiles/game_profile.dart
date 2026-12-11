import 'dart:typed_data';

import '../core/memory/block_planner.dart';
import '../core/memory/memory_source.dart';

/// How a watched value is turned from raw bytes into an int.
enum Decoder {
  /// Unsigned byte.
  u8,

  /// Unsigned 16-bit little-endian (SNES native order).
  u16le,

  /// Unsigned 24-bit little-endian (long pointers).
  u24le,

  /// 0 or 1: any non-zero byte is 1.
  boolean,

  /// Packed BCD (0x42 -> 42), little-endian over [WatchedAddress.size] bytes.
  bcd,
}

/// One value a profile reads from RAM.
///
/// [address] is null while it has not been confirmed: the engine skips it and
/// the widget shows a placeholder. [source] records where an address comes
/// from (RetroAchievements code notes, Data Crystal, TCRF, own RAM search).
class WatchedAddress {
  const WatchedAddress({
    required this.id,
    required this.address,
    this.size = 1,
    this.decoder = Decoder.u8,
    this.mask,
    this.todo,
    this.source,
  });

  final String id;
  final int? address;
  final int size;
  final Decoder decoder;

  /// Optional bit mask applied after decoding.
  final int? mask;
  final String? todo;
  final String? source;

  bool get isConfirmed => address != null;

  int decode(Uint8List b) {
    var v = switch (decoder) {
      Decoder.u8 => b[0],
      Decoder.u16le => b[0] | (b[1] << 8),
      Decoder.u24le => b[0] | (b[1] << 8) | (b[2] << 16),
      Decoder.boolean => b.take(size).any((x) => x != 0) ? 1 : 0,
      Decoder.bcd => _bcd(b),
    };
    if (mask != null) v &= mask!;
    return v;
  }

  int _bcd(Uint8List b) {
    var v = 0;
    var mul = 1;
    for (var i = 0; i < size; i++) {
      v += ((b[i] & 0x0f) + ((b[i] >> 4) & 0x0f) * 10) * mul;
      mul *= 100;
    }
    return v;
  }

  factory WatchedAddress.fromJson(Map<String, dynamic> j) {
    final decoder = Decoder.values.firstWhere((d) => d.name == j['decoder'],
        orElse: () => Decoder.u8);
    final defaultSize = switch (decoder) {
      Decoder.u16le => 2,
      Decoder.u24le => 3,
      _ => 1,
    };
    return WatchedAddress(
      id: j['id'] as String,
      address: _parseInt(j['address']),
      size: (j['size'] as num?)?.toInt() ?? defaultSize,
      decoder: decoder,
      mask: _parseInt(j['mask']),
      todo: j['todo'] as String?,
      source: j['source'] as String?,
    );
  }
}

/// How a profile recognises its game from `GET_STATUS`.
///
/// crc32 is the strongest match but only RetroArch stable reports it (and it
/// changes with headered dumps); the file name is the fallback.
class ProfileDetection {
  const ProfileDetection({
    this.systems = const [],
    this.crc32 = const [],
    this.nameContains = const [],
    this.nameExcludes = const [],
  });

  final List<String> systems;
  final List<int> crc32;
  final List<String> nameContains;
  final List<String> nameExcludes;

  bool matches(CoreStatus s) {
    if (!s.hasContent) return false;
    if (systems.isNotEmpty && s.system != null && !systems.contains(s.system)) {
      return false;
    }
    if (s.crc32 != null && crc32.contains(s.crc32)) return true;
    final name = s.gameName?.toLowerCase();
    if (name == null) return false;
    if (nameExcludes.any((x) => name.contains(x.toLowerCase()))) return false;
    return nameContains.any((x) => name.contains(x.toLowerCase()));
  }

  factory ProfileDetection.fromJson(Map<String, dynamic> j) => ProfileDetection(
        systems: _strings(j['systems']),
        crc32: _strings(j['crc32'])
            .map((s) => int.tryParse(s, radix: 16))
            .whereType<int>()
            .toList(),
        nameContains: _strings(j['nameContains']),
        nameExcludes: _strings(j['nameExcludes']),
      );
}

/// Data half of a game profile (loaded from `assets/profiles/<id>.json`).
/// The widget half lives in `lib/profiles/<id>/` and is looked up by [id].
class GameProfile {
  const GameProfile({
    required this.id,
    required this.title,
    required this.detection,
    required this.watches,
  });

  final String id;

  /// Game title as in the original; not translated.
  final String title;
  final ProfileDetection detection;
  final List<WatchedAddress> watches;

  Iterable<WatchedAddress> get confirmed => watches.where((w) => w.isConfirmed);

  /// Reads planned for one poll: confirmed addresses merged into blocks.
  List<MemoryBlock> get blocks =>
      BlockPlanner.plan(confirmed.map((w) => (w.address!, w.size)));

  /// Slices the block reads into decoded values (null = unknown).
  Map<String, int?> decodeAll(Map<MemoryBlock, Uint8List?> reads) {
    final out = <String, int?>{for (final w in watches) w.id: null};
    for (final w in confirmed) {
      for (final entry in reads.entries) {
        final block = entry.key;
        final data = entry.value;
        if (data == null) continue;
        final off = w.address! - block.start;
        if (off < 0 || off + w.size > data.length) continue;
        out[w.id] = w.decode(Uint8List.sublistView(data, off, off + w.size));
        break;
      }
    }
    return out;
  }

  factory GameProfile.fromJson(Map<String, dynamic> j) => GameProfile(
        id: j['id'] as String,
        title: j['title'] as String,
        detection: ProfileDetection.fromJson(
            (j['detect'] as Map?)?.cast<String, dynamic>() ?? const {}),
        watches: ((j['watch'] as List?) ?? const [])
            .map((e) => WatchedAddress.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
      );
}

int? _parseInt(Object? v) {
  if (v == null) return null;
  if (v is num) return v.toInt();
  final s = v.toString().trim().replaceFirst(RegExp(r'^(0x|\$)'), '');
  if (s.isEmpty || s.toUpperCase() == 'TODO') return null;
  return int.tryParse(s, radix: 16);
}

List<String> _strings(Object? v) =>
    v is List ? v.map((e) => e.toString()).toList() : const [];
