import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../ui/app_theme.dart';
import '../game_profile.dart';
import 'sm_game.dart';

/// Which page of the Super Metroid panel is shown. Kept in a controller so
/// the page survives the ~10 Hz rebuilds with new RAM values.
class SmPanelController extends GetxController {
  final page = 0.obs;

  static const pages = 2;

  void next() => page.value = (page.value + 1) % pages;
  void previous() => page.value = (page.value + pages - 1) % pages;
}

/// Bottom-screen panel for Super Metroid, in two pages without scrolling:
/// 1. HUD (area, time, energy, ammo) and the explored map.
/// 2. Items and beams, item %, and bosses.
/// Arrows or a horizontal swipe switch pages.
class SmPanel extends StatelessWidget {
  const SmPanel({super.key, required this.profile, required this.values});

  final GameProfile profile;
  final Map<String, int?> values;

  /// Samus' suit orange and the HUD's energy green.
  static const orange = Color(0xFFF08A24);
  static const energy = Color(0xFF5BD46A);

  static SmPanelController get _c => Get.isRegistered<SmPanelController>()
      ? Get.find<SmPanelController>()
      : Get.put(SmPanelController(), permanent: true);

  @override
  Widget build(BuildContext context) {
    final c = _c;
    final s = SmState(values);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v < -200) c.next();
        if (v > 200) c.previous();
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Obx(() {
          final page = c.page.value;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Nav(
                title: page == 0 ? 'sm_map'.tr : 'sm_items_bosses'.tr,
                page: page,
                onPrevious: c.previous,
                onNext: c.next,
              ),
              const SizedBox(height: 8),
              Expanded(
                child: page == 0
                    ? _MapPage(s: s, map: SmMap(values))
                    : _GearPage(s: s),
              ),
            ],
          );
        }),
      ),
    );
  }
}

String _n(int? v) => v == null ? '?' : '$v';

class _Nav extends StatelessWidget {
  const _Nav({
    required this.title,
    required this.page,
    required this.onPrevious,
    required this.onNext,
  });

  final String title;
  final int page;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget arrow(IconData i, VoidCallback f) => IconButton.filledTonal(
          onPressed: f,
          icon: Icon(i, size: 28),
          style: IconButton.styleFrom(minimumSize: const Size(52, 44)),
        );
    return Row(children: [
      arrow(Icons.chevron_left_rounded, onPrevious),
      Expanded(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < SmPanelController.pages; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == page ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == page ? SmPanel.orange : Snes.edge,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
          ]),
        ]),
      ),
      arrow(Icons.chevron_right_rounded, onNext),
    ]);
  }
}

// ---------------------------------------------------------------- page 1

class _MapPage extends StatelessWidget {
  const _MapPage({required this.s, required this.map});
  final SmState s;
  final SmMap map;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Hud(s: s),
        const SizedBox(height: 10),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: Snes.panel(),
            child: _MapView(map: map),
          ),
        ),
      ],
    );
  }
}

/// Area, time, energy (digits + tanks, as on the game's HUD), reserve and
/// ammo, in a compact block.
class _Hud extends StatelessWidget {
  const _Hud({required this.s});
  final SmState s;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final tanks = s.tanks ?? 0;
    final full = s.fullTanks ?? 0;
    final reserveMax = s.v['reserve_max'];
    Widget ammo(String label, String key, Color color) {
      final max = s.v['${key}_max'];
      return Expanded(
        child: Opacity(
          opacity: max == 0 ? 0.35 : 1,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.labelMedium?.copyWith(color: Snes.muted)),
            ),
            const SizedBox(width: 6),
            Text('${_n(s.v[key])}/${_n(max)}',
                style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          ]),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: Snes.panel(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(
              child: Text(s.area ?? '?',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.titleLarge?.copyWith(color: SmPanel.orange, fontWeight: FontWeight.w800)),
            ),
            Icon(Icons.timer_outlined, size: 18, color: Snes.muted),
            const SizedBox(width: 4),
            Text(s.time ?? '?', style: t.titleSmall),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Text(
              s.energyDigits == null ? '?' : s.energyDigits!.toString().padLeft(2, '0'),
              style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: SmPanel.energy),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Wrap(spacing: 4, runSpacing: 4, children: [
                for (var i = 0; i < tanks; i++)
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: i < full ? SmPanel.energy : Colors.transparent,
                      borderRadius: BorderRadius.circular(3),
                      border: Border.all(color: SmPanel.energy, width: 2),
                    ),
                  ),
              ]),
            ),
            if (reserveMax != null && reserveMax > 0)
              Text('${'sm_reserve'.tr} ${_n(s.v['reserve'])}/$reserveMax',
                  style: t.labelMedium?.copyWith(color: Snes.muted)),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            ammo('Missiles', 'missiles', Snes.red),
            ammo('Super', 'supers', Snes.green),
            ammo('P. Bombs', 'power_bombs', Snes.yellow),
          ]),
        ],
      ),
    );
  }
}

