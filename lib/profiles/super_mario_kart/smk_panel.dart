import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../ui/app_theme.dart';
import '../game_profile.dart';
import 'smk_game.dart';

/// Page shown and the road driven so far. Kept in a controller so both
/// survive the ~10 Hz rebuilds with new RAM values.
class SmkPanelController extends GetxController {
  final page = 0.obs;
  final trail = SmkTrail();

  static const pages = 2;

  void next() => page.value = (page.value + 1) % pages;
  void previous() => page.value = (page.value + pages - 1) % pages;
}

/// Bottom-screen panel for Super Mario Kart, in two pages:
/// 1. Live radar of the course with every kart, and the player's race info.
/// 2. Standings: every racer by position, with their lap.
class SmkPanel extends StatelessWidget {
  const SmkPanel({super.key, required this.profile, required this.values});

  final GameProfile profile;
  final Map<String, int?> values;

  static const accent = Color(0xFFE53935);

  static SmkPanelController get _c => Get.isRegistered<SmkPanelController>()
      ? Get.find<SmkPanelController>()
      : Get.put(SmkPanelController(), permanent: true);

  @override
  Widget build(BuildContext context) {
    final c = _c;
    final s = SmkState(values);
    c.trail.update(s);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v < -200) c.next();
        if (v > 200) c.previous();
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
        child: Obx(() {
          final page = c.page.value;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Nav(
                title: page == 0 ? 'smk_radar'.tr : 'smk_standings'.tr,
                page: page,
                onPrevious: c.previous,
                onNext: c.next,
              ),
              const SizedBox(height: 6),
              Expanded(
                child: page == 0 ? _RadarPage(s: s, trail: c.trail) : _StandingsPage(s: s),
              ),
            ],
          );
        }),
      ),
    );
  }
}

String _n(int? v) => v == null ? '?' : '$v';

Color _colorOf(SmkRacer r) => r.character == null ? Snes.muted : Color(r.character!.color);

class _Nav extends StatelessWidget {
  const _Nav({required this.title, required this.page, required this.onPrevious, required this.onNext});

  final String title;
  final int page;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget arrow(IconData i, VoidCallback f) => IconButton.filledTonal(
      onPressed: f,
      icon: Icon(i, size: 26),
      style: IconButton.styleFrom(minimumSize: const Size(56, 38), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
    );
    return Row(
      children: [
        arrow(Icons.chevron_left_rounded, onPrevious),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < SmkPanelController.pages; i++)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == page ? 18 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == page ? SmkPanel.accent : Snes.edge,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        arrow(Icons.chevron_right_rounded, onNext),
      ],
    );
  }
}

// ---------------------------------------------------------------- page 1

