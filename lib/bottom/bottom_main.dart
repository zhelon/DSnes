import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../core/app_config.dart';
import '../core/settings_service.dart' show applyTheme;
import '../i18n/app_translations.dart';
import '../profiles/common/dkc_kong_tracker.dart';
import '../profiles/profile_engine.dart';
import '../profiles/profile_registry.dart';
import '../ui/app_theme.dart';
import 'achievements_controller.dart';
import 'bottom_page.dart';
import 'panel_idle_watch.dart';
import 'ram_tools_controller.dart';
import 'screen_capture_controller.dart';
import 'top_crop_controller.dart';

/// Second FlutterEngine, shown on the bottom display by the native
/// `BottomScreenController`. It has its own isolate, so GetX, translations
/// and services are initialised again here; settings arrive as the first
/// entry-point argument and later as `config` calls on [channel].
Future<void> runBottomScreen(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.decode(args.isEmpty ? null : args.first);
  Snes.light = config.lightTheme;
  final registry = await ProfileRegistry.load();
  final engine = Get.put(ProfileEngine(registry, config), permanent: true);
  // Own storage file: the top isolate writes the default container.
  await GetStorage.init(RamToolsController.storageName);
  Get.put(RamToolsController(), permanent: true);
  await GetStorage.init(AchievementsController.storageName);
  Get.put(AchievementsController(engine), permanent: true);
  Get.put(ScreenCaptureController(engine), permanent: true);
  await GetStorage.init(TopCropController.storageName);
  Get.put(TopCropController(engine), permanent: true);
  await GetStorage.init(DkcKongTracker.storageName);
  Get.put(DkcKongTracker(engine), permanent: true);

  const channel = MethodChannel('com.sebappz.dsnes/bottom');
  channel.setMethodCallHandler((call) async {
    if (call.method == 'config') {
      final next = AppConfig.decode(call.arguments as String?);
      final localeChanged = next.localeTag != engine.config.value.localeTag;
      final themeChanged = next.lightTheme != engine.config.value.lightTheme;
      engine.applyConfig(next);
      if (localeChanged) {
        await Get.updateLocale(AppLocales.fromTag(next.localeTag));
      }
      if (themeChanged) applyTheme(next.lightTheme, amoled: true);
    }
    return null;
  });
  Get.put(PanelIdleWatch(engine, channel), permanent: true);

  runApp(GetMaterialApp(
    debugShowCheckedModeBanner: false,
    translations: AppTranslations(),
    locale: AppLocales.fromTag(config.localeTag),
    fallbackLocale: AppLocales.fallback,
    supportedLocales: AppLocales.supported,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    // AMOLED: true black background in the dark theme.
    theme: Snes.light
        ? Snes.theme()
        : Snes.theme().copyWith(scaffoldBackgroundColor: Colors.black),
    home: const BottomPage(),
  ));
}
