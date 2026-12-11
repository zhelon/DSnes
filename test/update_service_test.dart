import 'package:dsnes/core/app_config.dart';
import 'package:dsnes/core/update_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('compares versions', () {
    expect(UpdateService.isNewer('v0.2.0', '0.1.0'), isTrue);
    expect(UpdateService.isNewer('0.1.1', '0.1.0'), isTrue);
    expect(UpdateService.isNewer('v1.0', '0.9.9'), isTrue);
    expect(UpdateService.isNewer('v0.1.0', '0.1.0'), isFalse);
    expect(UpdateService.isNewer('0.0.9', '0.1.0'), isFalse);
    expect(UpdateService.isNewer('', '0.1.0'), isFalse);
    expect(UpdateService.clean('v0.2.0+5'), '0.2.0');
  });

  test('offers a newer release with its APK', () async {
    final s = UpdateService(
      installedVersion: () async => '0.1.0',
      fetchLatest: () async => {
        'tag_name': 'v0.2.0',
        'html_url': 'https://github.com/zhelon/DSnes/releases/tag/v0.2.0',
        'assets': [
          {'name': 'dsnes.apk', 'browser_download_url': 'https://example.org/dsnes.apk'},
        ],
      },
    );
    await s.check();
    expect(s.available.value?.version, '0.2.0');
    expect(s.available.value?.apkUrl, 'https://example.org/dsnes.apk');
  });

  test('ignores the same version, prereleases and errors', () async {
    Future<void> expectNone(Future<Map<String, dynamic>?> Function() f) async {
      final s = UpdateService(installedVersion: () async => '0.2.0', fetchLatest: f);
      await s.check();
      expect(s.available.value, isNull);
    }

    await expectNone(() async => {'tag_name': 'v0.2.0'});
    await expectNone(() async => {'tag_name': 'v0.3.0', 'prerelease': true});
    await expectNone(() async => throw Exception('offline'));
  });

  test('theme setting defaults to dark and round-trips', () {
    expect(const AppConfig().lightTheme, isFalse);
    expect(AppConfig.decode(const AppConfig(lightTheme: true).encode()).lightTheme, isTrue);
  });
}
