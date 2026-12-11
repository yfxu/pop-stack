import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pop_stack/app/audio/pop_sounds.dart';
import 'package:pop_stack/app/game_controller.dart';
import 'package:pop_stack/app/persistence/settings.dart';
import 'package:pop_stack/app/persistence/stats.dart';
import 'package:pop_stack/engine/engine.dart';
import 'package:pop_stack/main.dart';
import 'package:pop_stack/ui/screens/game_screen.dart';
import 'package:pop_stack/ui/board/board_view.dart';
import 'package:pop_stack/ui/screens/home_screen.dart';
import 'package:pop_stack/ui/themes/game_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game_screen_test.dart' show RecordingFeedback;

Future<(GameController, Settings)> pumpApp(
  WidgetTester tester, {
  GameController? controller,
}) async {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final settings = await Settings.load();
  final c = controller ?? GameController(seed: 7);
  await tester.pumpWidget(PopStackApp(controller: c, settings: settings));
  return (c, settings);
}

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('opens on the title screen with Play', (tester) async {
    await pumpApp(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('PLAY'), findsOneWidget);
    expect(find.byKey(const Key('homeBest')), findsNothing);
  });

  testWidgets('Play opens the game; Pause → Home → Resume keeps the game', (
    tester,
  ) async {
    final (c, _) = await pumpApp(tester);
    await tapKey(tester, 'play');
    expect(find.byType(GameScreen), findsOneWidget);

    c.tap(const Cell(0, 0));
    await tester.pumpAndSettle();
    final midGame = c.state;

    await tapKey(tester, 'pause');
    expect(find.text('PAUSED'), findsOneWidget);
    await tapKey(tester, 'home');
    expect(find.byType(GameScreen), findsNothing);
    expect(find.text('RESUME'), findsOneWidget);
    expect(find.text('Turn 1 · ${midGame.score} pts'), findsOneWidget);

    await tapKey(tester, 'play'); // now labelled Resume
    expect(c.state, same(midGame));
  });

  testWidgets('New game from the title screen starts fresh', (tester) async {
    final saved = const GameEngine().newGame(seed: 2).copyWith(turn: 9);
    final (c, _) = await pumpApp(
      tester,
      controller: GameController(resume: saved),
    );
    await tapKey(tester, 'newGame');
    expect(find.byType(GameScreen), findsOneWidget);
    expect(c.state.turn, 0);
  });

  testWidgets('back gesture pauses, then resumes', (tester) async {
    await pumpApp(tester);
    await tapKey(tester, 'play');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('PAUSED'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('PAUSED'), findsNothing);
    expect(find.byType(GameScreen), findsOneWidget);
  });

  testWidgets('Restart from pause starts a new game', (tester) async {
    final (c, _) = await pumpApp(tester);
    await tapKey(tester, 'play');
    c.tap(const Cell(0, 0));
    await tester.pumpAndSettle();
    await tapKey(tester, 'pause');
    await tapKey(tester, 'restart');
    expect(c.state.turn, 0);
    expect(find.text('PAUSED'), findsNothing);
  });

  testWidgets('stats screen shows totals and the top 10', (tester) async {
    final stats = const Stats().record(
      const GameEngine().newGame(seed: 1).copyWith(score: 321, turn: 30),
      DateTime(2026, 12, 9),
    );
    await pumpApp(tester, controller: GameController(seed: 1, stats: stats));
    expect(find.byKey(const Key('homeBest')), findsOneWidget);
    await tester.tap(find.text('Stats'));
    await tester.pumpAndSettle();
    expect(find.text('HIGH SCORE'), findsOneWidget);
    expect(find.text('321'), findsNWidgets(2)); // stat tile and top-10 row
    expect(find.textContaining('30 turns'), findsOneWidget);
  });

  testWidgets('settings toggle sound and haptics, and reset stats', (
    tester,
  ) async {
    final stats = const Stats(gamesPlayed: 4, highScore: 50);
    final (c, settings) = await pumpApp(
      tester,
      controller: GameController(seed: 1, stats: stats),
    );
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('sound')));
    await tester.pump();
    expect(settings.soundOn, isFalse);
    await tester.tap(find.byKey(const Key('haptics')));
    await tester.pump();
    expect(settings.hapticsOn, isFalse);

    await tapKey(tester, 'resetStats');
    await tapKey(tester, 'confirmReset');
    expect(c.stats.gamesPlayed, 0);
  });

  testWidgets('choosing a theme recolours the app and the game', (
    tester,
  ) async {
    final (_, settings) = await pumpApp(tester);
    Color homeBackground() =>
        tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor!;
    expect(homeBackground(), GameTheme.lime.background);

    await tester.tap(find.text('Themes'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('theme-midnight')),
      300,
    );
    await tester.ensureVisible(find.byKey(const Key('theme-midnight')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('theme-midnight')));
    await tester.pumpAndSettle();
    expect(settings.themeId, 'midnight');

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(homeBackground(), GameTheme.midnight.background);

    await tapKey(tester, 'play');
    final game = tester.widget<GameScreen>(find.byType(GameScreen));
    expect(game.theme, same(GameTheme.midnight));
  });

  testWidgets('tile symbols setting reaches the board', (tester) async {
    final (_, settings) = await pumpApp(tester);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('symbols')));
    await tester.pump();
    expect(settings.tileSymbols, isTrue);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapKey(tester, 'play');
    expect(tester.widget<BoardView>(find.byType(BoardView)).symbols, isTrue);
  });

  testWidgets('choosing a pop sound selects, saves and previews it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 667) * 3; // smallest phone
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final settings = await Settings.load();
    final feedback = RecordingFeedback();
    await tester.pumpWidget(
      PopStackApp(
        controller: GameController(seed: 1),
        settings: settings,
        feedback: feedback,
      ),
    );
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(PopSound.byId(settings.popSound), same(PopSound.classic));

    await tapKey(tester, 'pop-glass');
    expect(settings.popSound, 'glass');
    expect(feedback.calls, ['preview:glass']);
    expect((await Settings.load()).popSound, 'glass');
  });

  testWidgets('settings link to the open-source licences', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tapKey(tester, 'licences');
    expect(find.byType(LicensePage), findsOneWidget);
  });

  test('settings persist', () async {
    SharedPreferences.setMockInitialValues({});
    final a = await Settings.load();
    a.soundOn = false;
    a.themeId = 'paper';
    final b = await Settings.load();
    expect(b.soundOn, isFalse);
    expect(b.themeId, 'paper');
  });

  // Keeps the services import used for future key-event tests.
  test('services available', () => expect(SystemChrome, isNotNull));
}
