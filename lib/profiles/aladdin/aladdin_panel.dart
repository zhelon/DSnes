import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../bottom/tile_icon_controller.dart';
import '../common/crop_toggle.dart';
import '../common/dkc_widgets.dart' show PendingAddressesNote;
import '../game_profile.dart';

/// Bottom-screen panel for Aladdin: the game's HUD moved below (lives,
/// hearts, apples and gems) plus the level, read from RAM.
///
/// With the in-app emulator the icons and digits are the game's own HUD
/// tiles, read from its video RAM while a level is played (see `tiles` in
/// assets/profiles/aladdin.json); nothing from the game is stored. With
/// RetroArch (no video RAM) DSnes draws its own icons and text.
class AladdinPanel extends StatelessWidget {
  const AladdinPanel({super.key, required this.profile, required this.values});

  final GameProfile profile;
  final Map<String, int?> values;

  static const healthColor = Color(0xFFE8384F);
  static const appleColor = Color(0xFFE23B3B);
  static const gemColor = Color(0xFFF0A030);
  static const sand = Color(0xFFF6D68A);

  /// Agrabah at dusk, behind the HUD.
  static const _sky = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF1B1240), Color(0xFF4A1E5E), Color(0xFF9A3B4A), Color(0xFFD9813F)],
    stops: [0, 0.45, 0.8, 1],
  );

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final label = t.labelLarge?.copyWith(
      color: sand,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.2,
    );
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: _sky),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Lives: Aladdin's HUD figure and the count the HUD shows.
                _GameIcon(
                  id: 'aladdin',
                  scale: 3,
                  fallback: const Icon(Icons.person_rounded, color: sand, size: 64),
                ),
                const SizedBox(width: 8),
                Text('×', style: t.headlineSmall?.copyWith(color: sand)),
                const SizedBox(width: 6),
                _GameNumber(aladdinLives(values['lives']), scale: 3),
                const Spacer(),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('aladdin_level'.tr.toUpperCase(), style: label),
                  const SizedBox(height: 4),
                  _GameNumber(aladdinLevel(values['chapter']), scale: 3),
                ]),
              ],
            ),
            const SizedBox(height: 12),
            _Hearts(current: values['hp'], max: values['hp_max']),
            const SizedBox(height: 14),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _Counter(
                      icon: 'apple',
                      fallback: const Icon(Icons.apple, color: appleColor, size: 48),
                      value: _n(values['apples']),
                      label: 'aladdin_apples'.tr,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Counter(
                      icon: 'gem',
                      fallback: const Icon(Icons.diamond_rounded, color: gemColor, size: 48),
                      value: _n(values['gems']),
                      label: 'aladdin_gems'.tr,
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

/// One of the game's HUD tiles ([id] in the profile's `tiles`), drawn
/// pixel-sharp at [scale] logical pixels per SNES pixel, or [fallback]
/// before the game has loaded it or with RetroArch.
class _GameIcon extends StatelessWidget {
  const _GameIcon({required this.id, required this.scale, required this.fallback});
  final String id;
  final double scale;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<TileIconController>()) return fallback;
    final icons = Get.find<TileIconController>();
    return Obx(() {
      final img = icons.image(id);
      if (img == null) return fallback;
      return RawImage(
        image: img,
        width: img.width * scale,
        height: img.height * scale,
        fit: BoxFit.fill,
        filterQuality: FilterQuality.none,
      );
    });
  }
}

/// [text] in the game's HUD digits (`digit_0` … `digit_9`), or in DSnes'
/// font when a digit is missing (RetroArch, or not loaded yet).
class _GameNumber extends StatelessWidget {
  const _GameNumber(this.text, {required this.scale});
  final String text;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.displaySmall?.copyWith(
          color: AladdinPanel.sand,
          fontWeight: FontWeight.w800,
          fontFeatures: _tabular,
        );
    final fallback = Text(text, style: style);
    if (!Get.isRegistered<TileIconController>() || !RegExp(r'^\d+$').hasMatch(text)) {
      return fallback;
    }
    final icons = Get.find<TileIconController>();
    return Obx(() {
      final digits = [for (final c in text.split('')) icons.image('digit_$c')];
      if (digits.contains(null)) return fallback;
      return Row(mainAxisSize: MainAxisSize.min, children: [
        for (final img in digits)
          RawImage(
            image: img,
            width: img!.width * scale,
            height: img.height * scale,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.none,
          ),
      ]);
    });
  }
}

/// One heart per point of maximum health, filled up to the current health:
/// the HUD's full and empty heart tiles, or DSnes' hearts.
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
    return Wrap(spacing: 6, runSpacing: 6, children: [
      for (var i = 0; i < m; i++)
        i < c
            ? const _GameIcon(
                id: 'heart',
                scale: 4,
                fallback: Icon(Icons.favorite_rounded, color: AladdinPanel.healthColor, size: 40),
              )
            : const _GameIcon(
                id: 'heart_empty',
                scale: 4,
                fallback: Icon(Icons.favorite_border_rounded, color: Color(0xFF7A3040), size: 40),
              ),
    ]);
  }
}

/// A HUD item (apples, gems): its icon, the count and a label.
class _Counter extends StatelessWidget {
  const _Counter({
    required this.icon,
    required this.fallback,
    required this.value,
    required this.label,
  });
  final String icon;
  final Widget fallback;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0x66120A26),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AladdinPanel.sand.withValues(alpha: 0.45), width: 1.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _GameIcon(id: icon, scale: 4, fallback: fallback),
            const SizedBox(width: 12),
            _GameNumber(value, scale: 3),
          ]),
          const SizedBox(height: 8),
          Text(
            label.toUpperCase(),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.labelLarge?.copyWith(
              color: AladdinPanel.sand,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
