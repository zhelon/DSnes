import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../common/dkc_icons.dart';
import '../common/dkc_progress.dart';
import '../common/dkc_widgets.dart';
import '../game_profile.dart';
import 'dkc2_levels.dart';

/// Bottom-screen panel for Donkey Kong Country 2.
///
/// In a level: that level's progress (KONG letters now, DK Coin, bonus rooms,
/// cleared). On the map: progress of every world, the current one opened.
/// The bottom page shows the box art instead while no save is loaded.
class Dkc2Panel extends StatelessWidget {
  const Dkc2Panel({super.key, required this.profile, required this.values});

  final GameProfile profile;
  final Map<String, int?> values;

  /// NMI handlers of the map and of map transitions (US v1.1, see
  /// assets/profiles/dkc2.json).
  static const _mapNmi = {0x8CE9, 0x8CF1};

  @override
  Widget build(BuildContext context) {
    final worlds = [
      for (final w in dkc2Worlds)
        DkcWorldInfo(w.name, [
          for (final l in w.levels)
            () {
              final p = Dkc2LevelProgress(l, values);
              return DkcLevelInfo(
                name: l.name,
                cleared: p.cleared,
                hasDkCoin: l.hasDkCoin,
                dkCoin: p.dkCoin,
                bonus: p.bonus,
              );
            }(),
        ]),
    ];
    (int, int)? current;
    final id = values['level_id'];
    for (var wi = 0; wi < dkc2Worlds.length && current == null; wi++) {
      final li = dkc2Worlds[wi].levels.indexWhere((l) => l.id == id);
      if (li >= 0) current = (wi, li);
    }
    return DkcProgressPanel(
      worlds: worlds,
      current: current,
      onMap: values['nmi_pointer'] == null || _mapNmi.contains(values['nmi_pointer']),
      kong: KongLetters(bits: values['kong_letters']),
      totals: [
        DkcTotal('Kremkoins', values['kremkoins'], const DkcCoinIcon(DkcCoin.kremkoin)),
        DkcTotal('DK Coins', values['dk_coins'], const DkcCoinIcon(DkcCoin.dk)),
        DkcTotal('Banana Coins', values['banana_coins'], const DkcCoinIcon(DkcCoin.banana)),
        DkcTotal('lives'.tr, values['lives'], const DkcBalloonIcon()),
      ],
    );
  }
}