/// Explored tiles of the current area, drawn by DSnes from the explored bits
/// (no game graphics), zoomed to what has been explored, with Samus' tile.
class _MapView extends StatelessWidget {
  const _MapView({required this.map});
  final SmMap map;

  static const room = Color(0xFFC8407E);

  @override
  Widget build(BuildContext context) {
    if (!map.known) {
      return Center(
        child: Text('?', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Snes.muted)),
      );
    }
    var x0 = SmMap.width, y0 = SmMap.height, x1 = -1, y1 = -1;
    void grow(int x, int y) {
      if (x < x0) x0 = x;
      if (y < y0) y0 = y;
      if (x > x1) x1 = x;
      if (y > y1) y1 = y;
    }

    for (var y = 0; y < SmMap.height; y++) {
      for (var x = 0; x < SmMap.width; x++) {
        if (map.explored(x, y) == true) grow(x, y);
      }
    }
    final samus = map.samus;
    if (samus != null) grow(samus.$1, samus.$2);
    if (x1 < 0) {
      x0 = 0;
      y0 = 0;
      x1 = 0;
      y1 = 0;
    }
    return LayoutBuilder(builder: (context, c) {
      // Some room around the explored part, at least 16 x 12 tiles, then
      // widened or heightened to the box's shape so the tiles stay square.
      const pad = 2;
      var ax0 = x0 - pad, ay0 = y0 - pad, ax1 = x1 + pad, ay1 = y1 + pad;
      while (ax1 - ax0 + 1 < 16) {
        ax0--;
        ax1++;
      }
      while (ay1 - ay0 + 1 < 12) {
        ay0--;
        ay1++;
      }
      if (c.maxHeight > 0 && c.maxWidth > 0) {
        final aspect = c.maxWidth / c.maxHeight;
        while ((ax1 - ax0 + 1) / (ay1 - ay0 + 1) < aspect - 0.1) {
          ax0--;
          ax1++;
        }
        while ((ax1 - ax0 + 1) / (ay1 - ay0 + 1) > aspect + 0.1) {
          ay0--;
          ay1++;
        }
      }
      final cols = ax1 - ax0 + 1, rows = ay1 - ay0 + 1;
      final tile = [c.maxWidth / cols, c.maxHeight / rows, 36.0].reduce((a, b) => a < b ? a : b);
      return Center(
        child: SizedBox(
          width: tile * cols,
          height: tile * rows,
          child: CustomPaint(
            painter: _MapPainter(
              map: map,
              x0: ax0,
              y0: ay0,
              cols: cols,
              rows: rows,
              samus: samus,
              grid: Snes.edge,
              room: room,
              marker: SmPanel.orange,
            ),
          ),
        ),
      );
    });
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.map,
    required this.x0,
    required this.y0,
    required this.cols,
    required this.rows,
    required this.samus,
    required this.grid,
    required this.room,
    required this.marker,
  });

  final SmMap map;
  final int x0, y0, cols, rows;
  final (int, int)? samus;
  final Color grid, room, marker;

  @override
  void paint(Canvas canvas, Size size) {
    final tile = size.width / cols;
    final dot = Paint()..color = grid.withValues(alpha: 0.6);
    final fill = Paint()..color = room;
    final edge = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (tile / 8).clamp(1.0, 2.5);
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final x = x0 + c, y = y0 + r;
        final rect = Rect.fromLTWH(c * tile, r * tile, tile, tile);
        if (map.explored(x, y) == true) {
          canvas.drawRect(rect.deflate(0.5), fill);
          // Outline only where the explored area ends.
          final p = Path();
          if (map.explored(x, y - 1) != true) p..moveTo(rect.left, rect.top)..lineTo(rect.right, rect.top);
          if (map.explored(x, y + 1) != true) p..moveTo(rect.left, rect.bottom)..lineTo(rect.right, rect.bottom);
          if (map.explored(x - 1, y) != true) p..moveTo(rect.left, rect.top)..lineTo(rect.left, rect.bottom);
          if (map.explored(x + 1, y) != true) p..moveTo(rect.right, rect.top)..lineTo(rect.right, rect.bottom);
          canvas.drawPath(p, edge);
        } else {
          canvas.drawCircle(rect.center, (tile / 14).clamp(0.6, 1.8), dot);
        }
      }
    }
    final s = samus;
    if (s != null) {
      final c = s.$1 - x0, r = s.$2 - y0;
      if (c >= 0 && c < cols && r >= 0 && r < rows) {
        final center = Rect.fromLTWH(c * tile, r * tile, tile, tile).center;
        canvas.drawCircle(center, tile * 0.34, Paint()..color = marker);
        canvas.drawCircle(
          center,
          tile * 0.34,
          Paint()
            ..color = Colors.black
            ..style = PaintingStyle.stroke
            ..strokeWidth = (tile / 10).clamp(1.0, 2.0),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) => true;
}

// ---------------------------------------------------------------- page 2

/// Icon of each item and beam (DSnes' own, not game graphics).
const _itemIcons = <String, IconData>{
  'Morph Ball': Icons.radio_button_checked_rounded,
  'Bombs': Icons.flare_rounded,
  'Spring Ball': Icons.sports_baseball_rounded,
  'Hi-Jump Boots': Icons.keyboard_double_arrow_up_rounded,
  'Speed Booster': Icons.speed_rounded,
  'Space Jump': Icons.rocket_launch_rounded,
  'Screw Attack': Icons.cyclone_rounded,
  'Varia Suit': Icons.shield_rounded,
  'Gravity Suit': Icons.shield_moon_rounded,
  'Grapple Beam': Icons.link_rounded,
  'X-Ray Scope': Icons.visibility_rounded,
  'Charge Beam': Icons.bolt_rounded,
  'Ice Beam': Icons.ac_unit_rounded,
  'Wave Beam': Icons.waves_rounded,
  'Spazer': Icons.reorder_rounded,
  'Plasma Beam': Icons.whatshot_rounded,
};

const _bossColors = <String, Color>{
  'Kraid': Color(0xFF4FB477),
  'Phantoon': Color(0xFF9C6ADE),
  'Draygon': Color(0xFF3FB6C6),
  'Ridley': Color(0xFFE5484D),
};

class _GearPage extends StatelessWidget {
  const _GearPage({required this.s});
  final SmState s;

  @override
  Widget build(BuildContext context) {
    // Laid out for the Thor's bottom screen; scaled down (never scrolled)
    // if a smaller window or a longer translation needs it.
    return LayoutBuilder(builder: (context, c) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: c.maxWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ItemsCard(s: s),
              const SizedBox(height: 12),
              _BossesCard(s: s),
            ],
          ),
        ),
      );
    });
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text.toUpperCase(),
        style: Theme.of(context)
            .textTheme
            .labelMedium
            ?.copyWith(color: Snes.muted, letterSpacing: 1.4, fontWeight: FontWeight.w700));
  }
}

