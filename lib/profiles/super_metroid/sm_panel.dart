import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../ui/app_theme.dart';
import '../game_profile.dart';
import 'sm_game.dart';

/// Bottom-screen panel for Super Metroid: energy, reserve and ammo, item
/// progress (items and beams, collected and switched on) and bosses.
class SmPanel extends StatelessWidget {
  const SmPanel({super.key, required this.profile, required this.values});

  final GameProfile profile;
  final Map<String, int?> values;

  /// Samus' suit orange and the HUD's energy green.
  static const orange = Color(0xFFF08A24);
  static const energy = Color(0xFF5BD46A);

  @override
  Widget build(BuildContext context) {
    final s = SmState(values);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      children: [
        _Status(s: s),
        const SizedBox(height: 14),
        _MapCard(s: s, map: SmMap(values)),
        const SizedBox(height: 14),
        _Ammo(s: s),
        const SizedBox(height: 14),
        _Items(s: s),
        const SizedBox(height: 14),
        _Bosses(s: s),
      ],
    );
  }
}

String _n(int? v) => v == null ? '?' : '$v';

class _Card extends StatelessWidget {
  const _Card({required this.child, this.title, this.trailing});
  final Widget child;
  final String? title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: Snes.panel(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Row(children: [
              Expanded(child: Text(title!, style: t.titleMedium)),
              ?trailing,
            ]),
            const SizedBox(height: 10),
          ],
          child,
        ],
      ),
    );
  }
}

/// Area, time, energy tanks and reserve.
class _Status extends StatelessWidget {
  const _Status({required this.s});
  final SmState s;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final tanks = s.tanks ?? 0;
    final full = s.fullTanks ?? 0;
    final mode = switch (s.reserveMode) {
      1 => 'sm_reserve_auto'.tr,
      2 => 'sm_reserve_manual'.tr,
      _ => null,
    };
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(
              child: Text(s.area ?? '?',
                  style: t.headlineSmall?.copyWith(
                      color: SmPanel.orange, fontWeight: FontWeight.w700)),
            ),
            Icon(Icons.timer_outlined, size: 20, color: Snes.muted),
            const SizedBox(width: 6),
            Text(s.time ?? '?', style: t.titleMedium),
          ]),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text('sm_energy'.tr.toUpperCase(),
                  style: t.labelLarge?.copyWith(color: SmPanel.energy, letterSpacing: 1.2)),
              const SizedBox(width: 12),
              Text(
                s.energyDigits == null ? '?' : s.energyDigits!.toString().padLeft(2, '0'),
                style: t.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  children: [
                    for (var i = 0; i < tanks; i++)
                      Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: i < full ? SmPanel.energy : Colors.transparent,
                          borderRadius: BorderRadius.circular(3),
                          border: Border.all(color: SmPanel.energy, width: 2),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${'sm_energy'.tr}: ${_n(s.energy)} / ${_n(s.energyMax)}'
            '   ·   ${'sm_reserve'.tr}: ${_n(s.v['reserve'])} / ${_n(s.v['reserve_max'])}'
            '${mode == null ? '' : ' ($mode)'}',
            style: t.bodyMedium?.copyWith(color: Snes.muted),
          ),
        ],
      ),
    );
  }
}

/// Missiles, Super Missiles and Power Bombs: current / max.
class _Ammo extends StatelessWidget {
  const _Ammo({required this.s});
  final SmState s;

  @override
  Widget build(BuildContext context) {
    Widget tile(String name, String key, Color c) {
      final max = s.v['${key}_max'];
      final none = max == 0;
      return Expanded(
        child: Opacity(
          opacity: none ? 0.4 : 1,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: Snes.panel(border: c.withValues(alpha: 0.6)),
            child: Column(children: [
              Text(name,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(color: c)),
              const SizedBox(height: 4),
              Text('${_n(s.v[key])} / ${_n(max)}',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      );
    }

    return Row(children: [
      tile('Missiles', 'missiles', Snes.red),
      const SizedBox(width: 10),
      tile('Super Missiles', 'supers', Snes.green),
      const SizedBox(width: 10),
      tile('Power Bombs', 'power_bombs', Snes.yellow),
    ]);
  }
}

/// Items and beams: lit when collected, outlined when collected but switched
/// off, dim when not found yet.
class _Items extends StatelessWidget {
  const _Items({required this.s});
  final SmState s;

  @override
  Widget build(BuildContext context) {
    final count = s.itemCount;
    Widget chips(List<SmItem> items, Color c) => Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final i in items)
              _Chip(
                label: i.name,
                color: c,
                on: s.has(i),
                equipped: s.has(i, equipped: true),
              ),
          ],
        );
    final t = Theme.of(context).textTheme;
    return _Card(
      title: 'sm_items'.tr,
      trailing: Text(
        count == null ? '?%' : '$count%',
        style: t.titleLarge?.copyWith(color: SmPanel.orange, fontWeight: FontWeight.w800),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('sm_equipment'.tr, style: t.labelLarge?.copyWith(color: Snes.muted)),
          const SizedBox(height: 6),
          chips(smItems, SmPanel.orange),
          const SizedBox(height: 12),
          Text('sm_beams'.tr, style: t.labelLarge?.copyWith(color: Snes.muted)),
          const SizedBox(height: 6),
          chips(smBeams, Snes.blue),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color, required this.on, this.equipped});
  final String label;
  final Color color;
  final bool? on;
  final bool? equipped;

  @override
  Widget build(BuildContext context) {
    final have = on == true;
    final off = have && equipped == false;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: have && !off ? color.withValues(alpha: 0.85) : Colors.transparent,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: have ? color : Snes.edge, width: 1.5),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (on == null)
          Text('? ', style: TextStyle(color: Snes.muted))
        else if (!have)
          Icon(Icons.lock_outline_rounded, size: 14, color: Snes.muted),
        if (on != null && !have) const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: have && !off ? Colors.black : (have ? color : Snes.muted),
              ),
        ),
      ]),
    );
  }
}

