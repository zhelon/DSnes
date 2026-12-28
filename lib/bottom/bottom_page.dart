import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/status_text.dart';
import '../profiles/profile_engine.dart';
import '../profiles/profile_registry.dart';
import 'achievements_controller.dart';
import 'achievements_view.dart';
import 'cheats_tab.dart';
import 'dev_page.dart';
import 'now_playing_view.dart';
import '../ui/app_theme.dart';

/// Bottom screen root: DEV RAM viewer; otherwise the box art while the game
/// is in a menu (or nothing is known), and the profile's panel in a level.
class BottomPage extends GetView<ProfileEngine> {
  const BottomPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Obx(() {
          final p = controller.profile.value;
          final ra = Get.find<AchievementsController>();
          if (controller.config.value.devMode) return const DevPage();
          final status = controller.status.value;
          if (!status.hasContent) {
            return Column(children: [
              _StatusStrip(),
              const Expanded(child: NowPlayingView(gameName: null)),
            ]);
          }
          final values = Map.of(controller.values);
          final cover = NowPlayingView(
            gameName: status.gameName,
            subtitle: p == null ? 'no_profile'.tr : null,
          );
          final hasCheats = Get.isRegistered<BottomCheatsController>() &&
              Get.find<BottomCheatsController>().available;
          final tab = effectiveTab(ra.tab.value,
              hasProfile: p != null, raEnabled: ra.enabled, hasCheats: hasCheats);
          final segments =
              tabSegments(hasProfile: p != null, raEnabled: ra.enabled, hasCheats: hasCheats);
          final Widget body;
          if (tab == BottomTab.achievements) {
            body = const AchievementsView();
          } else if (tab == BottomTab.cheats) {
            body = const CheatsView();
          } else if (p == null || (p.scene != null && controller.inLevel() != true)) {
            // Profiles without a scene rule (no sourced "no save loaded"
            // check yet) always show their panel.
            body = cover;
          } else {
            body = ProfileRegistry.buildWidget(p, values) ?? cover;
          }
          return Column(children: [
            _StatusStrip(),
            if (segments.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: SegmentedButton<BottomTab>(
                  segments: [
                    for (final seg in segments)
                      switch (seg) {
                        BottomTab.panel => ButtonSegment(
                            value: BottomTab.panel,
                            icon: const Icon(Icons.dashboard),
                            label: Text('tab_panel'.tr)),
                        BottomTab.achievements => ButtonSegment(
                            value: BottomTab.achievements,
                            icon: const Icon(Icons.emoji_events),
                            label: Text('tab_achievements'.tr)),
                        BottomTab.cheats => ButtonSegment(
                            value: BottomTab.cheats,
                            icon: const Icon(Icons.auto_fix_high),
                            label: Text('tab_cheats'.tr)),
                      },
                  ],
                  selected: {tab},
                  onSelectionChanged: (v) => ra.tab.value = v.first,
                ),
              ),
            Expanded(child: body),
          ]);
        }),
      ),
    );
  }
}

class _StatusStrip extends GetView<ProfileEngine> {
  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final ok = controller.connected;
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Snes.surface,
          border: Border(bottom: BorderSide(color: Snes.edge)),
        ),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: ok ? Snes.green : Snes.red,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                connectionLabel(
                    version: controller.version.value, status: controller.status.value),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: ok ? Snes.muted : Snes.red,
                    ),
              ),
            ),
          ],
        ),
      );
    });
  }
}
