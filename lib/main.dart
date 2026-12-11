import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'bottom/bottom_main.dart';
import 'core/display_bridge.dart';
import 'core/settings_service.dart';
import 'i18n/app_translations.dart';
import 'top/home_binding.dart';
import 'top/home_page.dart';

/// Top screen (main activity).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init();
  Get.put(DisplayBridge(), permanent: true);
  final settings = Get.put(SettingsService(), permanent: true);

  runApp(GetMaterialApp(
    debugShowCheckedModeBanner: false,
    onGenerateTitle: (_) => 'app_title'.tr,
    translations: AppTranslations(),
    locale: AppLocales.fromTag(settings.config.value.localeTag),
    fallbackLocale: AppLocales.fallback,
    supportedLocales: AppLocales.supported,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(brightness: Brightness.dark, colorSchemeSeed: Colors.amber),
    initialRoute: '/',
    getPages: [
      GetPage(name: '/', page: () => const HomePage(), binding: HomeBinding()),
    ],
  ));
}

/// Bottom screen entry point, run by the second FlutterEngine that
/// `BottomScreenController.kt` attaches to the secondary display.
/// Must stay in main.dart (the default library the engine looks it up in).
@pragma('vm:entry-point')
Future<void> bottomScreenMain(List<String> args) => runBottomScreen(args);
