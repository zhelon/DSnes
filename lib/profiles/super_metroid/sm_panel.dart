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
