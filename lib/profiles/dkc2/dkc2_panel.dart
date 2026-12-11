import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../game_profile.dart';

/// Bottom-screen panel for Donkey Kong Country 2.
///
/// Game terms (KONG, DK Coin, Kremkoins) stay as in the original; every other
/// visible string goes through translations. Unknown values (address not
/// confirmed yet, or read failed) show as "?".
class Dkc2Panel extends StatelessWidget {
  const Dkc2Panel({super.key, required this.profile, required this.values});

  final GameProfile profile;
  final Map<String, int?> values;

  static const _gold = Color(0xFFFFC83D);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pending = profile.watches.where((w) => !w.isConfirmed).length;
    final level = values['level_id'];

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(profile.title,
              style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(
            level == null
                ? 'level_unknown'.tr
                : 'level_number'.trParams({'n': '$level'}),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          _KongLetters(bits: values['kong_letters']),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _Stat(
                  label: 'DK Coin',
                  value: _yesNo(values['dk_coin']),
                  icon: Icons.monetization_on,
                  lit: values['dk_coin'] == 1,
                ),
              ),
              Expanded(
                child: _Stat(
                  label: 'bonus'.tr,
                  value: 'count_of'.trParams({
                    'n': _num(values['bonus_done']),
                    'total': _num(values['bonus_total']),
                  }),
                  icon: Icons.casino,
                  lit: values['bonus_done'] != null &&
                      values['bonus_done'] == values['bonus_total'],
                ),
              ),
              Expanded(
                child: _Stat(
                  label: 'Kremkoins',
                  value: _num(values['kremkoins']),
                  icon: Icons.toll,
                  lit: false,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text('level_progress'.tr, style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          _Progress(
            x: values['player_x'],
            width: values['level_width'],
            checkpoint: values['checkpoint'] == 1,
          ),
          const Spacer(),
          if (pending > 0)
            Text(
              'addresses_pending'.trParams({
                'n': '$pending',
                'total': '${profile.watches.length}',
              }),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.outline),
            ),
        ],
      ),
    );
  }

  static String _num(int? v) => v == null ? '?' : '$v';
  static String _yesNo(int? v) => v == null ? '?' : (v == 1 ? 'yes'.tr : 'no'.tr);
}

class _KongLetters extends StatelessWidget {
  const _KongLetters({required this.bits});

  /// Bit 0 = K ... bit 3 = G (bit order still to confirm in RAM).
  final int? bits;

  @override
  Widget build(BuildContext context) {
    const letters = ['K', 'O', 'N', 'G'];
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < 4; i++)
          Container(
            width: 72,
            height: 72,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: bits != null && (bits! >> i) & 1 == 1
                  ? Dkc2Panel._gold
                  : Colors.white10,
            ),
            child: Text(
              bits == null ? '?' : letters[i],
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w900,
                color: bits != null && (bits! >> i) & 1 == 1
                    ? Colors.brown.shade900
                    : Colors.white38,
              ),
            ),
          ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    required this.icon,
    required this.lit,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool lit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Icon(icon, size: 40, color: lit ? Dkc2Panel._gold : Colors.white38),
        const SizedBox(height: 4),
        Text(value, style: theme.textTheme.headlineSmall),
        Text(label, style: theme.textTheme.labelMedium),
      ],
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.x, required this.width, required this.checkpoint});

  final int? x;
  final int? width;
  final bool checkpoint;

  @override
  Widget build(BuildContext context) {
    final known = x != null && width != null && width! > 0;
    final value = known ? (x! / width!).clamp(0.0, 1.0) : null;
    return Row(
      children: [
        Expanded(
          child: LinearProgressIndicator(
            value: value ?? 0,
            minHeight: 12,
            borderRadius: BorderRadius.circular(6),
            color: Dkc2Panel._gold,
          ),
        ),
        const SizedBox(width: 12),
        Icon(Icons.star,
            color: checkpoint ? Dkc2Panel._gold : Colors.white24, size: 28),
        const SizedBox(width: 8),
        Text(value == null ? '?' : '${(value * 100).round()}%'),
      ],
    );
  }
}