/// Square radar on the left, the player's race on the right.
class _RadarPage extends StatelessWidget {
  const _RadarPage({required this.s, required this.trail});
  final SmkState s;
  final SmkTrail trail;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final side = c.maxHeight < c.maxWidth * 0.62 ? c.maxHeight : c.maxWidth * 0.62;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: side,
              height: side,
              padding: const EdgeInsets.all(8),
              decoration: Snes.panel(),
              child: CustomPaint(
                painter: _RadarPainter(
                  racers: s.racers,
                  line: s.courseLine,
                  visited: trail.visited,
                  road: Snes.surfaceHigh,
                  edge: Snes.edge,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: _RaceInfo(s: s)),
          ],
        );
      },
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter({
    required this.racers,
    required this.line,
    required this.visited,
    required this.road,
    required this.edge,
  });

  final List<SmkRacer> racers;
  final List<(int, int)> line;
  final Set<int> visited;
  final Color road;
  final Color edge;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / smkCourseSize;
    Offset at(int x, int y) => Offset(x * k, y * k);

    // Road driven so far.
    final cell = SmkTrail.cell * k;
    final trailPaint = Paint()..color = road;
    for (final i in visited) {
      final x = (i % SmkTrail.cells) * cell, y = (i ~/ SmkTrail.cells) * cell;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, cell, cell).inflate(cell * 0.6), Radius.circular(cell)),
        trailPaint,
      );
    }

    // Course line through the checkpoint targets.
    if (line.length >= 2) {
      final p = Path()..moveTo(at(line.first.$1, line.first.$2).dx, at(line.first.$1, line.first.$2).dy);
      for (final q in line.skip(1)) {
        final o = at(q.$1, q.$2);
        p.lineTo(o.dx, o.dy);
      }
      p.close();
      canvas.drawPath(
        p,
        Paint()
          ..color = edge
          ..style = PaintingStyle.stroke
          ..strokeWidth = (36 * k).clamp(6.0, 30.0)
          ..strokeJoin = StrokeJoin.round,
      );
      // Start: the first checkpoint.
      final start = at(line.first.$1, line.first.$2);
      canvas.drawCircle(start, (14 * k).clamp(3.0, 8.0), Paint()..color = Colors.white);
    }

    // Karts, player 1 last so it stays on top.
    final r = (22 * k).clamp(6.0, 13.0);
    for (final racer in racers.reversed) {
      if (!racer.hasPosition) continue;
      final o = at(racer.x!, racer.y!);
      final color = racer.character == null ? Colors.grey : Color(racer.character!.color);
      final me = racer.index == 0;
      canvas.drawCircle(o, me ? r * 1.35 : r, Paint()..color = color);
      canvas.drawCircle(
        o,
        me ? r * 1.35 : r,
        Paint()
          ..color = me ? Colors.white : Colors.black.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = me ? 3 : 1.5,
      );
      final label = racer.rank == null ? '' : '${racer.rank}';
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(color: Colors.black, fontSize: (me ? r * 1.35 : r) * 1.15, fontWeight: FontWeight.w900),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, o - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_RadarPainter old) => true;
}

/// Position, lap, item, coins and time of player 1.
class _RaceInfo extends StatelessWidget {
  const _RaceInfo({required this.s});
  final SmkState s;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = s.player;
    final item = switch (s.itemState) {
      null => '?',
      SmkItemState.roulette => '…',
      SmkItemState.none => '—',
      SmkItemState.holding => s.item ?? '?',
    };
    Widget stat(String label, String value, {Color? color, double? size}) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.labelSmall?.copyWith(color: Snes.muted, letterSpacing: 1.2, fontWeight: FontWeight.w700),
          ),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: color, fontSize: size),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      decoration: Snes.panel(),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 150,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(color: _colorOf(p), shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      p.character?.name ?? '?',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              stat(
                'smk_position'.tr,
                p.rank == null ? '?' : '${p.rank} / ${s.racerCount}',
                color: SmkPanel.accent,
                size: 30,
              ),
              stat('smk_lap'.tr, p.finished ? 'smk_finished'.tr : '${_n(p.lap)} / $smkLaps'),
              stat('smk_item'.tr, item),
              stat('smk_coins'.tr, _n(s.coins), color: const Color(0xFFFFC83D)),
              stat('smk_time'.tr, s.time ?? '?'),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- page 2

class _StandingsPage extends StatelessWidget {
  const _StandingsPage({required this.s});
  final SmkState s;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final rows = s.standings;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: Snes.panel(),
      child: Column(
        children: [
          for (final r in rows)
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 2),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: r.index == 0
                      ? SmkPanel.accent.withValues(alpha: 0.18)
                      : Snes.surfaceHigh.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: r.index == 0 ? SmkPanel.accent : Colors.transparent, width: 1.5),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 34,
                      child: Text(_n(r.rank), style: t.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                    ),
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(color: _colorOf(r), shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        r.character?.name ?? '?',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleSmall?.copyWith(fontWeight: r.index == 0 ? FontWeight.w800 : FontWeight.w600),
                      ),
                    ),
                    if (r.index == 0)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Text(
                          'smk_you'.tr,
                          style: t.labelMedium?.copyWith(color: SmkPanel.accent, fontWeight: FontWeight.w800),
                        ),
                      ),
                    if (r.finished)
                      const Icon(Icons.sports_score_rounded, size: 20)
                    else
                      Text('${'smk_lap'.tr} ${_n(r.lap)}/$smkLaps', style: t.labelLarge?.copyWith(color: Snes.muted)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
