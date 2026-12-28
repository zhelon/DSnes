import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../library/cheats.dart';
import '../core/memory/retroarch_protocol.dart';
import '../profiles/profile_engine.dart';
import '../ui/app_theme.dart';
import 'achievements_controller.dart';

/// The tab the bottom screen shows, from the one the player chose and what
/// the running game has. Without cheats it is as before: the achievements
/// take the place of a game with no panel.
BottomTab effectiveTab(
  BottomTab chosen, {
  required bool hasProfile,
  required bool raEnabled,
  required bool hasCheats,
}) {
  if (chosen == BottomTab.achievements && raEnabled) return BottomTab.achievements;
  if (chosen == BottomTab.cheats && hasCheats) return BottomTab.cheats;
  if (!hasProfile && raEnabled && !hasCheats) return BottomTab.achievements;
  return BottomTab.panel;
}

/// The tabs to offer; empty when there is nothing to choose.
List<BottomTab> tabSegments({
  required bool hasProfile,
  required bool raEnabled,
  required bool hasCheats,
}) {
  if (!hasCheats) {
    return raEnabled && hasProfile ? const [BottomTab.panel, BottomTab.achievements] : const [];
  }
  return [BottomTab.panel, if (raEnabled) BottomTab.achievements, BottomTab.cheats];
}

/// Cheats of the game running in the built-in emulator, switched on or off
/// from the bottom screen. The list is edited in the library (CheatsPage);
/// RetroArch has its own cheat menu, so nothing shows for it.
class BottomCheatsController extends GetxController {
  BottomCheatsController(this.status, {MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('com.sebappz.dsnes/emu');

  /// The core's status ([ProfileEngine.status]): the list is read again when the game changes.
  final Rx<CoreStatus> status;
  final MethodChannel _channel;
  final cheats = <Cheat>[].obs;
  String? _game;

  bool get available => cheats.isNotEmpty;

  @override
  void onInit() {
    super.onInit();
    ever(status, (CoreStatus s) {
      if (s.gameName == _game) return;
      _game = s.gameName;
      reload();
    });
    reload();
  }

  Future<void> reload() async {
    try {
      cheats.assignAll(CheatList.decode(await _channel.invokeMethod<String>('cheats')));
    } on PlatformException {
      cheats.clear();
    } on MissingPluginException {
      cheats.clear();
    }
  }

  Future<void> toggle(int index, bool enabled) async {
    if (index < 0 || index >= cheats.length) return;
    cheats[index] = cheats[index].copyWith(enabled: enabled);
    bool ok;
    try {
      ok = await _channel.invokeMethod<bool>(
              'setCheatEnabled', {'index': index, 'enabled': enabled}) ??
          false;
    } on PlatformException {
      ok = false;
    } on MissingPluginException {
      ok = false;
    }
    if (!ok) await reload();
  }
}

class CheatsView extends GetView<BottomCheatsController> {
  const CheatsView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Obx(() {
      final list = controller.cheats;
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        children: [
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
                    : Text(list[i].code,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall?.copyWith(color: Snes.muted)),
              ),
            ),
          Text('cheats_bottom_help'.tr,
              textAlign: TextAlign.center, style: t.bodySmall?.copyWith(color: Snes.muted)),
        ],
      );
    });
  }
}
