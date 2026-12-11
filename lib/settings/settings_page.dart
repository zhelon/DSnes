import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/app_config.dart';
import '../core/status_text.dart';
import '../i18n/app_translations.dart';
import 'settings_controller.dart';

class SettingsPage extends GetView<SettingsController> {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('settings'.tr)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1400),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 16,
              runSpacing: 16,
              children: const [
                _Section(titleKey: 'library', child: _LibrarySettings()),
                _Section(titleKey: 'retroarch', child: _RetroArchSettings()),
                _Section(titleKey: 'retroachievements', child: _RetroAchievementsSettings()),
                _Section(titleKey: 'graphics', child: _GraphicsGuide()),
                _Section(titleKey: 'connection', child: _ConnectionStatus()),
                _Section(titleKey: 'bottom_screen', child: _BottomScreenCard()),
                _Section(titleKey: 'general', child: _SettingsForm()),
                _Section(titleKey: 'dev_viewer', child: _DevSettings()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.titleKey, required this.child});

  final String titleKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 640,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titleKey.tr, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _ConnectionStatus extends GetView<SettingsController> {
  const _ConnectionStatus();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final v = controller.version.value;
      final s = controller.status.value;
      final ok = v != null;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(ok ? Icons.link : Icons.link_off,
                color: ok ? Colors.greenAccent : Colors.redAccent),
            const SizedBox(width: 8),
            Expanded(child: Text(connectionLabel(version: v, status: s))),
          ]),
          const SizedBox(height: 8),
          if (ok) ...[
            Text('retroarch_version'.trParams({'version': v})),
            if (s.hasContent) ...[
              Text('game_name'.trParams({'name': s.gameName ?? 'unknown'.tr})),
              Text('system_name'.trParams({'name': s.system ?? 'unknown'.tr})),
              Text('crc32_value'
                  .trParams({'crc': s.crc32Hex ?? 'not_reported'.tr})),
            ],
          ] else
            Text('connection_help'.tr,
                style: Theme.of(context).textTheme.bodySmall),
        ],
      );
    });
  }
}

class _BottomScreenCard extends GetView<SettingsController> {
  const _BottomScreenCard();

  @override
  Widget build(BuildContext context) {
    final d = controller.display;
    return Obx(() {
      final mode = controller.settings.config.value.displayMode;
      final needsPermission =
          mode == DisplayMode.service && !d.canDrawOverlays.value;
      final secondary = d.displays.where((x) => !x.isDefault).toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(d.bottomShowing.value ? 'bottom_visible'.tr : 'bottom_hidden'.tr),
          const SizedBox(height: 8),
          if (secondary.isEmpty)
            Text('no_secondary_display'.tr,
                style: const TextStyle(color: Colors.orangeAccent))
          else
            for (final x in secondary)
              Text('display_info'.trParams({
                'name': x.name,
                'width': '${x.width}',
                'height': '${x.height}',
                'rate': x.refreshRate.toStringAsFixed(0),
              })),
          const SizedBox(height: 12),
          Text('display_mode'.tr, style: Theme.of(context).textTheme.labelLarge),
          RadioGroup<DisplayMode>(
            groupValue: mode,
            onChanged: (m) => m == null ? null : controller.setDisplayMode(m),
            child: Column(children: [
              RadioListTile<DisplayMode>(
                value: DisplayMode.service,
                title: Text('mode_service'.tr),
                subtitle: Text('mode_service_desc'.tr),
              ),
              RadioListTile<DisplayMode>(
                value: DisplayMode.activity,
                title: Text('mode_activity'.tr),
                subtitle: Text('mode_activity_desc'.tr),
              ),
            ]),
          ),
          if (needsPermission) ...[
            Text('overlay_permission_needed'.tr,
                style: const TextStyle(color: Colors.orangeAccent)),
            TextButton(
              onPressed: d.requestOverlayPermission,
              child: Text('grant_permission'.tr),
            ),
          ],
          if (d.lastError.value != null)
            Text('bottom_error'.trParams({'error': d.lastError.value!.tr}),
                style: const TextStyle(color: Colors.redAccent)),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: needsPermission ? null : controller.toggleBottom,
            icon: Icon(d.bottomShowing.value
                ? Icons.visibility_off
                : Icons.visibility),
            label: Text(
                d.bottomShowing.value ? 'hide_bottom'.tr : 'show_bottom'.tr),
          ),
        ],
      );
    });
  }
}

