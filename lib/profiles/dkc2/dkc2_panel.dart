import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../common/dkc_widgets.dart';
import '../game_profile.dart';

/// Bottom-screen panel for Donkey Kong Country 2.
///
/// Game terms (KONG, DK Coin, Kremkoins) stay as in the original; every other
/// visible string goes through translations.
class Dkc2Panel extends StatelessWidget {
  const Dkc2Panel({super.key, required this.profile, required this.values});

  final GameProfile profile;
  final Map<String, int?> values;

  @override
  Widget build(BuildContext context) {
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
                    'n': dkcNum(values['bonus_done']),
                    'total': dkcNum(values['bonus_total']),
                  }),
                  icon: Icons.casino,
                  lit: values['bonus_done'] != null &&
                      values['bonus_done'] == values['bonus_total'],
                ),
              ),
              Expanded(
                child: DkcStat(
                  label: 'Kremkoins',
                  value: dkcNum(values['kremkoins']),
                  icon: Icons.toll,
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
