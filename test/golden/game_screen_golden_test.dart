import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:island_pop/app/debug_tools.dart';
import 'package:island_pop/app/game_controller.dart';
import 'package:island_pop/engine/engine.dart';
import 'package:island_pop/main.dart';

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
      await tester.pumpWidget(IslandPopApp(controller: controller));
      await expectLater(
        find.byType(IslandPopApp),
        matchesGoldenFile('goldens/game_$name.png'),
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
    await tester.pumpWidget(IslandPopApp(controller: controller));
    // Overlay waits for the last turn, then fades in.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    await expectLater(
      find.byType(IslandPopApp),
      matchesGoldenFile('goldens/game_over.png'),
    );
  });
}
