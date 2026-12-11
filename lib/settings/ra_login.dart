import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/retroachievements/ra_models.dart';
import '../ui/app_theme.dart';
import 'settings_controller.dart';

const _raSite = 'https://retroachievements.org';

Future<void> _open(String url) =>
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

/// Connected account: avatar, user, points, profile link, sign out.
class RaAccountCard extends GetView<SettingsController> {
  const RaAccountCard({super.key, required this.profile});
  final RaProfile profile;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pic = profile.userPic;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: Snes.panel(color: Snes.surface, border: Snes.green),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox.square(
              dimension: 72,
              child: pic == null
                  ? const ColoredBox(
                      color: Snes.surfaceHigh,
                      child: Icon(Icons.person_rounded, size: 40, color: Snes.muted))
                  : Image.network(
                      pic.startsWith('http') ? pic : 'https://media.retroachievements.org$pic',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const ColoredBox(
                          color: Snes.surfaceHigh,
                          child: Icon(Icons.person_rounded, size: 40, color: Snes.muted)),
                    ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Flexible(
                    child: Text(profile.user,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 10),
                  InfoTag('ra_connected_tag'.tr, Snes.green),
                ]),
                const SizedBox(height: 6),
                Wrap(spacing: 16, runSpacing: 4, children: [
                  _Points(
                      icon: Icons.emoji_events_rounded,
                      color: Snes.yellow,
                      text: 'ra_points_hardcore'.trParams({'points': '${profile.totalPoints}'})),
                  _Points(
                      icon: Icons.emoji_events_outlined,
                      color: Snes.muted,
                      text: 'ra_points_softcore'.trParams({'points': '${profile.softcorePoints}'})),
                ]),
                const SizedBox(height: 12),
                Wrap(spacing: 10, runSpacing: 8, children: [
                  FilledButton.tonalIcon(
                    onPressed: () => _open('$_raSite/user/${Uri.encodeComponent(profile.user)}'),
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: Text('ra_view_profile'.tr),
                  ),
                  TextButton.icon(
                    onPressed: controller.clearRetroAchievements,
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: Text('ra_remove'.tr),
                  ),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Points extends StatelessWidget {
  const _Points({required this.icon, required this.color, required this.text});
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Text(text, style: Theme.of(context).textTheme.bodyMedium),
      ]);
}

class RaCheckingCard extends StatelessWidget {
  const RaCheckingCard({super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: Snes.panel(color: Snes.surface),
        child: Row(children: [
          const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 3)),
          const SizedBox(width: 16),
          Text('ra_checking'.tr),
        ]),
      );
}

/// Sign-in with user name and Web API key, as numbered steps.
class RaLoginForm extends GetView<SettingsController> {
  const RaLoginForm({super.key});

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text != null && text.isNotEmpty) controller.raKeyCtrl.text = text;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: Snes.panel(color: Snes.surface),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Step(
            n: 1,
            title: 'ra_step_key'.tr,
            child: OutlinedButton.icon(
              onPressed: () => _open('$_raSite/settings'),
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: Text('ra_open_site'.tr),
            ),
          ),
          _Step(
            n: 2,
            title: 'ra_step_fill'.tr,
            child: Column(children: [
              TextField(
                controller: controller.raUserCtrl,
                autocorrect: false,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'ra_username'.tr,
                  prefixIcon: const Icon(Icons.person_rounded),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Obx(() => TextField(
                    controller: controller.raKeyCtrl,
                    autocorrect: false,
                    enableSuggestions: false,
                    obscureText: !controller.raKeyVisible.value,
                    onSubmitted: (_) => controller.saveRetroAchievements(),
                    decoration: InputDecoration(
                      labelText: 'ra_api_key'.tr,
                      helperText: 'ra_api_key_help'.tr,
                      helperMaxLines: 3,
                      prefixIcon: const Icon(Icons.key_rounded),
                      border: const OutlineInputBorder(),
                      suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(
                          tooltip: 'ra_paste'.tr,
                          onPressed: _paste,
                          icon: const Icon(Icons.content_paste_rounded),
                        ),
                        IconButton(
                          tooltip: 'ra_show_key'.tr,
                          onPressed: () => controller.raKeyVisible.toggle(),
                          icon: Icon(controller.raKeyVisible.value
                              ? Icons.visibility_off
                              : Icons.visibility),
                        ),
                      ]),
                    ),
                  )),
            ]),
          ),
          Obx(() {
            final e = controller.raError.value;
            if (e == null) return const SizedBox.shrink();
            return Container(
              margin: const EdgeInsets.only(bottom: 14, left: 44),
              padding: const EdgeInsets.all(12),
              decoration: Snes.panel(color: Snes.red.withValues(alpha: 0.12), border: Snes.red),
              child: Row(children: [
                const Icon(Icons.error_outline_rounded, color: Snes.red),
                const SizedBox(width: 10),
                Expanded(child: Text(e.tr, style: t.bodyMedium)),
              ]),
            );
          }),
          Padding(
            padding: const EdgeInsets.only(left: 44),
            child: FilledButton.icon(
              onPressed: controller.saveRetroAchievements,
              icon: const Icon(Icons.login_rounded),
              label: Text('ra_connect'.tr),
            ),
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.n, required this.title, required this.child});
  final int n;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: Snes.purple, shape: BoxShape.circle),
            child: Text('$n', style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 10),
                child: Text(title, style: Theme.of(context).textTheme.bodyMedium),
              ),
              child,
            ]),
          ),
        ]),
      );
}
