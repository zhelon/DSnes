import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../common/dkc_widgets.dart' show PendingAddressesNote;
import '../game_profile.dart';

/// Bottom-screen panel for Yoshi's Island, read from RAM. In a level: the
/// level's stars, red coins and flowers (what the pause screen lists), the
/// level score they add up to, and the lives and coins. On the world map:
/// the best score of each level of the world, as its SCORE screen shows.
class YiPanel extends StatelessWidget {
  const YiPanel({super.key, required this.profile, required this.values});

  final GameProfile profile;
  final Map<String, int?> values;

  static const ink = Color(0xFF3A2A1E);
  static const paper = Color(0xFFFFF6DC);
  static const starColor = Color(0xFFF2B705);
  static const redColor = Color(0xFFE0453A);
  static const flowerColor = Color(0xFF5DA9E9);
  static const green = Color(0xFF4CAF50);

  /// Crayon-paper backdrop, as the game's own look.
  static const _paperGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFF6DC), Color(0xFFF6E3B4)],
  );

  @override
  Widget build(BuildContext context) {
    final onMap = values['game_mode'] == yiModeMap;
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: _paperGradient),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: onMap ? _MapView(values: values) : _levelView()),
            PendingAddressesNote(profile: profile),
          ],
        ),
      ),
    );
  }

  Widget _levelView() {
    final stars = yiStars(values['stars']);
    final red = yiRedCoins(values['red_coins']);
    final flowers = yiFlowers(values['flowers']);
    final score = yiScore(stars, red, flowers);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TopRow(score: score, lives: values['lives'], coins: values['coins']),
        const SizedBox(height: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _Tally(
                  label: 'yi_stars'.tr,
                  icon: const Icon(Icons.star_rounded, color: starColor, size: 40),
                  value: stars,
                  max: yiMaxStars,
                  color: starColor,
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: _Tally(
                  label: 'yi_red_coins'.tr,
                  icon: const _CoinIcon(),
                  value: red,
                  max: yiMaxRedCoins,
                  color: redColor,
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: _Tally(
                  label: 'yi_flowers'.tr,
                  icon: CustomPaint(
                    size: const Size(40, 40),
                    painter: _FlowerPainter(lit: (flowers ?? 0) > 0),
                  ),
                  value: flowers,
                  max: yiMaxFlowers,
                  color: flowerColor,
                  segmented: true,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

/// `game_mode` ($0118) on the world map, with or without its SCORE screen.
const yiModeMap = 0x22;

/// Levels of a world with a measured score (1-1 to 1-8).
const yiWorldLevels = 8;

/// The castles and forts of world 1 (1-4 and 1-8).
const yiCastles = {3, 7};

const yiMaxStars = 30;
const yiMaxRedCoins = 20;
const yiMaxFlowers = 5;

/// Whole stars from the countdown in tenths ($03B6): 109 is 10, as the
/// pause screen shows it; never above the 30 the game counts.
int? yiStars(int? tenths) => tenths == null ? null : (tenths ~/ 10).clamp(0, yiMaxStars);

int? yiRedCoins(int? v) => v?.clamp(0, yiMaxRedCoins);

int? yiFlowers(int? v) => v?.clamp(0, yiMaxFlowers);

/// The level score of the pause screen: one point per star and per red coin,
/// ten per flower, out of 100.
int? yiScore(int? stars, int? red, int? flowers) {
  if (stars == null || red == null || flowers == null) return null;
  return stars + red + flowers * 10;
}

/// Best scores of the world's levels ($02B8, one byte each, 0 when not
/// cleared), null where unknown.
List<int?> yiLevelScores(Map<String, int?> values) => [
  for (var i = 0; i < yiWorldLevels; i++) values['level_scores.$i']?.clamp(0, 100),
];

/// The world's total of best scores, out of 100 per level; null if any is
/// unknown.
int? yiWorldTotal(List<int?> scores) => scores.contains(null) ? null : scores.fold<int>(0, (a, b) => a + b!);

/// Levels still short of 100 before the world's two "?" stages (Extra and
/// Bonus) open, as the game asks: 100 in all eight levels. Null if any score
/// is unknown.
int? yiLevelsToUnlock(List<int?> scores) => scores.contains(null) ? null : scores.where((s) => s != 100).length;

const _tabular = [ui.FontFeature.tabularFigures()];

TextStyle? _label(BuildContext context) => Theme.of(
  context,
).textTheme.labelLarge?.copyWith(color: YiPanel.ink, fontWeight: FontWeight.w800, letterSpacing: 1.1);

BoxDecoration _card(Color color) => BoxDecoration(
  color: Colors.white.withValues(alpha: 0.7),
  borderRadius: BorderRadius.circular(18),
  border: Border.all(color: color, width: 2.5),
);

/// The level score ring, then the lives and the coins.
class _TopRow extends StatelessWidget {
  const _TopRow({required this.score, required this.lives, required this.coins});
  final int? score;
  final int? lives;
  final int? coins;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final perfect = score == 100;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: _card(perfect ? YiPanel.green : YiPanel.ink.withValues(alpha: 0.5)),
      child: Row(
        children: [
          SizedBox(
            width: 76,
            height: 76,
            child: CustomPaint(
              painter: _RingPainter(fraction: (score ?? 0) / 100, color: perfect ? YiPanel.green : YiPanel.starColor),
              child: Center(
                child: Text(
                  score == null ? '?' : '$score',
                  style: t.headlineSmall?.copyWith(
                    color: YiPanel.ink,
                    fontWeight: FontWeight.w900,
                    fontFeatures: _tabular,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('yi_score'.tr.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: _label(context)),
                Text(
                  '${score ?? '?'} / 100',
                  maxLines: 1,
                  style: t.titleMedium?.copyWith(color: YiPanel.ink, fontFeatures: _tabular),
                ),
              ],
            ),
          ),
          _Stat(icon: Icons.favorite_rounded, color: YiPanel.green, label: 'yi_lives'.tr, value: lives),
          const SizedBox(width: 14),
          _Stat(icon: Icons.circle, color: YiPanel.starColor, label: 'yi_coins'.tr, value: coins),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.color, required this.label, required this.value});
  final IconData icon;
  final Color color;
  final String label;
  final int? value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 4),
            Text(
              value == null ? '?' : '$value',
              style: t.titleLarge?.copyWith(color: YiPanel.ink, fontWeight: FontWeight.w800, fontFeatures: _tabular),
            ),
          ],
        ),
        Text(label, maxLines: 1, style: t.labelSmall?.copyWith(color: YiPanel.ink)),
      ],
    );
  }
}

/// A count out of [max] with a bar; the border turns green when complete.
class _Tally extends StatelessWidget {
  const _Tally({
    required this.label,
    required this.icon,
    required this.value,
    required this.max,
    required this.color,
    this.segmented = false,
  });
  final String label;
  final Widget icon;
  final int? value;
  final int max;
  final Color color;

  /// One piece per item (the five flowers) instead of a continuous bar.
  final bool segmented;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final done = value == max;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: _card(done ? YiPanel.green : color),
      child: Row(
        children: [
          icon,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _label(context),
                      ),
                    ),
                    Text(
                      '${value ?? '?'} / $max',
                      style: t.titleLarge?.copyWith(
                        color: YiPanel.ink,
                        fontWeight: FontWeight.w900,
                        fontFeatures: _tabular,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 8,
                  child: segmented
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < max; i++) ...[
                              if (i > 0) const SizedBox(width: 6),
                              Expanded(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: i < (value ?? 0)
                                        ? (done ? YiPanel.green : color)
                                        : color.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: (value ?? 0) / max,
                            minHeight: 8,
                            color: done ? YiPanel.green : color,
                            backgroundColor: color.withValues(alpha: 0.18),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A red coin, drawn by DSnes.
class _CoinIcon extends StatelessWidget {
  const _CoinIcon();

  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 38,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const RadialGradient(
        center: Alignment(-0.35, -0.4),
        radius: 0.9,
        colors: [Color(0xFFFF8A7A), YiPanel.redColor],
      ),
      border: Border.all(color: const Color(0xFF8A1F18), width: 3),
    ),
  );
}

/// The level score as a ring filled up to [fraction].
class _RingPainter extends CustomPainter {
  const _RingPainter({required this.fraction, required this.color});
  final double fraction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(5, 5, size.width - 10, size.height - 10);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..color = YiPanel.ink.withValues(alpha: 0.12);
    canvas.drawArc(r, 0, 2 * math.pi, false, base);
    final f = fraction.clamp(0.0, 1.0);
    if (f > 0) {
      canvas.drawArc(
        r,
        -math.pi / 2,
        2 * math.pi * f,
        false,
        base
          ..color = color
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.fraction != fraction || old.color != color;
}

/// A smiling flower in DSnes' own drawing: petals and a face when [lit], a
/// faint outline otherwise.
class _FlowerPainter extends CustomPainter {
  const _FlowerPainter({required this.lit});
  final bool lit;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final pr = size.width * 0.2;
    final petal = Paint()
      ..color = lit ? YiPanel.flowerColor : YiPanel.ink.withValues(alpha: 0.15)
      ..style = lit ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3;
      canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * (pr * 1.4), pr, petal);
    }
    final face = Paint()..color = lit ? const Color(0xFFFFE14D) : YiPanel.paper;
    canvas.drawCircle(c, pr * 1.2, face);
    if (!lit) return;
    final eye = Paint()..color = YiPanel.ink;
    canvas.drawCircle(c + Offset(-pr * 0.4, -pr * 0.25), pr * 0.15, eye);
    canvas.drawCircle(c + Offset(pr * 0.4, -pr * 0.25), pr * 0.15, eye);
    canvas.drawArc(
      Rect.fromCircle(center: c + Offset(0, pr * 0.1), radius: pr * 0.5),
      0.2,
      math.pi - 0.4,
      false,
      Paint()
        ..color = YiPanel.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(_FlowerPainter old) => old.lit != lit;
}

/// The world map: each level's best score, as the SCORE screen shows it
/// (red at 100, green when cleared, empty when not), and the world's total.
class _MapView extends StatelessWidget {
  const _MapView({required this.values});
  final Map<String, int?> values;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scores = yiLevelScores(values);
    final total = yiWorldTotal(scores);
    final perfect = scores.where((s) => s == 100).length;
    final toUnlock = yiLevelsToUnlock(scores);
    final max = yiWorldLevels * 100;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: _card(perfect == yiWorldLevels ? YiPanel.green : YiPanel.ink.withValues(alpha: 0.5)),
          child: Row(
            children: [
              SizedBox(
                width: 64,
                height: 64,
                child: CustomPaint(
                  painter: _RingPainter(
                    fraction: (total ?? 0) / max,
                    color: perfect == yiWorldLevels ? YiPanel.green : YiPanel.starColor,
                  ),
                  child: Center(
                    child: Text(
                      '1',
                      style: t.headlineSmall?.copyWith(color: YiPanel.ink, fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'yi_world'.trParams({'n': '1'}).toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _label(context),
                    ),
                    Text(
                      '${total ?? '?'} / $max',
                      maxLines: 1,
                      style: t.titleLarge?.copyWith(
                        color: YiPanel.ink,
                        fontWeight: FontWeight.w900,
                        fontFeatures: _tabular,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$perfect / $yiWorldLevels',
                    style: t.titleLarge?.copyWith(
                      color: YiPanel.redColor,
                      fontWeight: FontWeight.w900,
                      fontFeatures: _tabular,
                    ),
                  ),
                  Text('yi_perfect'.tr, maxLines: 1, style: t.labelSmall?.copyWith(color: YiPanel.ink)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Column(
            children: [
              // As the game's own map: 1-1 to 1-5, then 1-6 to 1-8 and the
              // two "?" stages (Extra and Bonus).
              for (var row = 0; row < 2; row++) ...[
                if (row > 0) const SizedBox(height: 10),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var col = 0; col < 5; col++) ...[
                        if (col > 0) const SizedBox(width: 8),
                        Expanded(
                          child: row * 5 + col < yiWorldLevels
                              ? _LevelTile(index: row * 5 + col, score: scores[row * 5 + col])
                              : _SecretTile(
                                  label: (row * 5 + col == yiWorldLevels ? 'yi_extra' : 'yi_bonus').tr,
                                  open: toUnlock == 0,
                                ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          toUnlock == null
              ? ''
              : toUnlock == 0
              ? 'yi_secret_open'.tr
              : 'yi_secret_progress'.trParams({'n': '$toUnlock'}),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: t.titleSmall?.copyWith(color: YiPanel.ink, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

/// One level of the world on the map view: its name and best score.
class _LevelTile extends StatelessWidget {
  const _LevelTile({required this.index, required this.score});
  final int index;
  final int? score;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = score;
    final perfect = s == 100;
    final cleared = s != null && s > 0;
    final fill = perfect
        ? YiPanel.redColor
        : cleared
        ? YiPanel.green
        : Colors.white.withValues(alpha: 0.5);
    final ink = cleared ? Colors.white : YiPanel.ink.withValues(alpha: 0.6);
    return Container(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: YiPanel.ink.withValues(alpha: 0.55), width: 2),
      ),
      padding: const EdgeInsets.all(6),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (yiCastles.contains(index)) ...[
                  Icon(Icons.castle_rounded, size: 18, color: ink),
                  const SizedBox(width: 4),
                ],
                Text(
                  '1-${index + 1}',
                  style: t.labelLarge?.copyWith(color: ink, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            Text(
              s == null ? '?' : (cleared ? '$s' : '–'),
              style: t.headlineMedium?.copyWith(color: ink, fontWeight: FontWeight.w900, fontFeatures: _tabular),
            ),
          ],
        ),
      ),
    );
  }
}

/// One of the world's two "?" stages on the map view: locked until every
/// level has 100, then open. Its own score is not measured yet.
class _SecretTile extends StatelessWidget {
  const _SecretTile({required this.label, required this.open});
  final String label;
  final bool open;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final ink = open ? Colors.white : YiPanel.ink.withValues(alpha: 0.6);
    return Container(
      decoration: BoxDecoration(
        color: open ? YiPanel.starColor : YiPanel.ink.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: YiPanel.ink.withValues(alpha: 0.55), width: 2),
      ),
      padding: const EdgeInsets.all(6),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: t.labelLarge?.copyWith(color: ink, fontWeight: FontWeight.w800),
            ),
            Icon(open ? Icons.lock_open_rounded : Icons.lock_rounded, size: 34, color: ink),
          ],
        ),
      ),
    );
  }
}
