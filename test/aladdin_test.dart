import 'package:dsnes/i18n/app_translations.dart';
import 'package:dsnes/profiles/aladdin/aladdin_panel.dart';
import 'package:dsnes/profiles/game_profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// Values read on an AYN Thor (USA ROM): see assets/profiles/aladdin.json.
void main() {
  test('level: the chapter counter starts at 0', () {
    expect(aladdinLevel(0), '1');
    expect(aladdinLevel(2), '3');
    expect(aladdinLevel(null), '?');
  });

  test('lives: the HUD shows one less than the counter', () {
    expect(aladdinLives(3), '2');
    expect(aladdinLives(0), '0');
    expect(aladdinLives(null), '?');
  });

  testWidgets('outside a level the panel waits; unknown shows the counters', (tester) async {
    addTearDown(Get.reset);
    final profile = GameProfile.fromJson(const {'id': 'aladdin', 'title': 'Aladdin', 'watch': []});
    Future<void> pump(Map<String, int?> v) => tester.pumpWidget(GetMaterialApp(
          translations: AppTranslations(),
          locale: const Locale('en', 'US'),
          home: Scaffold(body: AladdinPanel(profile: profile, values: v)),
        ));
    await pump({'in_stage': 0, 'chapter': 2});
    expect(find.text('aladdin_waiting'.tr), findsOneWidget);
    expect(find.text('aladdin_level'.tr), findsNothing);
    await pump({'in_stage': 1, 'chapter': 2});
    expect(find.text('3'), findsOneWidget);
    await pump({'chapter': 2});
    expect(find.text('aladdin_level'.tr), findsOneWidget);
  });
}
