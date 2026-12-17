import 'dart:async';

import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../core/app_config.dart';
import '../core/memory/in_app_emu_source.dart';
import '../core/retroachievements/ra_client.dart';
import '../core/retroachievements/ra_models.dart';
import '../library/rom_hash_index.dart';
import '../profiles/profile_engine.dart';

enum BottomTab { panel, achievements }

/// Bottom screen: RetroAchievements progress for the running game.
///
/// The game is found by ROM hash (computed by the library and looked up by
/// the name from GET_STATUS), else by name, in the SNES game list (cached 7
/// days), then progress is refreshed every minute
/// while the achievements tab is open. Read-only: RetroArch, logged in to
/// the same account, is what awards achievements.
class AchievementsController extends GetxService {
  AchievementsController(this.engine, {RaClient Function(AppConfig)? clientFor})
      : _clientFor = clientFor ??
            ((c) => RaClient(user: c.raUser ?? '', apiKey: c.raApiKey ?? ''));

  static const storageName = 'dsnes_ra';
  static const _listTtl = Duration(days: 7);
  static const _listKey = 'snesGamesV2';
  static const _refresh = Duration(seconds: 60);

  final ProfileEngine engine;
  final RaClient Function(AppConfig) _clientFor;
  late final GetStorage _box = GetStorage(storageName);

  final tab = BottomTab.panel.obs;
  final progress = Rxn<RaGameProgress>();
  final loading = false.obs;

  /// Translation key of the last error, or 'ra_no_game' when the running
  /// game has no achievement set.
  final error = RxnString();
  final lastUpdate = Rxn<DateTime>();

  Timer? _timer;
  String? _gameName;
  int? _gameId;
  final _workers = <Worker>[];

  bool get enabled => engine.config.value.hasRetroAchievements;

  /// The game runs in DSnes' own emulator, which does not award
  /// achievements (only RetroArch does).
  bool get inAppEmulator => engine.readMethod.value == InAppEmuSource.method;

  @override
  void onInit() {
    super.onInit();
    _workers
      ..add(ever(engine.status, (_) => _onStatus()))
      ..add(ever(engine.config, (_) => _onConfig()))
      ..add(ever(tab, (_) => _schedule()));
    _onStatus();
  }

  String? _accountKey;

  void _onConfig() {
    final key = '${engine.config.value.raUser}|${engine.config.value.raApiKey}';
    if (key == _accountKey) return;
    _accountKey = key;
    _gameName = null;
    _gameId = null;
    progress.value = null;
    error.value = null;
    _onStatus();
  }

  void _onStatus() {
    _accountKey ??= '${engine.config.value.raUser}|${engine.config.value.raApiKey}';
    final s = engine.status.value;
    final name = s.hasContent ? s.gameName : null;
    if (name == _gameName) return;
    _gameName = name;
    _gameId = null;
    matchedBy.value = null;
    progress.value = null;
    error.value = null;
    if (name != null && enabled) refresh();
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    if (!enabled || _gameName == null || tab.value != BottomTab.achievements) return;
    _timer = Timer.periodic(_refresh, (_) => refresh());
  }

  Future<void> refresh() async {
    final name = _gameName;
    if (!enabled || name == null || loading.value) return;
    loading.value = true;
    try {
      final client = _clientFor(engine.config.value);
      _gameId ??= await _findGame(client, name);
      if (name != _gameName) return; // game changed meanwhile
      if (_gameId == null) {
        error.value = 'ra_no_game';
        return;
      }
      progress.value = await client.gameProgress(_gameId!);
      lastUpdate.value = DateTime.now();
      error.value = null;
    } on RaException catch (e) {
      error.value = e.error.key;
    } finally {
      loading.value = false;
    }
  }

  /// How the current game was found: 'hash' (exact ROM) or 'name'.
  final matchedBy = RxnString();

  /// By ROM hash first (from the library's hash index), then by name.
  Future<int?> _findGame(RaClient client, String romName) async {
    final games = await _snesGames(client);
    final md5 = RomHashIndex.lookup(await RomHashIndex.read(), romName);
    final byHash = RaClient.matchHash(md5, games);
    if (byHash != null) {
      matchedBy.value = 'hash';
      return byHash.id;
    }
    final byName = RaClient.matchGame(romName, games);
    matchedBy.value = byName == null ? null : 'name';
    return byName?.id;
  }

  Future<List<RaGameListEntry>> _snesGames(RaClient client) async {
    // v2: includes ROM hashes.
    final saved = _box.read<Map>(_listKey);
    final at = DateTime.tryParse('${saved?['at']}');
    if (saved != null && at != null && DateTime.now().difference(at) < _listTtl) {
      return (saved['games'] as List)
          .whereType<Map>()
          .map((m) => RaGameListEntry.fromJson(m.cast<String, dynamic>()))
          .toList();
    }
    final consoleId = _box.read<int>('snesConsoleId') ?? await client.snesConsoleId();
    if (consoleId == null) throw const RaException(RaError.server);
    await _box.write('snesConsoleId', consoleId);
    final games = await client.gameList(consoleId);
    await _box.write(_listKey, {
      'at': DateTime.now().toIso8601String(),
      'games': [for (final g in games) g.toJson()],
    });
    return games;
  }

  @override
  void onClose() {
    _timer?.cancel();
    for (final w in _workers) {
      w.dispose();
    }
    super.onClose();
  }
}
