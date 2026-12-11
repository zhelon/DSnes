import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../common/dkc_widgets.dart';
import '../game_profile.dart';

/// Bottom-screen panel for Donkey Kong Country (the first one).
///
/// KONG letters, animal tokens and bonus rooms. DKC1 has no DK Coin, so there
/// is none here. Game terms (KONG, animal names) stay as in the original.
class Dkc1Panel extends StatelessWidget {
  const Dkc1Panel({super.key, required this.profile, required this.values});

  final GameProfile profile;
  final Map<String, int?> values;

  /// (watch id, animal name as in the game, icon).
  static const _tokens = [
    ('token_rambi', 'Rambi', Icons.pets),
    ('token_expresso', 'Expresso', Icons.flutter_dash),
    ('token_winky', 'Winky', Icons.cruelty_free),
    ('token_enguarde', 'Enguarde', Icons.set_meal),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
          Text('animal_tokens'.tr, style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final (id, name, icon) in _tokens)
                Expanded(
                  child: DkcStat(
                    label: name,
                    value: dkcNum(values[id]),
                    icon: icon,
                    lit: (values[id] ?? 0) > 0,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: DkcStat(
                  label: 'bonus_rooms'.tr,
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
}