class _ItemsCard extends StatelessWidget {
  const _ItemsCard({required this.s});
  final SmState s;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final count = s.itemCount;
    Widget grid(List<SmItem> items, Color color) => LayoutBuilder(builder: (context, c) {
          const cols = 6, gap = 8.0;
          final w = (c.maxWidth - gap * (cols - 1)) / cols;
          return Wrap(spacing: gap, runSpacing: gap, children: [
            for (final i in items)
              SizedBox(
                width: w,
                child: _ItemTile(
                  item: i,
                  color: color,
                  have: s.has(i),
                  on: s.has(i, equipped: true),
                ),
              ),
          ]);
        });
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: Snes.panel(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(
              child: Text('sm_items'.tr, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            ),
            SizedBox(
              width: 120,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (count ?? 0) / 100,
                  minHeight: 8,
                  color: SmPanel.orange,
                  backgroundColor: Snes.edge,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(count == null ? '?%' : '$count%',
                style: t.titleLarge?.copyWith(color: SmPanel.orange, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 10),
          _SectionTitle('sm_equipment'.tr),
          const SizedBox(height: 6),
          grid(smItems, SmPanel.orange),
          const SizedBox(height: 10),
          _SectionTitle('sm_beams'.tr),
          const SizedBox(height: 6),
          grid(smBeams, const Color(0xFF5AA9F0)),
        ],
      ),
    );
  }
}

/// One item: lit when found and switched on, outlined with "OFF" when found
/// but switched off in the pause menu, dark when not found yet.
class _ItemTile extends StatelessWidget {
  const _ItemTile({required this.item, required this.color, required this.have, required this.on});

