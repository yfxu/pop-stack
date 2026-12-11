import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:island_pop/app/debug_tools.dart';
import 'package:island_pop/app/game_controller.dart';
import 'package:island_pop/engine/engine.dart';
import 'package:island_pop/ui/screens/game_screen.dart';
import 'package:island_pop/app/persistence/settings.dart';
import 'package:island_pop/app/persistence/stats.dart';
import 'package:island_pop/main.dart';
import 'package:island_pop/ui/themes/game_theme.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Key;
import 'package:shared_preferences/shared_preferences.dart';

/// Layout snapshots on small and large phones. Text renders as blocks in
/// tests (the Ahem test font); these check layout and colours, not type.
/// Regenerate with `flutter test --update-goldens test/golden`.
void main() {
  for (final (name, size) in [
    ('small', const Size(375, 667)), // iPhone SE
    ('large', const Size(430, 932)), // large iPhone
  ]) {
    testWidgets('game screen, $name phone', (tester) async {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final controller = GameController(seed: 7);
      // A few turns in, so the board isn't the plain starting rectangle.
      for (var i = 0; i < 6; i++) {
        controller.tap(Cell(i % 4, 0));
      }
      await tester.pumpWidget(
        MaterialApp(home: GameScreen(controller: controller)),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/game_$name.png'),
      );
    });
  }

  for (final theme in GameTheme.all) {
    final symbols = theme == GameTheme.highContrast;
    testWidgets('game in ${theme.name}${symbols ? ', with symbols' : ''}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final controller = GameController(seed: 7);
      controller.debugReplaceState(
        debugJumpToTurn(controller.state, const GameConfig(), 185),
      );
      controller.debugReplaceState(debugFillBoard(controller.state, 12));
      await tester.pumpWidget(
        MaterialApp(
          home: GameScreen(
            controller: controller,
            theme: theme,
            symbols: symbols,
          ),
        ),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/theme_${theme.id}.png'),
      );
    });
  }

  testWidgets('game over', (tester) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final controller = GameController(seed: 7);
    controller.debugReplaceState(debugFillBoard(controller.state, 20));
    controller.tap(const Cell(0, 19));
    await tester.pumpWidget(
      MaterialApp(home: GameScreen(controller: controller)),
    );
    // Overlay waits for the last turn, then fades in.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/game_over.png'),
    );
  });

  group('menus, small phone', () {
    Future<void> pumpHome(WidgetTester tester, GameController c) async {
      tester.view.physicalSize = const Size(375, 667) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final settings = await Settings.load();
      await tester.pumpWidget(IslandPopApp(controller: c, settings: settings));
    }

    Stats someStats() {
      var s = const Stats();
      final base = const GameEngine().newGame(seed: 1);
      for (var i = 0; i < 12; i++) {
        s = s.record(
          base.copyWith(score: 40 + i * 37 % 200, turn: 20 + i, isOver: true),
          DateTime(2026, 11, 20 + i % 10),
        );
      }
      return s;
    }

    testWidgets('home, resuming', (tester) async {
      final saved = const GameEngine()
          .newGame(seed: 4)
          .copyWith(turn: 12, score: 31);
      await pumpHome(tester, GameController(resume: saved, stats: someStats()));
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/home.png'),
      );
    });

    testWidgets('stats', (tester) async {
      await pumpHome(tester, GameController(seed: 1, stats: someStats()));
      await tester.tap(find.text('Stats'));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/stats.png'),
      );
    });

    testWidgets('settings', (tester) async {
      await pumpHome(tester, GameController(seed: 1));
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/settings.png'),
      );
    });

    testWidgets('themes', (tester) async {
      await pumpHome(tester, GameController(seed: 1));
      await tester.tap(find.text('Themes'));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/themes.png'),
      );
    });

    testWidgets('pause', (tester) async {
      await pumpHome(tester, GameController(seed: 1));
      await tester.tap(find.byKey(const Key('play')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pause')));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/pause.png'),
      );
    });
  });
}