class _SettingsForm extends GetView<SettingsController> {
  const _SettingsForm();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final c = controller.settings.config.value;
      final err = controller.formError.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              flex: 3,
              child: TextField(
                controller: controller.hostCtrl,
                decoration: InputDecoration(labelText: 'host'.tr),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: controller.portCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: 'port'.tr),
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.tonal(
                onPressed: controller.saveConnection, child: Text('save'.tr)),
          ]),
          if (err != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(err.tr, style: const TextStyle(color: Colors.redAccent)),
            ),
          const SizedBox(height: 16),
          Text('poll_rate'.trParams({'hz': '${c.pollHz}'})),
          Slider(
            min: AppConfig.minPollHz.toDouble(),
            max: AppConfig.maxPollHz.toDouble(),
            divisions: AppConfig.maxPollHz - AppConfig.minPollHz,
            value: c.pollHz.toDouble(),
            label: '${c.pollHz}',
            onChanged: controller.setPollHz,
          ),
          const SizedBox(height: 8),
          Row(children: [
            Text('language'.tr),
            const SizedBox(width: 16),
            DropdownButton<String>(
              value: c.localeTag,
              onChanged: (v) => v == null ? null : controller.setLocale(v),
              items: [
                for (final l in AppLocales.supported)
                  DropdownMenuItem(
                    value: AppLocales.tagOf(l),
                    child: Text(AppLocales.nameKeys[AppLocales.tagOf(l)]!.tr),
                  ),
              ],
            ),
          ]),
        ],
      );
    });
  }
}

class _DevSettings extends GetView<SettingsController> {
  const _DevSettings();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final c = controller.settings.config.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: c.devMode,
            onChanged: controller.setDevMode,
            title: Text('dev_mode'.tr),
            subtitle: Text('dev_mode_desc'.tr),
          ),
          Row(children: [
            Expanded(
              child: TextField(
                controller: controller.hexStartCtrl,
                decoration: InputDecoration(
                    labelText: 'hex_start'.tr, prefixText: '\$'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: controller.hexLengthCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: 'hex_length'.tr),
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.tonal(
                onPressed: controller.saveHexRange, child: Text('save'.tr)),
          ]),
        ],
      );
    });
  }
}

class _LibrarySettings extends GetView<SettingsController> {
  const _LibrarySettings();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final c = controller.settings.config.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(c.romTreeUri == null
              ? 'no_folder'.tr
              : 'rom_folder'.trParams({
                  'path': c.romFolderPath ?? c.romFolderLabel ?? c.romTreeUri!,
                })),
          if (c.romTreeUri != null && c.romFolderPath == null)
            Text('folder_no_path'.tr,
                style: const TextStyle(color: Colors.orangeAccent)),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            onPressed: controller.pickRomFolder,
            icon: const Icon(Icons.folder),
            label: Text(c.romTreeUri == null ? 'choose_folder'.tr : 'change_folder'.tr),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: c.downloadCovers,
            onChanged: controller.setDownloadCovers,
            title: Text('download_covers'.tr),
            subtitle: Text('download_covers_desc'.tr),
          ),
        ],
      );
    });
  }
}

