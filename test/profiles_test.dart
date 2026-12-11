import 'package:dsnes/core/memory/retroarch_protocol.dart';
import 'package:dsnes/i18n/app_translations.dart';
import 'package:dsnes/profiles/profile_registry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

CoreStatus playing(String name) =>
    CoreStatus(state: CoreState.playing, system: 'super_nes', gameName: name);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProfileRegistry registry;

  setUpAll(() async => registry = await ProfileRegistry.load());

  test('every profile has a widget and no invented addresses', () {
    expect(registry.profiles.map((p) => p.id), containsAll(['dkc1', 'dkc2', 'dkc3', 'issd']));
    for (final p in registry.profiles) {
      expect(ProfileRegistry.buildWidget(p, const {}), isNotNull, reason: p.id);
      for (final w in p.watches) {
        expect(w.isConfirmed, isFalse,
            reason: '${p.id}.${w.id}: addresses stay TODO until confirmed');
        expect(w.source, isNotNull, reason: '${p.id}.${w.id} needs a source');
      }
      for (final e in p.constants.entries) {
        expect(e.value, isNull, reason: '${p.id}.${e.key}: constants stay TODO until confirmed');
      }
    }
  });

  test('DKC1 has no DK Coin', () {
    final dkc1 = registry.profiles.firstWhere((p) => p.id == 'dkc1');
    expect(dkc1.watches.map((w) => w.id), isNot(contains('dk_coin')));
  });

  test('ISS Deluxe reads 22 player positions as arrays', () {
    final p = registry.profiles.firstWhere((x) => x.id == 'issd');
    final px = p.watches.firstWhere((w) => w.id == 'player_x');
    expect(px.count, 22);
    expect(px.keys.first, 'player_x.0');
    expect(px.keys.last, 'player_x.21');
    expect(p.emptyValues.keys, containsAll(['player_y.21', 'ball_x', 'home_score']));
    expect(p.constants.keys, containsAll(['pitch_min_x', 'pitch_max_y']));
  });

  group('detection by file name', () {
    final cases = {
      'Donkey Kong Country (USA)': 'dkc1',
      'Donkey Kong Country (USA) (Rev 2)': 'dkc1',
      'Donkey Kong Country (Europe) (En,Fr,De)': 'dkc1',
      'Super Donkey Kong (Japan)': 'dkc1',
      "Donkey Kong Country 2 - Diddy's Kong Quest (USA) (En,Fr)": 'dkc2',
      'Super Donkey Kong 2 - Dixie & Diddy (Japan)': 'dkc2',
      "Donkey Kong Country 3 - Dixie Kong's Double Trouble! (USA) (En,Fr)": 'dkc3',
      'Super Donkey Kong 3 - Nazo no Krems Shima (Japan)': 'dkc3',
      'International Superstar Soccer Deluxe (USA)': 'issd',
      'International Superstar Soccer Deluxe (Europe)': 'issd',
      'Jikkyou World Soccer 2 - Fighting Eleven (Japan)': 'issd',
      'International Superstar Soccer (USA)': null,
    };
    cases.forEach((name, id) {
      test(name, () => expect(registry.match(playing(name))?.id, id));
    });
  });

  group('panels render without overflow (bottom screen, all languages)', () {
    for (final p in ['dkc1', 'dkc2', 'dkc3', 'issd']) {
      for (final locale in AppLocales.supported) {
        testWidgets('$p ${AppLocales.tagOf(locale)}', (tester) async {
          // 1080x1240 px at 1.5x (the emulator's overlay display density).
          tester.view.physicalSize = const Size(1080, 1240);
          tester.view.devicePixelRatio = 1.5;
          addTearDown(tester.view.reset);
          final profile = registry.profiles.firstWhere((x) => x.id == p);
          await tester.pumpWidget(GetMaterialApp(
            translations: AppTranslations(),
            locale: locale,
            fallbackLocale: AppLocales.fallback,
            theme: ThemeData(brightness: Brightness.dark),
            home: Scaffold(body: ProfileRegistry.buildWidget(profile, const {})),
          ));
          expect(tester.takeException(), isNull);
          expect(find.text('?'), findsWidgets);
        });
      }
    }
  });
}
