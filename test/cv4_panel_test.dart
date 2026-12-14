import 'package:dsnes/profiles/castlevania4/cv4_panel.dart';
import 'package:flutter_test/flutter_test.dart';

/// Super Castlevania IV values as the game's HUD shows them, measured on an
/// AYN Thor (see assets/profiles/castlevania4.json).
void main() {
  test('score: BCD tens, nine digits', () {
    expect(cv4Score(51234), '000512340');
    expect(cv4Score(0), '000000000');
    expect(cv4Score(null), '?');
  });

  test('lives: one less than RAM', () {
    expect(cv4Lives(5), '4');
    expect(cv4Lives(11), '10');
    expect(cv4Lives(0), '0');
  });

  test('sub-weapon, shot and whip values', () {
    expect([for (var v = 0; v <= 5; v++) cv4SubweaponName(v)],
        ['—', 'Dagger', 'Axe', 'Holy Water', 'Cross', 'Stopwatch']);
    expect(cv4SubweaponName(6), '?');
    expect([cv4ShotLabel(0), cv4ShotLabel(1), cv4ShotLabel(2)], [null, 'II', 'III']);
    expect([cv4WhipName(0), cv4WhipName(1), cv4WhipName(2)],
        ['Leather', 'Chain', 'Morning Star']);
  });
}
