import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../ui/app_theme.dart';
import '../common/crop_toggle.dart';
import '../common/dkc_widgets.dart' show PendingAddressesNote;
import '../game_profile.dart';

/// Bottom-screen panel for Aladdin: the game's HUD moved below (health,
/// lives, apples and gems) plus the level, read from RAM.
class AladdinPanel extends StatelessWidget {
  const AladdinPanel({super.key, required this.profile, required this.values});

  final GameProfile profile;
  final Map<String, int?> values;

  static const healthColor = Color(0xFFE04848);
  static const appleColor = Color(0xFFE86A40);
  static const gemColor = Color(0xFF48C8E8);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    // Outside a level (title, password, cutscenes) the counters mean
    // nothing yet. Unknown (address pending): show them.
    if (values['in_stage'] == 0) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'aladdin_waiting'.tr,
            textAlign: TextAlign.center,
            style: t.titleMedium?.copyWith(color: Snes.muted),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(
              child: _Cell(
                label: 'aladdin_level'.tr,
                value: aladdinLevel(values['chapter']),
              ),
            ),
            Expanded(
              child: _Cell(
                label: 'aladdin_lives'.tr,
                value: aladdinLives(values['lives']),
                align: CrossAxisAlignment.end,
              ),
            ),
          ]),
          const SizedBox(height: 16),
          Text('aladdin_health'.tr, style: t.labelMedium?.copyWith(color: Snes.muted)),
          const SizedBox(height: 6),
          _Hearts(current: values['hp'], max: values['hp_max']),
          const SizedBox(height: 18),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _Tile(
                    icon: Icons.circle,
                    iconColor: appleColor,
                    label: 'aladdin_apples'.tr,
                    value: _n(values['apples']),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Tile(
                    icon: Icons.diamond_rounded,
                    iconColor: gemColor,
                    label: 'aladdin_gems'.tr,
                    value: _n(values['gems']),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const CropToggle(),
          PendingAddressesNote(profile: profile),
        ],
      ),
    );
  }
}

/// The level number: the chapter counter ($035C) starts at 0.
String aladdinLevel(int? chapter) => chapter == null ? '?' : '${chapter + 1}';

/// The lives the HUD shows: one less than the counter ($0364).
String aladdinLives(int? lives) => lives == null ? '?' : '${lives > 0 ? lives - 1 : 0}';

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

/// One heart per point of maximum health, filled up to the current health.
class _Hearts extends StatelessWidget {
  const _Hearts({required this.current, required this.max});
  final int? current;
  final int? max;

  /// More than this would not fit; the game's maximum is lower.
  static const limit = 10;

  @override
  Widget build(BuildContext context) {
    final m = (max ?? 0).clamp(0, limit);
    if (m == 0) {
      return Text('?', style: Theme.of(context).textTheme.headlineSmall);
    }
    final c = (current ?? 0).clamp(0, m);
    return Row(children: [
      for (var i = 0; i < m; i++)
        Padding(
          padding: const EdgeInsets.only(right: 4),
          child: Icon(
            i < c ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            color: i < c ? AladdinPanel.healthColor : Snes.muted,
            size: 34,
          ),
        ),
    ]);
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: Snes.panel(color: Snes.surface),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: iconColor, size: 30),
          const SizedBox(height: 6),
          Text(value,
              textAlign: TextAlign.center,
              style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700, fontFeatures: _tabular)),
          const SizedBox(height: 4),
          Text(label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.labelMedium?.copyWith(color: Snes.muted)),
        ],
      ),
    );
  }
}
