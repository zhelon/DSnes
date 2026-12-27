import 'package:dsnes/i18n/app_translations.dart';
import 'package:dsnes/profiles/profile_registry.dart';
import 'package:dsnes/profiles/yoshis_island/yi_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// Rules of the Yoshi's Island panel, as measured on an AYN Thor against the
/// game's pause screen (see assets/profiles/yoshis_island.json).
void main() {
  test('stars from the countdown in tenths', () {
    expect(yiStars(109), 10);
    expect(yiStars(189), 18);
    expect(yiStars(0), 0);
    expect(yiStars(309), 30);
    expect(yiStars(999), 30);
    expect(yiStars(null), isNull);
  });

  test('level score as the pause screen adds it up', () {
    expect(yiScore(10, 2, 1), 22);
    expect(yiScore(18, 11, 2), 49);
    expect(yiScore(30, 20, 5), 100);
    expect(yiScore(null, 2, 1), isNull);
  });

  test('panel only in a level: game mode 0Fh, not the map (22h)', () async {
    final registry = await ProfileRegistry.load();
    final p = registry.profiles.firstWhere((x) => x.id == 'yoshis_island');
    expect(p.inLevel({'game_mode': 0x0F}), isTrue);
    expect(p.inLevel({'game_mode': 0x22}), isFalse);
    expect(p.inLevel({'game_mode': null}), isNull);
  });

  group('panel renders in all languages', () {
    late ProfileRegistry registry;
    setUpAll(() async => registry = await ProfileRegistry.load());

    const values = {'game_mode': 0x0F, 'lives': 4, 'coins': 60, 'red_coins': 11, 'stars': 189, 'flowers': 2};
    for (final (name, size, dpr, scale) in [
      ('portrait', const Size(1080, 1240), 1.5, 1.0),
      ('landscape', const Size(1240, 820), 2.30625, 1.0),
      // The Thor's own fonts run a little larger than the test font.
      ('landscape, larger text', const Size(1240, 820), 2.30625, 1.15),
    ]) {
      for (final locale in AppLocales.supported) {
        testWidgets('$name ${AppLocales.tagOf(locale)}', (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = dpr;
          addTearDown(tester.view.reset);
          final profile = registry.profiles.firstWhere((x) => x.id == 'yoshis_island');
          await tester.pumpWidget(
            GetMaterialApp(
              translations: AppTranslations(),
              locale: locale,
              fallbackLocale: AppLocales.fallback,
              theme: ThemeData(brightness: Brightness.dark),
              home: MediaQuery(
                data: MediaQueryData(size: size / dpr, textScaler: TextScaler.linear(scale)),
                child: Scaffold(body: ProfileRegistry.buildWidget(profile, values)!),
              ),
            ),
          );
          expect(tester.takeException(), isNull);
          expect(find.text('49'), findsOneWidget);
          expect(find.text('18 / 30'), findsOneWidget);
          expect(find.text('11 / 20'), findsOneWidget);
          expect(find.text('2 / 5'), findsOneWidget);
          // The five flower pieces have a size (an empty box would collapse).
          final pieces = find.descendant(of: find.byType(Row), matching: find.byType(DecoratedBox));
          expect(tester.getSize(pieces.last).height, greaterThan(0));
        });
      }
    }
  });
}
