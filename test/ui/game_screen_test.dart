import 'package:flutter_test/flutter_test.dart';
import 'package:pop_stack/app/debug_tools.dart';
import 'package:pop_stack/app/game_controller.dart';
import 'package:pop_stack/app/game_feedback.dart';
import 'package:pop_stack/engine/engine.dart';
import 'package:pop_stack/ui/screens/game_screen.dart';
import 'package:pop_stack/ui/board/board_geometry.dart';
import 'package:pop_stack/ui/board/board_view.dart';
import 'package:material_ui/material_ui.dart';

const phone = Size(390, 844);

Future<GameController> pumpGame(
  WidgetTester tester, {
  int seed = 7,
  GameFeedback feedback = const SilentFeedback(),
}) async {
  tester.view.physicalSize = phone * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final controller = GameController(seed: seed);
  await tester.pumpWidget(
    MaterialApp(
      home: GameScreen(controller: controller, feedback: feedback),
    ),
  );
  return controller;
}

/// Records feedback calls as strings, e.g. 'turn', 'pop0', 'gameOver'.
class RecordingFeedback implements GameFeedback {
  final calls = <String>[];
  @override
  void turnStarted(TurnResult result) => calls.add('turn');
  @override
  void popStep(TurnResult result, int step) => calls.add('pop$step');
  @override
  void colourUnlocked() => calls.add('unlock');
  @override
  void gameOver() => calls.add('gameOver');
  @override
  void previewPop(String id) => calls.add('preview:$id');
}

/// Lets every animation (turn, score tick, particles) finish.
Future<void> settle(WidgetTester tester) =>
    tester.pump(const Duration(seconds: 1));

BoardPainter painterOf(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((p) => p.painter)
    .whereType<BoardPainter>()
    .single;

/// Global position of the centre of a board cell.
Offset cellCentre(WidgetTester tester, Cell cell) {
  final g = painterOf(tester).geometry;
  final origin = tester.getTopLeft(find.byType(BoardView));
  return origin + g.cellRect(cell.col, cell.row).center;
}

String textOf(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(Key(key))).data!;

void main() {
  group('BoardGeometry', () {
    test('cellAt inverts cellRect', () {
      final g = BoardGeometry.fit(
        const Size(300, 800),
        columns: 4,
        rows: 20,
        devicePixelRatio: 3,
      );
      for (var c = 0; c < 4; c++) {
        for (var r = 0; r < 20; r++) {
          expect(g.cellAt(g.cellRect(c, r).center), Cell(c, r));
        }
      }
      expect(g.cellAt(g.previewRect(0).center), isNull);
      expect(g.cellAt(Offset(g.gridWidth + 1, g.gridTop + 1)), isNull);
    });

    test('fits the height: 20 rows plus preview and margins', () {
      final g = BoardGeometry.fit(
        const Size(1000, 800),
        columns: 4,
        rows: 20,
        devicePixelRatio: 1,
      );
      expect(g.size.height, lessThanOrEqualTo(800));
      expect(g.tile, 36); // 800 / 21.85 = 36.6, floored to whole pixels
    });
  });

  testWidgets('tapping a tile plays a turn and the preview tracks the engine', (
    tester,
  ) async {
    final controller = await pumpGame(tester);
    expect(painterOf(tester).state.nextRow, controller.state.nextRow);

    final island = findIsland(controller.state.board, const Cell(0, 0)).length;
    await tester.tapAt(cellCentre(tester, const Cell(0, 0)));
    await tester.pump();
    expect(controller.state.turn, 1);
    expect(textOf(tester, 'turn'), '1');

    await settle(tester);
    expect(textOf(tester, 'score'), '$island');
    expect(painterOf(tester).state, same(controller.state));
    expect(painterOf(tester).state.nextRow, controller.state.nextRow);
  });

  testWidgets('tapping an empty cell does nothing', (tester) async {
    final controller = await pumpGame(tester);
    final before = controller.state;
    await tester.tapAt(cellCentre(tester, const Cell(0, 15)));
    await tester.pump();
    expect(controller.state, same(before));
  });

  testWidgets('game over shows the result; play again is briefly inert', (
    tester,
  ) async {
    final controller = await pumpGame(tester);
    controller.debugReplaceState(debugFillBoard(controller.state, 20));
    await tester.pump();

    // Tap a single tile so the push overflows (most islands at the top
    // are small; pick the top-left tile).
    await tester.tapAt(cellCentre(tester, const Cell(0, 19)));
    await tester.pump();
    expect(controller.state.isOver, isTrue);
    expect(textOf(tester, 'finalScore'), '${controller.state.score}');
    final opacity = find.byType(AnimatedOpacity);
    expect(
      tester.widget<AnimatedOpacity>(opacity).opacity,
      0,
      reason: 'waits for the final turn to animate',
    );

    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.widget<AnimatedOpacity>(opacity).opacity, 1);
    await tester.tap(find.byKey(const Key('playAgain')), warnIfMissed: false);
    await tester.pump();
    expect(controller.state.isOver, isTrue, reason: 'still inert');

    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byKey(const Key('playAgain')));
    await tester.pump();
    expect(controller.state.isOver, isFalse);
    expect(controller.state.turn, 0);
    expect(find.text('GAME OVER'), findsNothing);
  });

  testWidgets('feedback fires in time with the animation', (tester) async {
    final fb = RecordingFeedback();
    final controller = await pumpGame(tester, feedback: fb);
    // Find a multi-step island so the wave has later steps.
    final start = [for (final (cell, _) in controller.state.board.tiles) cell]
        .firstWhere((c) => findIsland(controller.state.board, c).length >= 3);
    final island = findIsland(controller.state.board, start);
    final steps = island.last.step + 1;

    await tester.tapAt(cellCentre(tester, start));
    // The haptic and first pop fire on the touch itself, before any frame.
    expect(fb.calls, ['turn', 'pop0']);

    await settle(tester);
    expect(fb.calls, ['turn', for (var s = 0; s < steps; s++) 'pop$s']);
  });

  testWidgets('a tap mid-animation starts the next turn at once', (
    tester,
  ) async {
    final fb = RecordingFeedback();
    final controller = await pumpGame(tester, feedback: fb);
    await tester.tapAt(cellCentre(tester, const Cell(0, 0)));
    await tester.pump(const Duration(milliseconds: 30));

    // Mid-animation, the bottom row's tiles have barely moved, so tapping
    // where column 3's bottom tile is drawn hits it.
    final before = controller.state;
    await tester.tapAt(cellCentre(tester, const Cell(3, 1)));
    expect(controller.state.turn, 2);
    expect(identical(controller.state, before), isFalse);
    expect(fb.calls.where((c) => c == 'turn'), hasLength(2));
    await settle(tester);
  });

  testWidgets('game over plays the thud', (tester) async {
    final fb = RecordingFeedback();
    final controller = await pumpGame(tester, feedback: fb);
    controller.debugReplaceState(debugFillBoard(controller.state, 20));
    await tester.pump();
    await tester.tapAt(cellCentre(tester, const Cell(0, 19)));
    await settle(tester);
    expect(fb.calls, contains('gameOver'));
  });

  testWidgets('score ticks up to the new total', (tester) async {
    final controller = await pumpGame(tester);
    await tester.tapAt(cellCentre(tester, const Cell(0, 0)));
    await tester.pump();
    await settle(tester);
    expect(textOf(tester, 'score'), '${controller.state.score}');
  });
}
