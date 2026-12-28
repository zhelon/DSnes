import 'package:dsnes/bottom/achievements_controller.dart';
import 'package:dsnes/bottom/cheats_tab.dart';
import 'package:dsnes/library/cheats.dart';
import 'package:dsnes/library/cheats_page.dart';
import 'package:dsnes/library/game_entry.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

class _MemoryStorage extends CheatsStorage {
  final files = <String, String>{};
  String? picked;

  @override
  Future<String?> read(String game) async => files[game];

  @override
  Future<bool> write(String game, String json) async {
    files[game] = json;
    return true;
  }

  @override
  Future<String?> pickFile() async => picked;
}

GameEntry _game({String fileName = 'Some Game (USA).zip', String? innerName}) => GameEntry(
      fileName: fileName,
      ext: fileName.split('.').last,
      uri: 'content://x/$fileName',
      path: null,
      size: 1,
      innerName: innerName,
    );

void main() {
  group('CheatCode.normalize', () {
    test('accepts Game Genie, Pro Action Replay and address=value', () {
      expect(CheatCode.normalize('dd62-3b1f'), 'DD62-3B1F');
      expect(CheatCode.normalize(' 7e0dbe05 '), '7E0DBE05');
      expect(CheatCode.normalize('7e0dbe=05'), '7E0DBE=05');
      expect(CheatCode.normalize('7E0DBE:05'), '7E0DBE=05');
      expect(CheatCode.normalize('7E0DBE=05?01'), '7E0DBE=05?01');
    });

    test('joins several codes with +', () {
      expect(CheatCode.normalize('DD62-3B1F+7E0DBE05'), 'DD62-3B1F+7E0DBE05');
      expect(CheatCode.normalize('DD62-3B1F 7E0DBE05\nC2A8-4F0D'), 'DD62-3B1F+7E0DBE05+C2A8-4F0D');
      expect(CheatCode.normalize('DD62-3B1F, 7E0DBE05'), 'DD62-3B1F+7E0DBE05');
    });

    test('rejects anything else', () {
      expect(CheatCode.normalize(''), isNull);
      expect(CheatCode.normalize('   '), isNull);
      expect(CheatCode.normalize('DD623B1'), isNull);
      expect(CheatCode.normalize('GG62-3B1F'), isNull);
      expect(CheatCode.normalize('DD62-3B1F+nope'), isNull);
      expect(CheatCode.normalize('7E0DBE=5'), isNull);
    });
  });

  group('CheatList', () {
    test('round-trips', () {
      const list = [
        Cheat(name: 'Lives', code: '7E0DBE=63', enabled: true),
        Cheat(name: '', code: 'DD62-3B1F'),
      ];
      expect(CheatList.decode(CheatList.encode(list)), list);
    });

    test('ignores broken files and entries', () {
      expect(CheatList.decode(null), isEmpty);
      expect(CheatList.decode('not json'), isEmpty);
      expect(CheatList.decode('{"cheats": 3}'), isEmpty);
      expect(CheatList.decode('{"cheats": [{"name": "x"}, 4, {"code": "7E0DBE05"}]}'),
          [const Cheat(name: '', code: '7E0DBE05')]);
    });
  });

  group('ChtFile.parse', () {
    test('reads RetroArch cheat files', () {
      const text = '''
cheats = 3

cheat0_desc = "Infinite lives"
cheat0_code = "7E0DBE63"
cheat0_enable = false

cheat1_desc = "Start with 99 coins"
cheat1_code = "dd62-3b1f+c2a8-4f0d"
cheat1_enable = true

cheat2_desc = "Memory search entry"
cheat2_code = ""
cheat2_handler = "1"
''';
      final r = ChtFile.parse(text);
      expect(r.cheats, const [
        Cheat(name: 'Infinite lives', code: '7E0DBE63'),
        Cheat(name: 'Start with 99 coins', code: 'DD62-3B1F+C2A8-4F0D', enabled: true),
      ]);
      expect(r.skipped, 1);
    });

    test('nothing to read', () {
      final r = ChtFile.parse('hello');
      expect(r.cheats, isEmpty);
      expect(r.skipped, 0);
    });
  });

  test('saveName matches the emulator file name', () {
    expect(_game(fileName: 'Super Metroid (USA).sfc').saveName, 'Super Metroid (USA)');
    expect(_game(fileName: 'sm.zip', innerName: 'roms/Super Metroid (USA).sfc').saveName,
        'Super Metroid (USA)');
  });

  group('CheatsController', () {
    tearDown(Get.reset);

    test('adds, toggles, deletes and saves', () async {
      final storage = _MemoryStorage();
      final c = CheatsController(_game(fileName: 'Game.sfc'), storage: storage);
      await c.load();
      await c.put(null, const Cheat(name: 'A', code: '7E0DBE05', enabled: true));
      await c.put(null, const Cheat(name: 'B', code: 'DD62-3B1F'));
      await c.toggle(1, true);
      expect(CheatList.decode(storage.files['Game']).map((e) => e.enabled), [true, true]);
      final removed = await c.removeAt(0);
      expect(CheatList.decode(storage.files['Game']).single.name, 'B');
      await c.insert(0, removed);
      expect(CheatList.decode(storage.files['Game']).map((e) => e.name), ['A', 'B']);
    });

    test('imports a .cht without duplicates', () async {
      final storage = _MemoryStorage();
      final c = CheatsController(_game(fileName: 'Game.sfc'), storage: storage);
      await c.load();
      await c.put(null, const Cheat(name: 'Mine', code: '7E0DBE63'));
      final r = await c.importCht('''
cheat0_desc = "Lives"
cheat0_code = "7E0DBE63"
cheat1_desc = "Coins"
cheat1_code = "DD62-3B1F"
cheat2_desc = "Bad"
cheat2_code = "zz"
''');
      expect(r, (1, 1));
      expect(c.cheats.map((e) => e.name), ['Mine', 'Coins']);
      expect(await c.importCht('nothing'), isNull);
    });
  });

  group('bottom tabs', () {
    test('without cheats nothing changes', () {
      expect(tabSegments(hasProfile: true, raEnabled: true, hasCheats: false),
          [BottomTab.panel, BottomTab.achievements]);
      expect(tabSegments(hasProfile: false, raEnabled: true, hasCheats: false), isEmpty);
      expect(tabSegments(hasProfile: true, raEnabled: false, hasCheats: false), isEmpty);
      expect(
          effectiveTab(BottomTab.panel, hasProfile: false, raEnabled: true, hasCheats: false),
          BottomTab.achievements);
      expect(
          effectiveTab(BottomTab.achievements,
              hasProfile: true, raEnabled: false, hasCheats: false),
          BottomTab.panel);
    });

    test('with cheats the tab is offered', () {
      expect(tabSegments(hasProfile: false, raEnabled: false, hasCheats: true),
          [BottomTab.panel, BottomTab.cheats]);
      expect(tabSegments(hasProfile: true, raEnabled: true, hasCheats: true),
          [BottomTab.panel, BottomTab.achievements, BottomTab.cheats]);
      expect(effectiveTab(BottomTab.cheats, hasProfile: true, raEnabled: true, hasCheats: true),
          BottomTab.cheats);
      expect(effectiveTab(BottomTab.cheats, hasProfile: true, raEnabled: true, hasCheats: false),
          BottomTab.panel);
      expect(effectiveTab(BottomTab.panel, hasProfile: false, raEnabled: true, hasCheats: true),
          BottomTab.achievements);
      expect(effectiveTab(BottomTab.cheats, hasProfile: false, raEnabled: true, hasCheats: true),
          BottomTab.cheats);
    });
  });
}
