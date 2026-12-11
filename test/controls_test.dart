import 'package:dsnes/controls/controls_mapping.dart';
import 'package:dsnes/controls/controls_page.dart';
import 'package:dsnes/controls/controls_service.dart';
import 'package:dsnes/controls/controls_shortcuts.dart';
import 'package:dsnes/i18n/app_translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  group('ControlsMapping', () {
    test('in-app emulator keys: defaults match the native table', () {
      final m = ControlsMapping.defaults.androidKeyBits();
      expect(m[96], 0); // BUTTON_A -> SNES B
      expect(m[97], 8); // BUTTON_B -> SNES A
      expect(m[99], 1); // BUTTON_X -> SNES Y
      expect(m[100], 9); // BUTTON_Y -> SNES X
      expect(m[102], 10); // L1
      expect(m[103], 11); // R1
      expect(m[108], 3); // START
      expect(m[109], 2); // SELECT
      expect(m[19], 4); // DPAD_UP
      expect(m[22], 7); // DPAD_RIGHT
    });

    test('L2 and R2 are reserved for the emulator', () {
      final r2 = LogicalKeyboardKey.gameButtonRight2.keyId;
      expect(ControlsMapping.isReserved(r2), isTrue);
      final m = ControlsMapping.fromJson({'a': r2});
      expect(m.keys[SnesButton.a], ControlsMapping.defaults.keys[SnesButton.a]);
      expect(ControlsMapping.defaults.assign(SnesButton.a, r2).androidKeyBits()[105], isNull);
    });

    test('in-app emulator keys follow a reassignment', () {
      final m = ControlsMapping.defaults
          .assign(SnesButton.a, LogicalKeyboardKey.gameButtonA.keyId)
          .androidKeyBits();
      expect(m[96], 8); // BUTTON_A now SNES A
      expect(m[97], 0); // swapped: BUTTON_B now SNES B
    });

    final m = ControlsMapping.defaults;
    final keyA = LogicalKeyboardKey.gameButtonA.keyId;
    final keyB = LogicalKeyboardKey.gameButtonB.keyId;

    test('defaults follow position: bottom face button is SNES B', () {
      expect(m.buttonFor(keyA), SnesButton.b);
      expect(m.buttonFor(keyB), SnesButton.a);
      expect(m.buttonFor(LogicalKeyboardKey.arrowUp.keyId), SnesButton.up);
      expect(m.isDefault, isTrue);
      expect(m.keys.length, SnesButton.values.length);
    });

    test('assigning a used key swaps the two buttons', () {
      final next = m.assign(SnesButton.a, keyA);
      expect(next.keys[SnesButton.a], keyA);
      expect(next.keys[SnesButton.b], keyB);
      expect(next.isDefault, isFalse);
      // Original untouched.
      expect(m.keys[SnesButton.a], keyB);
    });

    test('assigning a new key frees nothing else', () {
      final l2 = LogicalKeyboardKey.gameButtonLeft2.keyId;
      final next = m.assign(SnesButton.l, l2);
      expect(next.keys[SnesButton.l], l2);
      expect(next.keys.values.toSet().length, SnesButton.values.length);
    });

    test('json round trip; unknown and missing entries are safe', () {
      final custom = m.assign(SnesButton.start, LogicalKeyboardKey.gameButtonMode.keyId);
      expect(ControlsMapping.fromJson(custom.toJson()).keys, custom.keys);
      expect(ControlsMapping.fromJson({'nope': 1, 'a': 'x'}).isDefault, isTrue);
      expect(ControlsMapping.fromJson(null).isDefault, isTrue);
    });

    test('key names', () {
      expect(ControlsMapping.keyName(LogicalKeyboardKey.gameButtonLeft1.keyId), 'L1');
      expect(ControlsMapping.keyName(LogicalKeyboardKey.arrowLeft.keyId), '←');
    });

    test('shortcuts follow the mapping', () {
      final swapped = m.assign(SnesButton.a, keyA); // A now on the bottom button
      final s = ControlsShortcuts.shortcutsFor(swapped);
      Intent? on(LogicalKeyboardKey k) => s.entries
          .firstWhere((e) => (e.key as SingleActivator).trigger == k)
          .value;
      expect(on(LogicalKeyboardKey.gameButtonA), isA<ActivateIntent>());
      expect(on(LogicalKeyboardKey.gameButtonB), isA<GoBackIntent>());
      expect(on(LogicalKeyboardKey.gameButtonX), isA<ShowDetailsIntent>());
    });
  });

  group('ControlsPage', () {
    late Map<String, int>? saved;

    Future<ControlsService> pump(WidgetTester tester, Locale locale) async {
      saved = null;
      Get.reset();
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.reset);
      final service = Get.put(ControlsService(
        read: () => null,
        write: (m) => saved = m,
        channel: const MethodChannel('test/input'),
      ));
      await tester.pumpWidget(GetMaterialApp(
        translations: AppTranslations(),
        locale: locale,
        fallbackLocale: AppLocales.fallback,
        theme: ThemeData(brightness: Brightness.dark),
        initialRoute: '/controls',
        getPages: [
          GetPage(name: '/controls', page: () => const ControlsPage(), binding: ControlsBinding()),
        ],
      ));
      await tester.pumpAndSettle();
      return service;
    }

    for (final locale in AppLocales.supported) {
      testWidgets('renders without overflow ${AppLocales.tagOf(locale)}', (tester) async {
        await pump(tester, locale);
        expect(tester.takeException(), isNull);
        expect(find.text('START'), findsOneWidget);
      });
    }

    testWidgets('pressed buttons light up; tap + press reassigns; reset', (tester) async {
      final c = await pump(tester, const Locale('en', 'US'));
      expect(c.testing.value, isTrue);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.gameButtonA);
      await tester.pump();
      expect(c.isPressed(SnesButton.b), isTrue);
      expect(find.text('Last button pressed'), findsOneWidget);
      expect(find.text('A'), findsWidgets); // shown as the last key
      await tester.sendKeyUpEvent(LogicalKeyboardKey.gameButtonA);
      await tester.pump();
      expect(c.isPressed(SnesButton.b), isFalse);

      // Tap SNES A on the pad, then press the bottom button.
      await tester.tap(find.bySemanticsLabel(RegExp(r'^A, assigned to')));
      await tester.pump();
      expect(c.capturing.value, SnesButton.a);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.gameButtonA);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.gameButtonA);
      await tester.pump();
      expect(c.capturing.value, isNull);
      expect(c.mapping.value.keys[SnesButton.a], LogicalKeyboardKey.gameButtonA.keyId);
      expect(c.mapping.value.keys[SnesButton.b], LogicalKeyboardKey.gameButtonB.keyId);
      expect(saved?['a'], LogicalKeyboardKey.gameButtonA.keyId);

      await tester.tap(find.text('Undo all changes'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Undo all changes').last);
      await tester.pumpAndSettle();
      expect(c.mapping.value.isDefault, isTrue);
    });
  });
}