class _RetroArchSettings extends GetView<SettingsController> {
  const _RetroArchSettings();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final c = controller.settings.config.value;
      final installs = controller.retroArchInstalls;
      final selected = installs.any((i) => i.package == c.retroarchPackage)
          ? c.retroarchPackage
          : (installs.isEmpty ? null : installs.first.package);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (installs.isEmpty)
            Text('retroarch_not_installed'.tr,
                style: const TextStyle(color: Colors.orangeAccent))
          else
            Row(children: [
              Text('retroarch_build'.tr),
              const SizedBox(width: 16),
              DropdownButton<String>(
                value: selected,
                onChanged: (v) => v == null ? null : controller.setRetroArchPackage(v),
                items: [
                  for (final i in installs)
                    DropdownMenuItem(value: i.package, child: Text(i.package)),
                ],
              ),
            ]),
          Row(children: [
            Text('core'.tr),
            const SizedBox(width: 16),
            DropdownButton<String>(
              value: AppConfig.knownCores.contains(c.core) ? c.core : null,
              onChanged: (v) => v == null ? null : controller.setCore(v),
              items: [
                for (final core in AppConfig.knownCores)
                  DropdownMenuItem(value: core, child: Text(core)),
              ],
            ),
          ]),
          Row(children: [
            Expanded(
              child: TextField(
                controller: controller.corePathCtrl,
                decoration: InputDecoration(
                  labelText: 'core_path'.tr,
                  helperText: 'core_path_help'.tr,
                ),
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.tonal(
                onPressed: controller.saveCorePath, child: Text('save'.tr)),
          ]),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: c.autoShowBottom,
            onChanged: controller.setAutoShowBottom,
            title: Text('auto_show_bottom'.tr),
          ),
        ],
      );
    });
  }
}

class _RetroAchievementsSettings extends GetView<SettingsController> {
  const _RetroAchievementsSettings();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('ra_explain'.tr),
        const SizedBox(height: 12),
        TextField(
          controller: controller.raUserCtrl,
          autocorrect: false,
          decoration: InputDecoration(labelText: 'ra_username'.tr),
        ),
        Obx(() => TextField(
              controller: controller.raKeyCtrl,
              autocorrect: false,
              enableSuggestions: false,
              obscureText: !controller.raKeyVisible.value,
              decoration: InputDecoration(
                labelText: 'ra_api_key'.tr,
                helperText: 'ra_api_key_help'.tr,
                helperMaxLines: 3,
                suffixIcon: IconButton(
                  tooltip: 'ra_show_key'.tr,
                  onPressed: () => controller.raKeyVisible.toggle(),
                  icon: Icon(controller.raKeyVisible.value
                      ? Icons.visibility_off
                      : Icons.visibility),
                ),
              ),
            )),
        const SizedBox(height: 12),
        Obx(() => Wrap(spacing: 12, runSpacing: 8, children: [
              FilledButton.tonalIcon(
                onPressed: controller.raChecking.value
                    ? null
                    : controller.saveRetroAchievements,
                icon: const Icon(Icons.verified_user),
                label: Text('ra_save_verify'.tr),
              ),
              if (controller.settings.config.value.hasRetroAchievements)
                TextButton(
                  onPressed: controller.clearRetroAchievements,
                  child: Text('ra_remove'.tr),
                ),
            ])),
        const SizedBox(height: 8),
        Obx(() {
          if (controller.raChecking.value) return Text('ra_checking'.tr);
          final p = controller.raProfile.value;
          if (p != null) {
            return Text(
              'ra_connected'.trParams({'user': p.user, 'points': '${p.totalPoints}'}),
              style: const TextStyle(color: Colors.greenAccent),
            );
          }
          final e = controller.raError.value;
          if (e != null) {
            return Text(e.tr, style: const TextStyle(color: Colors.orangeAccent));
          }
          return const SizedBox.shrink();
        }),
        const SizedBox(height: 12),
        Text('ra_retroarch_steps'.tr, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _GraphicsGuide extends StatelessWidget {
  const _GraphicsGuide();

  static const _tips = [
    ('gfx_shaders_title', 'gfx_shaders_body'),
    ('gfx_integer_title', 'gfx_integer_body'),
    ('gfx_hd_title', 'gfx_hd_body'),
    ('gfx_patches_title', 'gfx_patches_body'),
    ('gfx_msu_title', 'gfx_msu_body'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('gfx_intro'.tr),
        for (final (title, body) in _tips)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 12),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            title: Text(title.tr),
            children: [Text(body.tr)],
          ),
      ],
    );
  }
}
