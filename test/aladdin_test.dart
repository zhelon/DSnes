import 'package:dsnes/profiles/aladdin/aladdin_panel.dart';
import 'package:flutter_test/flutter_test.dart';

/// Values read on an AYN Thor (USA ROM): see assets/profiles/aladdin.json.
void main() {
  test('level: the chapter counter starts at 0', () {
    expect(aladdinLevel(0), '1');
    expect(aladdinLevel(2), '3');
    expect(aladdinLevel(null), '?');
  });

  test('lives: the HUD shows one less than the counter', () {
    expect(aladdinLives(3), '2');
    expect(aladdinLives(0), '0');
    expect(aladdinLives(null), '?');
  });
}
