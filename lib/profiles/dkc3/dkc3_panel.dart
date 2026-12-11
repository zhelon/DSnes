import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../common/dkc_widgets.dart';
import '../game_profile.dart';

/// Bottom-screen panel for Donkey Kong Country 3.
///
/// Game terms (KONG, DK Coin, Bonus Coins, Bear Coins) stay as in the
/// original; every other visible string goes through translations.
class Dkc3Panel extends StatelessWidget {
  const Dkc3Panel({super.key, required this.profile, required this.values});

  final GameProfile profile;
  final Map<String, int?> values;

  @override
  Widget build(BuildContext context) {
    final bonusDone = values['bonus_done'];
    final bonusTotal = values['bonus_total'];
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DkcHeader(title: profile.title, level: values['level_id']),
          const SizedBox(height: 24),
          KongLetters(bits: values['kong_letters']),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: DkcStat(
                  label: 'DK Coin',
                  value: _yesNo(values['dk_coin']),
                  icon: Icons.monetization_on,
                  lit: values['dk_coin'] == 1,
                ),
              ),
              Expanded(
                child: DkcStat(
                  label: 'bonus'.tr,
                  value: 'count_of'.trParams({
                    'n': dkcNum(bonusDone),
                    'total': dkcNum(bonusTotal),
                  }),
                  icon: Icons.casino,
                  lit: bonusDone != null && bonusDone == bonusTotal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: DkcStat(
                  label: 'Bonus Coins',
                  value: dkcNum(values['bonus_coins']),
                  icon: Icons.toll,
                  lit: false,
                ),
              ),
              Expanded(
                child: DkcStat(
                  label: 'Bear Coins',
                  value: dkcNum(values['bear_coins']),
                  icon: Icons.savings,
                  lit: false,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          LevelProgress(
            x: values['player_x'],
            width: values['level_width'],
            checkpoint: values['checkpoint'] == 1,
          ),
          const Spacer(),
          PendingAddressesNote(profile: profile),
        ],
      ),
    );
  }

  static String _yesNo(int? v) => v == null ? '?' : (v == 1 ? 'yes'.tr : 'no'.tr);
}
