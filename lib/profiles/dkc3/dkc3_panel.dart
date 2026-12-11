import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../common/dkc_icons.dart';
import '../common/dkc_progress.dart';
import '../common/dkc_widgets.dart';
import '../game_profile.dart';
import 'dkc3_levels.dart';

/// Bottom-screen panel for Donkey Kong Country 3.
///
/// In a level: KONG letters, DK Coin, bonus rooms (each one gives a Bonus
/// Coin) and whether it is cleared. On the map: progress of every world.
/// The bottom page shows the box art while no save is loaded.
class Dkc3Panel extends StatelessWidget {
  const Dkc3Panel({super.key, required this.profile, required this.values});

  final GameProfile profile;
  final Map<String, int?> values;

  /// Code bank of the level main loop (USA v1.0, see assets/profiles/dkc3.json).
  static const _levelBank = 0xB3;

  @override
  Widget build(BuildContext context) {
    bool? flag(int id, int mask) {
      final v = values['level_flags.$id'];
      return v == null ? null : v & mask != 0;
    }

    final worlds = [
      for (final w in dkc3Worlds)
        DkcWorldInfo(w.name, [
          for (final l in w.levels)
            DkcLevelInfo(
              name: l.name,
              cleared: flag(l.id, 0x02),
              hasDkCoin: l.hasDkCoin,
              dkCoin: flag(l.id, 0x20),
              bonus: [for (var i = 0; i < l.bonusCount; i++) flag(l.id, dkc3BonusMasks[i])],
            ),
        ]),
    ];
    (int, int)? current;
    final id = values['parent_level'];
    for (var wi = 0; wi < dkc3Worlds.length && current == null; wi++) {
      final li = dkc3Worlds[wi].levels.indexWhere((l) => l.id == id);
      if (li >= 0) current = (wi, li);
    }
    return DkcProgressPanel(
      worlds: worlds,
      current: current,
      onMap: values['game_mode_bank'] != _levelBank,
      kong: KongLetters(bits: values['kong_letters']),
      bonusIcon: const DkcCoinIcon(DkcCoin.bonus),
      totals: [
        DkcTotal('Bear Coins', values['bear_coins'], const DkcCoinIcon(DkcCoin.bear)),
        DkcTotal('Bonus Coins', values['bonus_coins'], const DkcCoinIcon(DkcCoin.bonus)),
        DkcTotal('DK Coins', values['dk_coins'], const DkcCoinIcon(DkcCoin.dk)),
        DkcTotal('Banana Birds', values['banana_birds'], const Icon(Icons.flutter_dash, color: Color(0xFFF5C02E))),
        DkcTotal('lives'.tr, values['lives'], const DkcBalloonIcon()),
      ],
    );
  }
}
