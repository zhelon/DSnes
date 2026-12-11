import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/status_text.dart';
import '../profiles/profile_engine.dart';
import '../profiles/profile_registry.dart';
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
          if (controller.config.value.devMode || p == null) {
            return const DevPage();
          }
          final panel = ProfileRegistry.buildWidget(p, Map.of(controller.values));
          return Column(children: [
            _StatusStrip(),
            Expanded(child: panel ?? Center(child: Text('no_profile'.tr))),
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
