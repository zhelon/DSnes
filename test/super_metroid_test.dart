import 'package:dsnes/profiles/super_metroid/sm_game.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('unknown values stay unknown', () {
    final s = SmState(const {});
    expect(s.area, isNull);
    expect(s.itemCount, isNull);
    expect(s.has(smItems.first), isNull);
    expect(s.defeated(smBosses.first), isNull);
  });

  test('new game: 0%, no tanks', () {
    final s = SmState(const {
      'area': 0, 'energy': 99, 'energy_max': 99, 'reserve_max': 0,
      'missiles_max': 0, 'supers_max': 0, 'power_bombs_max': 0,
      'items_collected': 0, 'beams_collected': 0,
    });
    expect(s.area, 'Crateria');
    expect(s.tanks, 0);
    expect(s.energyDigits, 99);
    expect(s.itemCount, 0);
  });

  test('everything collected is 100%', () {
    final items = smItems.fold<int>(0, (a, i) => a | i.bit);
    final beams = smBeams.fold<int>(0, (a, i) => a | i.bit);
    final s = SmState({
      'energy_max': 1499, 'reserve_max': 400, 'missiles_max': 230,
      'supers_max': 50, 'power_bombs_max': 50,
      'items_collected': items, 'beams_collected': beams,
    });
    expect(s.tanks, 14);
    expect(s.itemCount, 100);
  });

  test('energy tanks, items, bosses and time', () {
    final s = SmState(const {
      'energy': 250, 'energy_max': 299,
      'items_collected': 0x1004, 'items_equipped': 0x0004, // morph + bombs, bombs off
      'boss_bits.1': 0x1, 'boss_bits.2': 0x2, // Kraid, Crocomire
      'time_hours': 1, 'time_min': 5, 'time_sec': 9,
    });
    expect(s.tanks, 2);
    expect(s.fullTanks, 2);
    expect(s.energyDigits, 50);
    final morph = smItems.firstWhere((i) => i.name == 'Morph Ball');
    final bombs = smItems.firstWhere((i) => i.name == 'Bombs');
    expect(s.has(morph), isTrue);
    expect(s.has(bombs), isTrue);
    expect(s.has(bombs, equipped: true), isFalse);
    expect(s.defeated(smBosses.firstWhere((b) => b.name == 'Kraid')), isTrue);
    expect(s.defeated(smBosses.firstWhere((b) => b.name == 'Ridley')), isFalse);
    expect(s.defeated(smBosses.firstWhere((b) => b.name == 'Crocomire')), isTrue);
    expect(s.time, '1:05:09');
  });

  test('explored map layout: pages, padding row, MSB first', () {
    final m = SmMap(const {
      'map_explored.4': 0x80, // (0, 0)
      'map_explored.9': 0x01, // (15, 1): row 2, byte 1, bit 0
      'map_explored.132': 0x40, // (33, 0): right page
      'room_x': 3, 'room_y': 2, 'samus_x': 0x180, 'samus_y': 0x40,
    });
    expect(m.explored(0, 0), isTrue);
    expect(m.explored(1, 0), isFalse);
    expect(m.explored(0, 5), isNull);
    expect(m.explored(15, 1), isTrue);
    expect(m.explored(33, 0), isTrue);
    expect(m.explored(32, 0), isFalse);
    expect(m.samus, (4, 2));
  });
}
