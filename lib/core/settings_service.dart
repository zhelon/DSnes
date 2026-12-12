import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../i18n/app_translations.dart';
import '../ui/app_theme.dart';
import 'app_config.dart';
import 'display_bridge.dart';
import 'secret_store.dart';

/// Owns the persisted [AppConfig] (top engine only).
///
/// Plain settings go to get_storage; the RetroAchievements web API key goes
/// to [SecretStore] (Android Keystore) and is merged back in memory by
/// [loadSecrets].
class SettingsService extends GetxService {
  SettingsService({this.secrets = const SecretStore()});

  static const _key = 'config';

  final SecretStore secrets;
  final _box = GetStorage();
  String? _legacyKey;
  late final Rx<AppConfig> config;

  @override
  void onInit() {
    super.onInit();
    final saved = _box.read<String>(_key);
    if (saved == null) {
      // First run: follow the system language when it is one of ours.
      final tag = AppLocales.tagOf(AppLocales.resolve(Get.deviceLocale));
      config = AppConfig(localeTag: tag).obs;
    } else {
      final c = AppConfig.decode(saved);
      // Versions before the Keystore kept the key in get_storage.
      _legacyKey = c.raApiKey;
      config = c
          .copyWith(localeTag: AppLocales.tagOf(AppLocales.fromTag(c.localeTag)))
          .obs;
    }
  }

  /// Reads the encrypted key (moving an old plain-text one first). Call once
  /// at start-up, before the bottom screen is shown.
  Future<void> loadSecrets() async {
    final legacy = _legacyKey;
    _legacyKey = null;
    if (legacy != null && legacy.isNotEmpty) {
      if (await secrets.write(SecretStore.raApiKey, legacy)) {
        await _box.write(_key, config.value.encodeForStorage());
      }
      return;
    }
    final key = await secrets.read(SecretStore.raApiKey);
    final c = config.value;
    config.value = c.withRetroAchievements(c.raUser, key);
  }

  Future<void> update(AppConfig next) async {
    final localeChanged = next.localeTag != config.value.localeTag;
    final themeChanged = next.lightTheme != config.value.lightTheme;
    final keyChanged = next.raApiKey != config.value.raApiKey;
    config.value = next;
    if (keyChanged) await secrets.write(SecretStore.raApiKey, next.raApiKey);
    await _box.write(_key, next.encodeForStorage());
    if (localeChanged) {
      await Get.updateLocale(AppLocales.fromTag(next.localeTag));
    }
    if (themeChanged) applyTheme(next.lightTheme);
    final display = Get.find<DisplayBridge>();
    await display.setPanelDisplay(next.panelDisplayId);
    await display.sendConfig(next);
  }
}

/// Switches the app between the dark and light colours and rebuilds it
/// (widgets read [Snes] colours directly).
void applyTheme(bool light, {bool amoled = false}) {
  Snes.light = light;
  final t = Snes.theme();
  Get.changeTheme(amoled && !light ? t.copyWith(scaffoldBackgroundColor: Colors.black) : t);
  Get.forceAppUpdate();
}
