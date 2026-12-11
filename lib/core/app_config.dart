import 'dart:convert';

/// Settings shared by both Flutter engines. The top engine owns and persists
/// them; the bottom engine receives a copy (entry-point args at start, then
/// `config` messages through the native relay).
class AppConfig {
  const AppConfig({
    this.host = '127.0.0.1',
    this.port = 55355,
    this.pollHz = 10,
    this.localeTag = 'en_US',
    this.hexStart = 0x7E0000,
    this.hexLength = 256,
    this.devMode = true,
    this.displayMode = DisplayMode.service,
  });

  final String host;
  final int port;
  final int pollHz;

  /// `languageCode_countryCode`, one of [AppLocales.supported].
  final String localeTag;

  /// DEV hex viewer range (SNES bus address).
  final int hexStart;
  final int hexLength;

  /// Bottom screen shows the DEV RAM viewer instead of the game profile.
  final bool devMode;

  final DisplayMode displayMode;

  static const minPollHz = 1;
  static const maxPollHz = 30;
  static const maxHexLength = 1024;

  AppConfig copyWith({
    String? host,
    int? port,
    int? pollHz,
    String? localeTag,
    int? hexStart,
    int? hexLength,
    bool? devMode,
    DisplayMode? displayMode,
  }) =>
      AppConfig(
        host: host ?? this.host,
        port: port ?? this.port,
        pollHz: pollHz ?? this.pollHz,
        localeTag: localeTag ?? this.localeTag,
        hexStart: hexStart ?? this.hexStart,
        hexLength: hexLength ?? this.hexLength,
        devMode: devMode ?? this.devMode,
        displayMode: displayMode ?? this.displayMode,
      );

  Map<String, dynamic> toJson() => {
        'host': host,
        'port': port,
        'pollHz': pollHz,
        'locale': localeTag,
        'hexStart': hexStart,
        'hexLength': hexLength,
        'devMode': devMode,
        'displayMode': displayMode.name,
      };

  factory AppConfig.fromJson(Map<String, dynamic> j) {
    const d = AppConfig();
    return AppConfig(
      host: j['host'] as String? ?? d.host,
      port: (j['port'] as num?)?.toInt() ?? d.port,
      pollHz: ((j['pollHz'] as num?)?.toInt() ?? d.pollHz)
          .clamp(minPollHz, maxPollHz),
      localeTag: j['locale'] as String? ?? d.localeTag,
      hexStart: (j['hexStart'] as num?)?.toInt() ?? d.hexStart,
      hexLength: ((j['hexLength'] as num?)?.toInt() ?? d.hexLength)
          .clamp(16, maxHexLength),
      devMode: j['devMode'] as bool? ?? d.devMode,
      displayMode: DisplayMode.values.firstWhere(
          (m) => m.name == j['displayMode'],
          orElse: () => d.displayMode),
    );
  }

  String encode() => jsonEncode(toJson());

  static AppConfig decode(String? s) {
    if (s == null || s.isEmpty) return const AppConfig();
    try {
      return AppConfig.fromJson(jsonDecode(s) as Map<String, dynamic>);
    } catch (_) {
      return const AppConfig();
    }
  }
}

/// How the bottom screen window is hosted (see android/.../BottomScreen*.kt).
enum DisplayMode {
  /// Foreground service + overlay window: keeps showing while RetroArch is
  /// in front. Needs "display over other apps".
  service,

  /// Plain `android.app.Presentation` owned by the activity. Simplest, but
  /// Android may hide it when the activity goes to the background.
  activity,
}
