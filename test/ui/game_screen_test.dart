import 'package:flutter_test/flutter_test.dart';
import 'package:island_pop/app/debug_tools.dart';
import 'package:island_pop/app/game_controller.dart';
import 'package:island_pop/engine/engine.dart';
import 'package:island_pop/main.dart';
import 'package:island_pop/ui/board/board_geometry.dart';
import 'package:island_pop/ui/board/board_view.dart';
import 'package:material_ui/material_ui.dart';

const phone = Size(390, 844);

Future<GameController> pumpGame(WidgetTester tester, {int seed = 7}) async {
  tester.view.physicalSize = phone * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final controller = GameController(seed: seed);
  await tester.pumpWidget(IslandPopApp(controller: controller));
  return controller;
}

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
    expect(find.text('GAME OVER'), findsOneWidget);
    expect(textOf(tester, 'finalScore'), '${controller.state.score}');

    await tester.tap(find.byKey(const Key('playAgain')));
    await tester.pump();
    expect(controller.state.isOver, isTrue, reason: 'still inert');

    await tester.pump(const Duration(milliseconds: 700));
    await tester.tap(find.byKey(const Key('playAgain')));
    await tester.pump();
    expect(controller.state.isOver, isFalse);
    expect(controller.state.turn, 0);
    expect(find.text('GAME OVER'), findsNothing);
  });
}
