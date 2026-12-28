import 'package:dsnes/bottom/cheats_tab.dart';
import 'package:dsnes/core/memory/retroarch_protocol.dart';
import 'package:dsnes/i18n/app_translations.dart';
import 'package:dsnes/library/cheats.dart';
import 'package:dsnes/library/cheats_page.dart';
import 'package:dsnes/library/game_entry.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

const _cheats = [
  Cheat(name: 'Infinite lives', code: '7E0DBE=63', enabled: true),
  Cheat(name: 'Start with 99 coins and every power-up in the game', code: 'DD62-3B1F+C2A8-4F0D+7E0DBF05'),
  Cheat(name: '', code: 'C2A8-4F0D'),
];

class _Storage extends CheatsStorage {
  @override
  Future<String?> read(String game) async => CheatList.encode(_cheats);
  @override
  Future<bool> write(String game, String json) async => true;
}

Widget _app(Locale locale, Size size, double dpr, Widget home) => GetMaterialApp(
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: AppLocales.fallback,
      theme: ThemeData(brightness: Brightness.dark),
      home: MediaQuery(data: MediaQueryData(size: size / dpr), child: home),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const emu = MethodChannel('com.sebappz.dsnes/emu');

  for (final (name, size, dpr) in [
    ('Thor top', const Size(1920, 1080), 2.625),
    ('phone portrait', const Size(1080, 2340), 3.0),
  ]) {
    for (final locale in AppLocales.supported) {
      testWidgets('library page, $name ${AppLocales.tagOf(locale)}', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = dpr;
        addTearDown(tester.view.reset);
        addTearDown(Get.reset);
        Get.put(CheatsController(
          const GameEntry(fileName: 'Game.sfc', ext: 'sfc', uri: 'content://g', path: null, size: 1),
          storage: _Storage(),
        ));
        await tester.pumpWidget(_app(locale, size, dpr, const CheatsPage()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Infinite lives'), findsOneWidget);
        expect(find.byType(Switch), findsNWidgets(3));
      });
    }
  }

  for (final locale in AppLocales.supported) {
    testWidgets('bottom tab ${AppLocales.tagOf(locale)}', (tester) async {
      const size = Size(1080, 1240);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(Get.reset);
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(emu, (call) async {
        calls.add(call);
        return call.method == 'cheats' ? CheatList.encode(_cheats) : true;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(emu, null));
      final c = Get.put(BottomCheatsController(CoreStatus.unknown.obs));
      await tester.pumpWidget(_app(locale, size, 1.5, const Scaffold(body: CheatsView())));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(c.available, isTrue);
      await tester.tap(find.byType(Switch).at(1));
      await tester.pumpAndSettle();
      expect(c.cheats[1].enabled, isTrue);
      expect(calls.last.method, 'setCheatEnabled');
      expect(calls.last.arguments, {'index': 1, 'enabled': true});
    });
  }

  for (final locale in AppLocales.supported) {
    testWidgets('bottom keypad ${AppLocales.tagOf(locale)}', (tester) async {
      // The Thor's bottom window: 1240x1080 px at 2.30625 (538x468 dp).
      const size = Size(1240, 1080);
      const dpr = 2.30625;
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = dpr;
      addTearDown(tester.view.reset);
      addTearDown(Get.reset);
      final calls = <MethodCall>[];
      var stored = <Cheat>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(emu, (call) async {
        calls.add(call);
        if (call.method == 'cheats') return CheatList.encode(stored);
        if (call.method == 'addCheat') {
          final a = call.arguments as Map;
          stored = [...stored, Cheat(name: a['name'] as String, code: a['code'] as String, enabled: true)];
        }
        return true;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(emu, null));
      final c = Get.put(BottomCheatsController(CoreStatus.unknown.obs));
      await tester.pumpWidget(_app(locale, size, dpr, const Scaffold(body: CheatsView())));
      await tester.pumpAndSettle();
      // Running with no codes yet: the tab is offered so the first one can be typed.
      expect(c.available, isTrue);
      expect(c.cheats, isEmpty);

      await tester.tap(find.text('cheats_add_code'.tr));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(CheatKeypad), findsOneWidget);

      Future<void> type(String keys) async {
        for (final k in keys.split('')) {
          await tester.tap(find.widgetWithText(OutlinedButton, k));
        }
        await tester.pump();
      }

      await type('7E09C2');
      await tester.tap(find.text('save'.tr));
      await tester.pumpAndSettle();
      expect(c.invalid.value, isTrue);
      expect(find.text('cheats_code_invalid'.tr), findsOneWidget);
      expect(calls.where((m) => m.method == 'addCheat'), isEmpty);

      await type('E7+7E09C303');
      expect(c.entry.value, '7E09C2E7+7E09C303');
      await tester.tap(find.byIcon(Icons.backspace_outlined));
      await type('3');
      await tester.tap(find.text('save'.tr));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final add = calls.lastWhere((m) => m.method == 'addCheat');
      expect(add.arguments,
          {'name': 'cheats_default_name'.trParams({'n': '1'}), 'code': '7E09C2E7+7E09C303'});
      expect(find.byType(CheatKeypad), findsNothing);
      expect(c.cheats.single.enabled, isTrue);
    });
  }
}
