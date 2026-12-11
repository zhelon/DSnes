import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/app_config.dart';
import 'cover_service.dart';
import 'game_entry.dart';
import 'library_controller.dart';

/// Main screen: grid of games with box art, search, and a settings button.
class LibraryPage extends GetView<LibraryController> {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('app_title'.tr),
        actions: [
          Obx(() => controller.hasFolder
              ? IconButton(
                  tooltip: 'rescan'.tr,
                  onPressed: controller.loading.value ? null : controller.rescan,
                  icon: const Icon(Icons.refresh),
                )
              : const SizedBox.shrink()),
          IconButton(
            tooltip: 'settings'.tr,
            onPressed: () => Get.toNamed('/settings'),
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: Obx(() => controller.hasFolder ? const _Library() : const _EmptyState()),
    );
  }
}

class _EmptyState extends GetView<LibraryController> {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.folder_open, size: 72, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text('library_empty_title'.tr, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text('library_empty_desc'.tr, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: controller.pickFolder,
              icon: const Icon(Icons.folder),
              label: Text('choose_folder'.tr),
            ),
          ],
        ),
      ),
    );
  }
}

class _Library extends GetView<LibraryController> {
  const _Library();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Obx(() => TextField(
                controller: controller.searchCtrl,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'search_games'.tr,
                  border: const OutlineInputBorder(),
                  suffixIcon: controller.query.value.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'clear'.tr,
                          onPressed: controller.searchCtrl.clear,
                          icon: const Icon(Icons.close),
                        ),
                ),
              )),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Obx(() => Row(children: [
                FilterChip(
                  avatar: const Icon(Icons.check_circle, color: Colors.greenAccent),
                  label: Text('only_compatible'.tr),
                  selected: controller.onlyCompatible.value,
                  onSelected: (v) => controller.onlyCompatible.value = v,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'games_count'.trParams({
                      'shown': '${controller.visible.length}',
                      'total': '${controller.games.length}',
                      'compatible': '${controller.compatibleCount}',
                    }),
                    style: theme.textTheme.bodySmall,
                    textAlign: TextAlign.end,
                  ),
                ),
              ])),
        ),
        Obx(() => controller.config.romFolderPath == null
            ? _Banner(text: 'folder_no_path'.tr)
            : const SizedBox.shrink()),
        Obx(() => controller.error.value == null
            ? const SizedBox.shrink()
            : _Banner(text: controller.error.value!.tr)),
        const Expanded(child: _Grid()),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.orange.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(text),
      );
}

class _Grid extends GetView<LibraryController> {
  const _Grid();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.loading.value && controller.games.isEmpty) {
        return const Center(child: CircularProgressIndicator());
      }
      final games = controller.visible;
      if (games.isEmpty) {
        return Center(
          child: Text(controller.games.isEmpty
              ? 'no_games_found'.tr
              : 'no_search_results'.tr),
        );
      }
      final download = controller.config.downloadCovers;
      final launching = controller.launching.value;
      return RefreshIndicator(
        onRefresh: controller.rescan,
        child: GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 220,
            childAspectRatio: 0.95,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: games.length,
          itemBuilder: (_, i) => _GameTile(
            game: games[i],
            download: download,
            launching: launching == games[i].uri,
          ),
        ),
      );
    });
  }
}

class _GameTile extends GetView<LibraryController> {
  const _GameTile({
    required this.game,
    required this.download,
    required this.launching,
  });

  final GameEntry game;
  final bool download;
  final bool launching;

  Future<void> _launch() async {
    final err = await controller.launch(game);
    if (err != null) {
      Get.snackbar('launch_error_title'.tr, err.tr,
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  void _showDetails(BuildContext context) {
    Get.bottomSheet(_GameSheet(game: game),
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
        isScrollControlled: true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: launching ? null : _launch,
        onLongPress: () => _showDetails(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(
                    color: Colors.black26,
                    child: _Cover(game: game, download: download),
                  ),
                  if (game.isZip)
                    Positioned(
                      left: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text('ZIP', style: TextStyle(fontSize: 11)),
                      ),
                    ),
                  if (game.hasMods)
                    Positioned(
                      left: 6,
                      bottom: 6,
                      child: Row(children: [
                        if (game.patches.isNotEmpty) const _Tag('PATCH', Colors.purple),
                        if (game.msu1)
                          _Tag('MSU-1', game.msu1NeedsUnzip ? Colors.orange : Colors.teal),
                      ]),
                    ),
                  if (game.isCompatible)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Tooltip(
                        message: 'compatible_with'
                            .trParams({'name': game.profileTitle ?? ''}),
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(blurRadius: 4, color: Colors.black54)],
                          ),
                          padding: const EdgeInsets.all(4),
                          child: const Icon(Icons.check, size: 22, color: Colors.white),
                        ),
                      ),
                    ),
                  if (launching)
                    const ColoredBox(
                      color: Colors.black54,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                game.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Box art, or a placeholder while loading / when there is none.
class _Cover extends StatelessWidget {
  const _Cover({required this.game, required this.download});

  final GameEntry game;
  final bool download;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: Get.find<CoverService>().cover(game, download: download),
      builder: (_, snap) {
        final bytes = snap.data;
        if (bytes != null) {
          return Image.memory(bytes,
              fit: BoxFit.contain,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => const _Placeholder());
        }
        return const _Placeholder();
      },
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) => const Center(
        child: Icon(Icons.videogame_asset, size: 56, color: Colors.white24),
      );
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, this.color);
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(right: 4),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(text,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
      );
}

/// Long-press sheet: file details, mods, and the core for this game.
class _GameSheet extends GetView<LibraryController> {
  const _GameSheet({required this.game});
  final GameEntry game;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final defaultCore = controller.config.core;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(game.title, style: t.titleLarge),
            const SizedBox(height: 4),
            Text(game.innerName == null
                ? game.fileName
                : '${game.fileName} → ${game.innerName}',
                style: t.bodySmall),
            const SizedBox(height: 12),
            Text(game.isCompatible
                ? 'compatible_with'.trParams({'name': game.profileTitle ?? ''})
                : 'not_compatible'.tr),
            if (game.patches.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('mod_patch'.trParams({'files': game.patches.map((e) => '.$e').join(', ')})),
            ],
            if (game.msu1) ...[
              const SizedBox(height: 8),
              Text('mod_msu1'.tr),
              if (game.msu1NeedsUnzip)
                Text('mod_msu1_zip'.tr, style: const TextStyle(color: Colors.orangeAccent)),
            ],
            const SizedBox(height: 16),
            Text('game_core'.tr, style: t.titleSmall),
            Obx(() {
              final own = controller.coreOverrides[game.uri];
              return DropdownButton<String?>(
                isExpanded: true,
                value: own,
                onChanged: (v) => controller.setCore(game, v),
                items: [
                  DropdownMenuItem(
                      value: null,
                      child: Text('core_default'.trParams({'core': defaultCore}))),
                  for (final core in AppConfig.knownCores)
                    DropdownMenuItem(value: core, child: Text(core)),
                ],
              );
            }),
            Text('game_core_help'.tr, style: t.bodySmall),
          ],
        ),
      ),
    );
  }
}
