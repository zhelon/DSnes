import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../library/library_controller.dart';
import '../profiles/profile_registry.dart';
import '../ui/app_theme.dart';
import 'game_request.dart';
import 'settings_controller.dart';

/// Games with a bottom-screen panel, and whether the user has them.
class SupportedGamesSection extends StatelessWidget {
  const SupportedGamesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final registry = Get.find<ProfileRegistry>();
    final library =
        Get.isRegistered<LibraryController>() ? Get.find<LibraryController>() : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('supported_games_intro'.tr, style: t.bodyMedium?.copyWith(color: Snes.muted)),
        const SizedBox(height: 16),
        for (final p in registry.profiles)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: Snes.panel(color: Snes.surface),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(Icons.star_rounded, color: Snes.green),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.title, style: t.titleMedium),
                        const SizedBox(height: 4),
                        Text('game_desc_${p.id}'.tr,
                            style: t.bodyMedium?.copyWith(color: Snes.muted)),
                      ],
                    ),
                  ),
                  if (library != null)
                    Obx(() {
                      final has = library.games.any((g) => g.profileId == p.id);
                      return has ? InfoTag('in_library'.tr, Snes.green) : const SizedBox.shrink();
                    }),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Opens a prefilled GitHub issue asking for a new game.
class RequestGameSection extends GetView<SettingsController> {
  const RequestGameSection({super.key});

  Future<void> _request(String game) async {
    final ok = await launchUrl(GameRequest.issueUrl(game), mode: LaunchMode.externalApplication);
    if (!ok) {
      Get.snackbar('request_game'.tr, 'request_open_failed'.tr,
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final library =
        Get.isRegistered<LibraryController>() ? Get.find<LibraryController>() : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('request_intro'.tr, style: t.bodyMedium?.copyWith(color: Snes.muted)),
        const SizedBox(height: 20),
        Text('request_other'.tr, style: t.titleMedium),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: TextField(
              controller: controller.requestCtrl,
              textInputAction: TextInputAction.send,
              onSubmitted: _request,
              decoration: InputDecoration(
                hintText: 'request_hint'.tr,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: () => _request(controller.requestCtrl.text),
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            label: Text('request_button'.tr),
          ),
        ]),
        if (library != null) ...[
          const SizedBox(height: 28),
          Text('request_from_library'.tr, style: t.titleMedium),
          const SizedBox(height: 10),
          Obx(() {
            final games = library.games.where((g) => !g.isCompatible).toList()
              ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
            if (games.isEmpty) {
              return Text('request_none'.tr, style: t.bodyMedium?.copyWith(color: Snes.muted));
            }
            return Column(children: [
              for (final g in games)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Material(
                    color: Snes.surface,
                    borderRadius: BorderRadius.circular(Snes.radius),
                    child: ListTile(
                      dense: true,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Snes.radius)),
                      title: Text(g.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                      onTap: () => _request(g.title),
                    ),
                  ),
                ),
            ]);
          }),
        ],
      ],
    );
  }
}
