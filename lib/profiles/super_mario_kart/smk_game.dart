/// Super Mario Kart values decoded from RAM (see
/// assets/profiles/super_mario_kart.json). Pure logic, no widgets.
library;

/// Characters by their id at racer +12h (BooView), with a colour of our own.
class SmkCharacter {
  const SmkCharacter(this.name, this.color);

  /// In-game name, not translated.
  final String name;
  final int color;
}

const smkCharacters = <int, SmkCharacter>{
  0: SmkCharacter('Mario', 0xFFE53935),
  2: SmkCharacter('Luigi', 0xFF2E9E44),
  4: SmkCharacter('Bowser', 0xFFFB8C00),
  6: SmkCharacter('Peach', 0xFFF06292),
  8: SmkCharacter('DK Jr.', 0xFF8D6E63),
  10: SmkCharacter('Koopa Troopa', 0xFFFDD835),
  12: SmkCharacter('Toad', 0xFF42A5F5),
  14: SmkCharacter('Yoshi', 0xFF9CCC65),
};

/// Item names at $0D70 (Data Crystal), as in the game.
const smkItems = <int, String>{
  0: 'Mushroom',
  1: 'Feather',
  2: 'Star',
  3: 'Banana',
  4: 'Green Shell',
  5: 'Red Shell',
  7: 'Coin',
  8: 'Lightning',
};

/// The course is 1024 x 1024 pixels.
const smkCourseSize = 1024;

/// Laps in a race.
const smkLaps = 5;

class SmkRacer {
  const SmkRacer({
    required this.index,
    required this.character,
    required this.x,
    required this.y,
    required this.rank,
    required this.lapRaw,
  });

  /// 0 = player 1.
  final int index;
  final SmkCharacter? character;
  final int? x;
  final int? y;

  /// 1..8, or null.
  final int? rank;

  /// $10C1: 127 before lap 1, 128 lap 1 ... 132 lap 5, 133 finished.
  final int? lapRaw;

  bool get finished => lapRaw != null && lapRaw! >= 133;

  /// 1..5 while racing.
  int? get lap => lapRaw == null ? null : (lapRaw! - 127).clamp(1, smkLaps);

  bool get hasPosition => x != null && y != null;
}

enum SmkItemState { none, roulette, holding }

class SmkState {
  SmkState(this.v);

  final Map<String, int?> v;

  /// 0 Grand Prix, 2 Match Race, 4 Time Trial, 6 Battle.
  int? get gameType => v['game_type'];

  bool get grandPrix => gameType == null || gameType == 0;

  /// Grand Prix races all 8 karts; the other modes use racers 0 and 1.
  int get racerCount => grandPrix ? 8 : 2;

  List<SmkRacer> get racers => [
    for (var i = 0; i < racerCount; i++)
      SmkRacer(
        index: i,
        character: smkCharacters[v['racer_char.$i']],
        x: v['racer_x.$i'],
        y: v['racer_y.$i'],
        rank: v['racer_rank.$i'] == null ? null : v['racer_rank.$i']! ~/ 2 + 1,
        lapRaw: v['racer_lap.$i'],
      ),
  ];

  SmkRacer get player => racers.first;

  /// Racers by position, unknown ranks last.
  List<SmkRacer> get standings => racers.toList()..sort((a, b) => (a.rank ?? 99).compareTo(b.rank ?? 99));

  int? get coins => v['coins'];

  SmkItemState? get itemState => switch (v['item_state']) {
    null => null,
    160 => SmkItemState.roulette,
    192 => SmkItemState.holding,
    _ => SmkItemState.none,
  };

  /// Name of the item held, or null.
  String? get item => itemState == SmkItemState.holding ? smkItems[v['item']] : null;

  /// Race time as the game shows it: 1'23"45.
  String? get time {
    final m = v['time_min'], s = v['time_sec'], cs = v['time_cs'];
    if (m == null || s == null || cs == null) return null;
    String two(int x) => x.toString().padLeft(2, '0');
    return "$m'${two(s)}\"${two(cs)}";
  }

  /// Checkpoint targets of the course, in order: the line the course follows.
  /// Empty while unknown.
  List<(int, int)> get courseLine {
    final n = v['checkpoints'];
    if (n == null || n < 2 || n > 64) return const [];
    final out = <(int, int)>[];
    for (var i = 0; i < n; i++) {
      final x = v['cp_x.$i'], y = v['cp_y.$i'];
      if (x == null || y == null) return const [];
      out.add((x & 0x3FF, y & 0x3FF));
    }
    return out.every((p) => p.$1 == 0 && p.$2 == 0) ? const [] : out;
  }
}

/// Road the racers have driven on this course, on a grid of 16-pixel cells
/// (64 x 64): it draws the course shape as the race goes, without any game
/// graphics. Cleared when the course changes.
class SmkTrail {
  static const cell = 16;
  static const cells = smkCourseSize ~/ cell;

  int? _course;
  final visited = <int>{};

  void update(SmkState s) {
    final course = s.v['course'];
    if (course != _course) {
      _course = course;
      visited.clear();
    }
    for (final r in s.racers) {
      if (!r.hasPosition) continue;
      visited.add((r.y! ~/ cell) * cells + r.x! ~/ cell);
    }
  }
}
