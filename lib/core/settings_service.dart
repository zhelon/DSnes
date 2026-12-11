import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../i18n/app_translations.dart';
import 'app_config.dart';
import 'display_bridge.dart';

/// Owns the persisted [AppConfig] (top engine only).
class SettingsService extends GetxService {
  static const _key = 'config';

  final _box = GetStorage();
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
      config = c
          .copyWith(localeTag: AppLocales.tagOf(AppLocales.fromTag(c.localeTag)))
          .obs;
    }
  }

  Future<void> update(AppConfig next) async {
    final localeChanged = next.localeTag != config.value.localeTag;
    config.value = next;
    await _box.write(_key, next.encode());
    if (localeChanged) {
      await Get.updateLocale(AppLocales.fromTag(next.localeTag));
    }
    await Get.find<DisplayBridge>().sendConfig(next);
  }
}
