import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../library/cheats.dart';
import '../core/memory/retroarch_protocol.dart';
import '../profiles/profile_engine.dart';
import '../ui/app_theme.dart';
import 'achievements_controller.dart';

/// The tab the bottom screen shows, from the one the player chose and what
/// the running game has. The achievements take the place of a game with no
/// panel unless the cheats were chosen.
BottomTab effectiveTab(
  BottomTab chosen, {
  required bool hasProfile,
  required bool raEnabled,
  required bool hasCheats,
}) {
  final achievements = chosen == BottomTab.achievements && raEnabled;
  if (achievements) return BottomTab.achievements;
  if (chosen == BottomTab.cheats && hasCheats) return BottomTab.cheats;
  if (!hasProfile && raEnabled) return BottomTab.achievements;
  return BottomTab.panel;
}

/// The tabs to offer; empty when there is nothing to choose. [hasCheats]
/// means the built-in emulator runs the game, so codes can be added.
List<BottomTab> tabSegments({
  required bool hasProfile,
  required bool raEnabled,
  required bool hasCheats,
}) {
  if (!hasCheats) {
    return raEnabled && hasProfile
        ? const [BottomTab.panel, BottomTab.achievements]
        : const [];
  }
  return [
    BottomTab.panel,
    if (raEnabled) BottomTab.achievements,
    BottomTab.cheats,
  ];
}

/// Cheats of the game running in the built-in emulator: switched on or off
/// from the bottom screen, and new codes typed there with [CheatKeypad] (the
/// bottom window never takes the system keyboard). Names are edited in the
/// library (CheatsPage); RetroArch has its own cheat menu, so nothing shows for it.
class BottomCheatsController extends GetxController {
  BottomCheatsController(this.status, {MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('com.sebappz.dsnes/emu');

  /// Keys of the code keypad, in rows; [backspaceKey] deletes.
  static const keys = [
    ['0', '1', '2', '3', '4'],
    ['5', '6', '7', '8', '9'],
    ['A', 'B', 'C', 'D', 'E'],
    ['F', '-', '=', '+', backspaceKey],
  ];
  static const backspaceKey = '<';
  static const maxLength = 64;

  /// The core's status ([ProfileEngine.status]): the list is read again when the game changes.
  final Rx<CoreStatus> status;
  final MethodChannel _channel;
  final cheats = <Cheat>[].obs;

  /// The built-in emulator is running a game, so codes can be added.
  final running = false.obs;

  /// The keypad is open, with the code typed so far.
  final typing = false.obs;
  final entry = ''.obs;
  final invalid = false.obs;
  String? _game;

  bool get available => running.value;

  @override
  void onInit() {
    super.onInit();
    ever(status, (CoreStatus s) {
      if (s.gameName == _game) return;
      _game = s.gameName;
      cancelTyping();
      reload();
    });
    reload();
  }

  Future<void> reload() async {
    String? json;
    try {
      json = await _channel.invokeMethod<String>('cheats');
    } on PlatformException {
      json = null;
    } on MissingPluginException {
      json = null;
    }
    running.value = json != null;
    cheats.assignAll(CheatList.decode(json));
  }

  Future<void> toggle(int index, bool enabled) async {
    if (index < 0 || index >= cheats.length) return;
    cheats[index] = cheats[index].copyWith(enabled: enabled);
    bool ok;
    try {
      ok =
          await _channel.invokeMethod<bool>('setCheatEnabled', {
            'index': index,
            'enabled': enabled,
          }) ??
          false;
    } on PlatformException {
      ok = false;
    } on MissingPluginException {
      ok = false;
    }
    if (!ok) await reload();
  }

  void startTyping() {
    entry.value = '';
    invalid.value = false;
    typing.value = true;
  }

  void cancelTyping() {
    typing.value = false;
    entry.value = '';
    invalid.value = false;
  }

  void press(String key) {
    invalid.value = false;
    if (key == backspaceKey) {
      final e = entry.value;
      if (e.isNotEmpty) entry.value = e.substring(0, e.length - 1);
      return;
    }
    if (entry.value.length >= maxLength) return;
    entry.value += key;
  }

  /// Saves the typed code, switched on; false (and [invalid]) when it is not a code.
  Future<bool> save() async {
    final code = CheatCode.normalize(entry.value);
    if (code == null) {
      invalid.value = true;
      return false;
    }
    final name = 'cheats_default_name'.trParams({'n': '${cheats.length + 1}'});
    bool ok;
    try {
      ok =
          await _channel.invokeMethod<bool>('addCheat', {
            'name': name,
            'code': code,
          }) ??
          false;
    } on PlatformException {
      ok = false;
    } on MissingPluginException {
      ok = false;
    }
    if (ok) cancelTyping();
    await reload();
    return ok;
  }
}

class CheatsView extends GetView<BottomCheatsController> {
  const CheatsView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Obx(() {
      if (controller.typing.value) return const CheatKeypad();
      final list = controller.cheats;
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonalIcon(
              onPressed: controller.startTyping,
              icon: const Icon(Icons.add),
              label: Text('cheats_add_code'.tr),
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < list.length; i++)
            Card(
              color: Snes.surface,
              margin: const EdgeInsets.only(bottom: 8),
              child: SwitchListTile(
                value: list[i].enabled,
                onChanged: (v) => controller.toggle(i, v),
                title: Text(
                  list[i].name.isEmpty ? list[i].code : list[i].name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: list[i].name.isEmpty
                    ? null
                    : Text(
                        list[i].code,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall?.copyWith(color: Snes.muted),
                      ),
              ),
            ),
          Text(
            'cheats_bottom_help'.tr,
            textAlign: TextAlign.center,
            style: t.bodySmall?.copyWith(color: Snes.muted),
          ),
        ],
      );
    });
  }
}

/// Keypad for typing a code on the bottom screen: hex digits and the
/// separators of Game Genie, address=value and joined codes.
class CheatKeypad extends GetView<BottomCheatsController> {
  const CheatKeypad({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Obx(() {
            final bad = controller.invalid.value;
            final text = controller.entry.value;
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Snes.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: bad ? scheme.error : scheme.outline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    text.isEmpty ? ' ' : text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.ltr,
                    style: t.titleMedium?.copyWith(
                      fontFamily: 'monospace',
                      letterSpacing: 1.5,
                    ),
                  ),
                  Text(
                    bad ? 'cheats_code_invalid'.tr : 'cheats_keypad_hint'.tr,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodySmall?.copyWith(
                      color: bad ? scheme.error : Snes.muted,
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
          Expanded(
            child: Column(
              children: [
                for (final row in BottomCheatsController.keys)
                  Expanded(
                    child: Row(
                      children: [
                        for (final k in row)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(3),
                              child: SizedBox.expand(
                                child: k == BottomCheatsController.backspaceKey
                                    ? FilledButton.tonal(
                                        onPressed: () => controller.press(k),
                                        style: _keyStyle,
                                        child: Icon(
                                          Icons.backspace_outlined,
                                          semanticLabel: 'cheats_backspace'.tr,
                                        ),
                                      )
                                    : OutlinedButton(
                                        onPressed: () => controller.press(k),
                                        style: _keyStyle,
                                        child: Text(k, style: t.titleLarge),
                                      ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: controller.cancelTyping,
                  child: Text('cancel'.tr),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: controller.save,
                  child: Text('save'.tr),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static final _keyStyle = ButtonStyle(
    padding: WidgetStateProperty.all(EdgeInsets.zero),
    minimumSize: WidgetStateProperty.all(const Size(0, 0)),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    shape: WidgetStateProperty.all(
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );
}