/// Bosses and mini-bosses: defeated or not.
class _Bosses extends StatelessWidget {
  const _Bosses({required this.s});
  final SmState s;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget boss(SmBoss b) {
      final d = s.defeated(b);
      return Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(
          d == null
              ? Icons.help_outline_rounded
              : (d ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded),
          size: 20,
          color: d == true ? Snes.green : Snes.muted,
        ),
        const SizedBox(width: 6),
        Text(b.name,
            style: (b.major ? t.titleSmall : t.bodyMedium)?.copyWith(
              color: d == true ? Snes.text : Snes.muted,
              decoration: d == true ? TextDecoration.lineThrough : null,
            )),
      ]);
    }

    final defeated = smBosses.where((b) => b.major && s.defeated(b) == true).length;
    return _Card(
      title: 'sm_bosses'.tr,
      trailing: Text('$defeated / 4',
          style: t.titleLarge?.copyWith(color: SmPanel.orange, fontWeight: FontWeight.w800)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(spacing: 18, runSpacing: 10, children: [
            for (final b in smBosses.where((b) => b.major)) boss(b),
          ]),
          const SizedBox(height: 12),
          Text('sm_minibosses'.tr, style: t.labelLarge?.copyWith(color: Snes.muted)),
          const SizedBox(height: 6),
          Wrap(spacing: 18, runSpacing: 8, children: [
            for (final b in smBosses.where((b) => !b.major)) boss(b),
          ]),
        ],
      ),
    );
  }
}

/// Explored tiles of the current area, drawn by DSnes from the explored bits
/// (no game graphics), zoomed to what has been explored, with Samus' tile.
class _MapCard extends StatelessWidget {
  const _MapCard({required this.s, required this.map});
  final SmState s;
  final SmMap map;

  static const room = Color(0xFFC8407E);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget body;
    if (!map.known) {
      body = SizedBox(
        height: 120,
        child: Center(child: Text('?', style: t.headlineMedium?.copyWith(color: Snes.muted))),
      );
    } else {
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
        x1 = 19;
        y1 = 11;
      }
      // Some room around the explored part, at least 20 x 12 tiles.
      const pad = 2;
      x0 -= pad;
      y0 -= pad;
      x1 += pad;
      y1 += pad;
      while (x1 - x0 + 1 < 20) {
        x0--;
        x1++;
      }
      while (y1 - y0 + 1 < 12) {
        y0--;
        y1++;
      }
      final cols = x1 - x0 + 1, rows = y1 - y0 + 1;
      body = LayoutBuilder(builder: (context, c) {
        final tile = (c.maxWidth / cols).clamp(4.0, 28.0);
        final h = (tile * rows).clamp(0.0, 360.0);
        final size = (h / rows) < tile ? h / rows : tile;
        return Center(
          child: SizedBox(
            width: size * cols,
            height: size * rows,
            child: CustomPaint(
              painter: _MapPainter(
                map: map,
                x0: x0,
                y0: y0,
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
    return _Card(
      title: 'sm_map'.tr,
      trailing: Text(s.area ?? '?', style: t.titleMedium?.copyWith(color: Snes.muted)),
      child: body,
    );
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
    final dot = Paint()..color = grid.withValues(alpha: 0.5);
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
          canvas.drawCircle(rect.center, (tile / 14).clamp(0.6, 1.6), dot);
        }
      }
    }
    final s = samus;
    if (s != null) {
      final c = s.$1 - x0, r = s.$2 - y0;
      if (c >= 0 && c < cols && r >= 0 && r < rows) {
        final rect = Rect.fromLTWH(c * tile, r * tile, tile, tile);
        canvas.drawCircle(rect.center, tile * 0.32, Paint()..color = marker);
        canvas.drawCircle(
          rect.center,
          tile * 0.32,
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
