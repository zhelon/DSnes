import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../ui/app_theme.dart';
import 'cheats.dart';
import 'game_entry.dart';
import 'library_bridge.dart';

/// Where a game's cheat list is read from and saved to (`CheatStore.kt`
/// through the library channel; replaced in tests).
class CheatsStorage {
  const CheatsStorage();

  Future<String?> read(String game) => const LibraryBridge().readCheats(game);
  Future<bool> write(String game, String json) => const LibraryBridge().writeCheats(game, json);
  Future<String?> pickFile() => const LibraryBridge().pickTextFile();
}

/// Cheats of one game for the built-in emulator: add, edit, delete, switch
/// on or off, and import a RetroArch .cht file.
class CheatsController extends GetxController {
  CheatsController(this.game, {this.storage = const CheatsStorage()});

  final GameEntry game;
  final CheatsStorage storage;
  final cheats = <Cheat>[].obs;
  final loaded = false.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    cheats.assignAll(CheatList.decode(await storage.read(game.saveName)));
    loaded.value = true;
  }

  Future<void> _save() => storage.write(game.saveName, CheatList.encode(cheats));

  Future<void> toggle(int index, bool enabled) async {
    cheats[index] = cheats[index].copyWith(enabled: enabled);
    await _save();
  }

  /// Adds a cheat ([index] null) or replaces one. The code must already be
  /// normalized.
  Future<void> put(int? index, Cheat cheat) async {
    if (index == null) {
      cheats.add(cheat);
    } else {
      cheats[index] = cheat;
    }
    await _save();
  }

  Future<Cheat> removeAt(int index) async {
    final c = cheats.removeAt(index);
    await _save();
    return c;
  }

  Future<void> insert(int index, Cheat cheat) async {
    cheats.insert(index.clamp(0, cheats.length), cheat);
    await _save();
  }

  /// Adds the cheats of [text] (a .cht file) not already in the list.
  /// Returns (added, skipped), or null when the file has no cheats at all.
  Future<(int, int)?> importCht(String text) async {
    final result = ChtFile.parse(text);
    if (result.cheats.isEmpty && result.skipped == 0) return null;
    final known = cheats.map((c) => c.code).toSet();
    final fresh = [for (final c in result.cheats) if (known.add(c.code)) c];
    cheats.addAll(fresh);
    await _save();
    return (fresh.length, result.skipped);
  }

  Future<void> pickAndImport() async {
    final text = await storage.pickFile();
    if (text == null) return;
    final r = await importCht(text);
    Get.snackbar(
      'cheats_import'.tr,
      r == null
          ? 'cheats_import_none'.tr
          : 'cheats_import_done'.trParams({'added': '${r.$1}', 'skipped': '${r.$2}'}),
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> edit([int? index]) async {
    final current = index == null ? null : cheats[index];
    final cheat = await Get.dialog<Cheat>(_CheatDialog(current: current));
    if (cheat != null) await put(index, cheat);
  }

  Future<void> delete(int index) async {
    final removed = await removeAt(index);
    Get.snackbar(
      'cheats_deleted'.tr,
      removed.name.isEmpty ? removed.code : removed.name,
      snackPosition: SnackPosition.BOTTOM,
      mainButton: TextButton(
        onPressed: () {
          insert(index, removed);
          Get.closeCurrentSnackbar();
        },
        child: Text('cheats_undo'.tr),
      ),
    );
  }
}

class CheatsBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(CheatsController(Get.arguments as GameEntry));
  }
}

class CheatsPage extends GetView<CheatsController> {
  const CheatsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text('cheats_title'.tr)),
      body: Obx(() {
        if (!controller.loaded.value) return const SizedBox.shrink();
        final list = controller.cheats;
        return ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          children: [
            Text(controller.game.title, style: t.titleMedium),
            const SizedBox(height: 4),
            Text('cheats_help'.tr, style: t.bodySmall?.copyWith(color: Snes.muted)),
            const SizedBox(height: 12),
            // Under the help text, not in the app bar: room for both on a phone.
            Wrap(spacing: 12, runSpacing: 8, children: [
              FilledButton.icon(
                autofocus: true,
                onPressed: controller.edit,
                icon: const Icon(Icons.add),
                label: Text('cheats_add'.tr),
              ),
              OutlinedButton.icon(
                onPressed: controller.pickAndImport,
                icon: const Icon(Icons.file_open_outlined),
                label: Text('cheats_import'.tr),
              ),
            ]),
            const SizedBox(height: 16),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Text('cheats_empty'.tr,
                    textAlign: TextAlign.center, style: t.bodyLarge?.copyWith(color: Snes.muted)),
              ),
            for (var i = 0; i < list.length; i++)
              Card(
                color: Snes.surface,
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  onTap: () => controller.edit(i),
                  leading: Switch(
                    value: list[i].enabled,
                    onChanged: (v) => controller.toggle(i, v),
                  ),
                  title: Text(list[i].name.isEmpty ? list[i].code : list[i].name),
                  subtitle: list[i].name.isEmpty
                      ? null
                      : Text(list[i].code,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall?.copyWith(color: Snes.muted)),
                  trailing: IconButton(
                    tooltip: 'cheats_delete'.tr,
                    onPressed: () => controller.delete(i),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ),
              ),
          ],
        );
      }),
    );
  }
}

/// Name and code of a new or edited cheat. Returns the cheat with its code
/// normalized, or null when cancelled.
class _CheatDialog extends StatelessWidget {
  _CheatDialog({this.current})
      : name = TextEditingController(text: current?.name ?? ''),
        code = TextEditingController(text: current?.code ?? '');

  final Cheat? current;
  final TextEditingController name;
  final TextEditingController code;
  final error = RxnString();

  void _save() {
    final normalized = CheatCode.normalize(code.text);
    if (normalized == null) {
      error.value = 'cheats_code_invalid'.tr;
      return;
    }
    Get.back(
      result: Cheat(
        name: name.text.trim(),
        code: normalized,
        enabled: current?.enabled ?? true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(current == null ? 'cheats_add'.tr : 'cheats_edit'.tr),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: 'cheats_name'.tr),
            ),
            const SizedBox(height: 12),
            Obx(() => TextField(
                  controller: code,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.characters,
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: (_) => error.value = null,
                  decoration: InputDecoration(
                    labelText: 'cheats_code'.tr,
                    helperText: 'cheats_code_help'.tr,
                    helperMaxLines: 3,
                    errorText: error.value,
                    errorMaxLines: 3,
                  ),
                )),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Get.back(), child: Text('cancel'.tr)),
        FilledButton(onPressed: _save, child: Text('save'.tr)),
      ],
    );
  }
}
