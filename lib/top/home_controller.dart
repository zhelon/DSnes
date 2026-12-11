import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../core/app_config.dart';
import '../core/display_bridge.dart';
import '../core/memory/memory_source.dart';
import '../core/memory/retroarch_udp_source.dart';
import '../core/settings_service.dart';

/// Top screen: settings form, RetroArch connection probe (1 Hz) and the
/// bottom screen toggle. The real polling happens in the bottom engine.
class HomeController extends GetxController with WidgetsBindingObserver {
  final settings = Get.find<SettingsService>();
  final display = Get.find<DisplayBridge>();

  late final hostCtrl = TextEditingController(text: config.host);
  late final portCtrl = TextEditingController(text: '${config.port}');
  late final hexStartCtrl =
      TextEditingController(text: config.hexStart.toRadixString(16).toUpperCase());
  late final hexLengthCtrl = TextEditingController(text: '${config.hexLength}');

  final version = RxnString();
  final status = CoreStatus.unknown.obs;
  final formError = RxnString();

  MemorySource? _probe;
  Timer? _timer;

  AppConfig get config => settings.config.value;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _startProbe();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back from RetroArch / the overlay settings screen.
    if (state == AppLifecycleState.resumed) display.refresh();
  }

  void _startProbe() {
    _timer?.cancel();
    _probe?.dispose();
    _probe = RetroArchUdpSource(host: config.host, port: config.port);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _poll());
    _poll();
  }

  Future<void> _poll() async {
    final p = _probe!;
    final v = await p.version();
    version.value = v;
    status.value = v == null ? CoreStatus.unknown : await p.status();
  }

  Future<void> saveConnection() async {
    final host = hostCtrl.text.trim();
    final port = int.tryParse(portCtrl.text.trim());
    if (host.isEmpty) {
      formError.value = 'invalid_host';
      return;
    }
    if (port == null || port < 1 || port > 65535) {
      formError.value = 'invalid_port';
      return;
    }
    formError.value = null;
    await settings.update(config.copyWith(host: host, port: port));
    _startProbe();
  }

  Future<void> saveHexRange() async {
    final start = int.tryParse(
        hexStartCtrl.text.trim().replaceFirst(RegExp(r'^(0x|\$)'), ''),
        radix: 16);
    final length = int.tryParse(hexLengthCtrl.text.trim());
    if (start == null || start < 0 || start > 0xFFFFFF) {
      formError.value = 'invalid_address';
      return;
    }
    if (length == null || length < 16 || length > AppConfig.maxHexLength) {
      formError.value = 'invalid_length';
      return;
    }
    formError.value = null;
    await settings.update(config.copyWith(hexStart: start, hexLength: length));
  }

  void setPollHz(double hz) =>
      settings.update(config.copyWith(pollHz: hz.round()));

  void setLocale(String tag) => settings.update(config.copyWith(localeTag: tag));

  void setDevMode(bool v) => settings.update(config.copyWith(devMode: v));

  void setDisplayMode(DisplayMode m) =>
      settings.update(config.copyWith(displayMode: m));

  Future<void> toggleBottom() async {
    if (display.bottomShowing.value) {
      await display.hide();
    } else {
      await display.show(config);
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _probe?.dispose();
    hostCtrl.dispose();
    portCtrl.dispose();
    hexStartCtrl.dispose();
    hexLengthCtrl.dispose();
    super.onClose();
  }
}
