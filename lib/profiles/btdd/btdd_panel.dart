import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../ui/app_theme.dart';
import '../common/crop_toggle.dart';
import '../common/dkc_widgets.dart' show PendingAddressesNote;
import '../game_profile.dart';

/// Bottom-screen panel for Battletoads & Double Dragon: level, continues and,
/// for each player, the fighter, lives, health and score, plus the boss's
/// health, read from RAM.
class BtddPanel extends StatelessWidget {
  const BtddPanel({super.key, required this.profile, required this.values});

  final GameProfile profile;
  final Map<String, int?> values;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final twoPlayers = (values['game_mode'] ?? 0) != 0 && btddFighterName(values['p2_character']) != null;
    final boss = values['boss_health'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(
              child: _Cell(label: 'btdd_level'.tr, value: btddLevel(values['world'], values['level'])),
            ),
            Expanded(
              child: _Cell(
                label: 'btdd_continues'.tr,
                value: _n(values['continues']),
                align: CrossAxisAlignment.end,
              ),
            ),
          ]),
          const SizedBox(height: 16),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _PlayerCard(player: 1, values: values)),
                if (twoPlayers) ...[
                  const SizedBox(width: 12),
                  Expanded(child: _PlayerCard(player: 2, values: values)),
                ],
              ],
            ),
          ),
          if (boss != null && boss > 0 && boss < 0xFF) ...[
            const SizedBox(height: 14),
            Row(children: [
              SizedBox(
                width: 96,
                child: Text('btdd_boss'.tr,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              ),
              Expanded(child: _Meter(value: boss, max: btddBossMax, color: Snes.red)),
              SizedBox(
                width: 40,
                child: Text('$boss',
                    textAlign: TextAlign.end,
                    style: t.titleSmall?.copyWith(color: Snes.muted, fontFeatures: _tabular)),
              ),
            ]),
          ],
          const SizedBox(height: 10),
          const CropToggle(),
          PendingAddressesNote(profile: profile),
        ],
      ),
    );
  }
}

/// Fighters as the game names them ($000C / $000E); null for none (06h).
String? btddFighterName(int? v) => switch (v) {
      0 => 'Zitz',
      1 => 'Rash',
      2 => 'Pimple',
      3 => 'Billy',
      4 => 'Jimmy',
      _ => null,
    };

/// "World-level" from the two 0-based counters ($0032, $0034).
String btddLevel(int? world, int? level) =>
    world == null || level == null ? '?' : '${world + 1}-${level + 1}';

/// Score from its three BCD bytes: ($002E) ten thousands, ($002B) hundreds,
/// ($002A) units.
String btddScore(int? hi, int? mid, int? lo) =>
    hi == null || mid == null || lo == null ? '?' : '${hi * 10000 + mid * 100 + lo}'.padLeft(6, '0');

/// Full health when a life starts ($003A / $003C: 2Fh).
const btddHealthMax = 0x2F;

/// Boss health scale for the meter; until checked on a real game, the same as
/// a player's.
const btddBossMax = 0x2F;

String _n(int? v) => v == null ? '?' : '$v';

const _tabular = [ui.FontFeature.tabularFigures()];

class _Cell extends StatelessWidget {
  const _Cell({required this.label, required this.value, this.align = CrossAxisAlignment.start});
  final String label;
  final String value;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: align, children: [
      Text(label, style: t.labelMedium?.copyWith(color: Snes.muted)),
      Text(value, style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700, fontFeatures: _tabular)),
    ]);
  }
}

class _PlayerCard extends StatelessWidget {
  const _PlayerCard({required this.player, required this.values});
  final int player;
  final Map<String, int?> values;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = 'p$player';
    final health = values['${p}_health'];
    final alive = health != null && health != 0xFF;
    final color = player == 1 ? Snes.green : Snes.blue;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Snes.surface,
        borderRadius: BorderRadius.circular(Snes.radius),
        border: Border.all(color: Snes.edge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('btdd_player'.trParams({'n': '$player'}),
              style: t.labelMedium?.copyWith(color: Snes.muted)),
          Text(btddFighterName(values['${p}_character']) ?? '—',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 10),
          _Meter(value: alive ? health : 0, max: btddHealthMax, color: color),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _Cell(label: 'btdd_lives'.tr, value: _n(values['${p}_lives']))),
            Expanded(
              flex: 2,
              child: _Cell(
                label: 'btdd_score'.tr,
                value: btddScore(values['${p}_score_hi'], values['${p}_score_mid'], values['${p}_score_lo']),
                align: CrossAxisAlignment.end,
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

class _Meter extends StatelessWidget {
  const _Meter({required this.value, required this.max, required this.color});
  final int? value;
  final int max;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final f = value == null ? 0.0 : (value! / max).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: 18,
        decoration: BoxDecoration(color: Snes.surfaceHigh, border: Border.all(color: Snes.edge)),
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: f,
          child: Container(color: color),
        ),
      ),
    );
  }
}
