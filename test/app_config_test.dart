import 'package:dsnes/core/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('panel display', () {
    test('defaults to automatic and round-trips', () {
      expect(const AppConfig().panelDisplayId, AppConfig.autoPanelDisplay);
      final c = AppConfig.decode(const AppConfig(panelDisplayId: 4).encode());
      expect(c.panelDisplayId, 4);
    });

    test('0.3.0 swap switch maps to the main display', () {
      expect(AppConfig.fromJson({'swapScreens': true}).panelDisplayId,
          AppConfig.mainDisplay);
      expect(AppConfig.fromJson({'swapScreens': false}).panelDisplayId,
          AppConfig.autoPanelDisplay);
      // A saved choice wins over the old switch.
      expect(
          AppConfig.fromJson({'swapScreens': true, 'panelDisplayId': 3})
              .panelDisplayId,
          3);
    });
  });
}
