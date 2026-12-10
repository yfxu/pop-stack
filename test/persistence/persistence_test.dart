import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:island_pop/app/game_controller.dart';
import 'package:island_pop/app/persistence/game_storage.dart';
import 'package:island_pop/app/persistence/json_file.dart';
import 'package:island_pop/app/persistence/stats.dart';
import 'package:island_pop/engine/engine.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('island_pop_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  group('VersionedJsonFile', () {
    test('round-trips with a schema version and leaves no temp file', () async {
      final f = VersionedJsonFile(File('${dir.path}/a.json'), version: 1);
      await f.write({'x': 1});
      expect(await f.read(), {'x': 1, 'schemaVersion': 1});
      expect(File('${dir.path}/a.json.tmp').existsSync(), isFalse);
    });

    test('missing, corrupt and future files read as null', () async {
      final file = File('${dir.path}/a.json');
      final f = VersionedJsonFile(file, version: 1);
      expect(await f.read(), isNull);
      file.writeAsStringSync('{"x": 1, trunc');
      expect(await f.read(), isNull);
      file.writeAsStringSync('{"schemaVersion": 2}');
      expect(await f.read(), isNull);
    });

    test('migrates older files step by step', () async {
      final file = File('${dir.path}/a.json')
        ..writeAsStringSync(jsonEncode({'schemaVersion': 1, 'n': 1}));
      final f = VersionedJsonFile(
        file,
        version: 3,
        migrations: {
          1: (j) => {...j, 'n': (j['n'] as int) + 10},
          2: (j) => {...j, 'n': (j['n'] as int) * 2},
        },
      );
      expect((await f.read())!['n'], 22);
    });
  });

  group('Stats', () {
    GameState finished(int score, int turns) => const GameEngine()
        .newGame(seed: 1)
        .copyWith(score: score, turn: turns, isOver: true);

    test('records totals, bests and a capped, sorted top 10', () {
      var s = const Stats();
      for (var i = 1; i <= 12; i++) {
        s = s.record(finished(i * 10, i), DateTime(2026, 1, i));
      }
      expect(s.gamesPlayed, 12);
      expect(s.highScore, 120);
      expect(s.mostTurns, 12);
      expect(s.averageScore, closeTo(65, 0.001));
      expect(s.topScores, hasLength(10));
      expect(s.topScores.first.score, 120);
      expect(s.topScores.last.score, 30);
      expect(s.lastPlayed, DateTime(2026, 1, 12));
    });

    test('round-trips through JSON', () {
      final s = const Stats().record(
        finished(42, 7),
        DateTime.utc(2026, 12, 9),
      );
      final back = Stats.fromJson(
        jsonDecode(jsonEncode(s.toJson())) as Map<String, Object?>,
      );
      expect(back.toJson(), s.toJson());
    });
  });

  group('GameStorage', () {
    test('saves and resumes a game exactly', () async {
      final storage = GameStorage(dir);
      var state = const GameEngine().newGame(seed: 5);
      (state, _) = const GameEngine().apply(state, const TapTile(Cell(0, 0)));
      await storage.saveGame(state);
      final loaded = await GameStorage(dir).loadGame();
      expect(loaded!.toJson(), state.toJson());
    });

    test('rapid saves coalesce to the latest state', () async {
      final storage = GameStorage(dir);
      const engine = GameEngine();
      var state = engine.newGame(seed: 9);
      for (var i = 0; i < 20; i++) {
        (state, _) = engine.apply(state, TapTile(Cell(i % 4, 0)));
        storage.saveGame(state);
      }
      await storage.flush();
      expect((await storage.loadGame())!.toJson(), state.toJson());
    });

    test('a finished game deletes the save', () async {
      final storage = GameStorage(dir);
      final state = const GameEngine().newGame(seed: 5);
      await storage.saveGame(state);
      await storage.saveGame(state.copyWith(isOver: true));
      expect(await storage.loadGame(), isNull);
    });

    test('a corrupt save is ignored', () async {
      File('${dir.path}/current_game.json').writeAsStringSync('nope');
      expect(await GameStorage(dir).loadGame(), isNull);
    });

    test('stats save, load and reset', () async {
      final storage = GameStorage(dir);
      const s = Stats(gamesPlayed: 3, highScore: 99);
      await storage.saveStats(s);
      expect((await GameStorage(dir).loadStats()).highScore, 99);
      await storage.resetStats();
      expect((await storage.loadStats()).gamesPlayed, 0);
    });
  });

  group('GameController with storage', () {
    test(
      'game over records stats, flags a new best, and clears the save',
      () async {
        final storage = GameStorage(dir);
        final c = GameController(seed: 3, storage: storage);
        // Fill the board so the next tap overflows.
        final cols = c.state.board.mutableCopy();
        var id = c.state.nextTileId;
        for (final col in cols) {
          while (col.length < 20) {
            col.add(Tile(id++, (col.length + cols.indexOf(col)) % 4));
          }
        }
        c.debugReplaceState(
          c.state.copyWith(board: Board(cols), nextTileId: id, turn: 5),
        );
        await c.saveNow();
        expect(await storage.loadGame(), isNotNull);

        c.tap(const Cell(0, 19));
        expect(c.state.isOver, isTrue);
        expect(c.lastGameWasBest, isTrue);
        expect(c.stats.gamesPlayed, 1);
        await storage.flush();
        expect(await storage.loadGame(), isNull);
        expect((await storage.loadStats()).gamesPlayed, 1);
      },
    );

    test('resumes from a saved state', () {
      final saved = const GameEngine().newGame(seed: 11).copyWith(turn: 4);
      final c = GameController(resume: saved);
      expect(c.state, same(saved));
      expect(c.hasGameInProgress, isTrue);
    });
  });
}