  final SmItem item;
  final Color color;
  final bool? have;
  final bool? on;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final found = have == true;
    final off = found && on == false;
    final fg = found ? (off ? color.withValues(alpha: 0.7) : color) : Snes.muted.withValues(alpha: 0.45);
    return Container(
      height: 74,
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
      decoration: BoxDecoration(
        color: found && !off ? color.withValues(alpha: 0.16) : Snes.surfaceHigh.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: found ? color.withValues(alpha: off ? 0.45 : 0.9) : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Stack(children: [
        Positioned.fill(
          child: Column(children: [
            Icon(_itemIcons[item.name] ?? Icons.help_outline, size: 26, color: fg),
            const Spacer(),
            Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: t.labelSmall?.copyWith(
                color: found ? Snes.text : Snes.muted.withValues(alpha: 0.6),
                fontWeight: found ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ]),
        ),
        if (have == null)
          Positioned(top: 0, right: 2, child: Text('?', style: t.labelSmall?.copyWith(color: Snes.muted))),
        if (off)
          Positioned(
            top: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(color: Snes.edge, borderRadius: BorderRadius.circular(4)),
              child: Text('OFF', style: t.labelSmall?.copyWith(fontSize: 9, color: Snes.text)),
            ),
          ),
      ]),
    );
  }
}

class _BossesCard extends StatelessWidget {
  const _BossesCard({required this.s});
  final SmState s;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final majors = smBosses.where((b) => b.major).toList();
    final minors = smBosses.where((b) => !b.major).toList();
    final defeated = majors.where((b) => s.defeated(b) == true).length;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: Snes.panel(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(
              child: Text('sm_bosses'.tr, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            ),
            Text('$defeated / ${majors.length}',
                style: t.titleLarge?.copyWith(color: SmPanel.orange, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            for (final b in majors) ...[
              if (b != majors.first) const SizedBox(width: 8),
              Expanded(child: _BossTile(boss: b, defeated: s.defeated(b))),
            ],
          ]),
          const SizedBox(height: 12),
          _SectionTitle('sm_minibosses'.tr),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final b in minors) _MiniBoss(boss: b, defeated: s.defeated(b)),
          ]),
        ],
      ),
    );
  }
}

/// A main boss: a coloured emblem with its initial, filled once beaten.
class _BossTile extends StatelessWidget {
  const _BossTile({required this.boss, required this.defeated});
  final SmBoss boss;
  final bool? defeated;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final color = _bossColors[boss.name] ?? SmPanel.orange;
    final done = defeated == true;
    return Container(
      height: 104,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: done ? color.withValues(alpha: 0.16) : Snes.surfaceHigh.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: done ? color : Snes.edge, width: 1.5),
      ),
      child: Column(children: [
        Stack(clipBehavior: Clip.none, children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? color : Colors.transparent,
              border: Border.all(color: color.withValues(alpha: done ? 1 : 0.6), width: 2.5),
            ),
            child: Text(
              boss.name[0],
              style: t.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
                color: done ? Colors.black : color.withValues(alpha: 0.8),
              ),
            ),
          ),
          if (done)
            Positioned(
              right: -6,
              bottom: -4,
              child: Container(
                decoration: BoxDecoration(color: Snes.surface, shape: BoxShape.circle),
                child: const Icon(Icons.check_circle_rounded, size: 20, color: Snes.green),
              ),
            ),
        ]),
        const Spacer(),
        Text(
          defeated == null ? '${boss.name} ?' : boss.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t.labelLarge?.copyWith(
            color: done ? Snes.text : Snes.muted,
            fontWeight: FontWeight.w700,
          ),
        ),
      ]),
    );
  }
}

class _MiniBoss extends StatelessWidget {
  const _MiniBoss({required this.boss, required this.defeated});
  final SmBoss boss;
  final bool? defeated;

  @override
  Widget build(BuildContext context) {
    final done = defeated == true;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: done ? Snes.green.withValues(alpha: 0.16) : Colors.transparent,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: done ? Snes.green : Snes.edge, width: 1.5),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(
          defeated == null
              ? Icons.help_outline_rounded
              : (done ? Icons.check_rounded : Icons.circle_outlined),
          size: 15,
          color: done ? Snes.green : Snes.muted,
        ),
        const SizedBox(width: 6),
        Text(boss.name,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(color: done ? Snes.text : Snes.muted)),
      ]),
    );
  }
}
