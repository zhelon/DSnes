import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/status_text.dart';
import '../profiles/profile_engine.dart';
import '../profiles/profile_registry.dart';
import 'achievements_controller.dart';
import 'achievements_view.dart';
import 'dev_page.dart';

/// Bottom screen root: DEV RAM viewer, or the detected game's profile panel.
class BottomPage extends GetView<ProfileEngine> {
  const BottomPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Obx(() {
          final p = controller.profile.value;
          final ra = Get.find<AchievementsController>();
          if (controller.config.value.devMode || (p == null && !ra.enabled)) {
            return const DevPage();
          }
          // Without a DSnes profile, achievements are all there is to show.
          final tab = p == null ? BottomTab.achievements : ra.tab.value;
          final Widget body = tab == BottomTab.achievements
              ? const AchievementsView()
              : ProfileRegistry.buildWidget(p!, Map.of(controller.values)) ??
                  Center(child: Text('no_profile'.tr));
          return Column(children: [
            _StatusStrip(),
            if (ra.enabled && p != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: SegmentedButton<BottomTab>(
                  segments: [
                    ButtonSegment(
                        value: BottomTab.panel,
                        icon: const Icon(Icons.dashboard),
                        label: Text('tab_panel'.tr)),
                    ButtonSegment(
                        value: BottomTab.achievements,
                        icon: const Icon(Icons.emoji_events),
                        label: Text('tab_achievements'.tr)),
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        color: ok ? Colors.white10 : Colors.red.withValues(alpha: 0.3),
        child: Text(
          connectionLabel(
              version: controller.version.value, status: controller.status.value),
          style: Theme.of(context).textTheme.labelMedium,
        ),
      );
    });
  }
}
