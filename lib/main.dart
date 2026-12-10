import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app/audio/sound_effects.dart';
import 'app/game_controller.dart';
import 'app/game_feedback.dart';
import 'app/persistence/game_storage.dart';
import 'app/persistence/settings.dart';
import 'ui/screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final sounds = SoundEffects();
  unawaited(sounds.init()); // loads in the background; silent until ready

  // Small local reads, done behind the system splash screen.
  final (settings, dir) = await (
    Settings.load(),
    getApplicationDocumentsDirectory(),
  ).wait;
  final storage = GameStorage(dir);
  final (stats, saved) = await (storage.loadStats(), storage.loadGame()).wait;

  runApp(
    IslandPopApp(
      controller: GameController(stats: stats, resume: saved, storage: storage),
      settings: settings,
      feedback: DeviceFeedback(sounds, settings),
    ),
  );
}

class IslandPopApp extends StatefulWidget {
  const IslandPopApp({
    super.key,
    required this.controller,
    required this.settings,
    this.feedback = const SilentFeedback(),
  });

  final GameController controller;
  final Settings settings;
  final GameFeedback feedback;

  @override
  State<IslandPopApp> createState() => _IslandPopAppState();
}

class _IslandPopAppState extends State<IslandPopApp> {
  /// Saves the game the moment the app leaves the screen, so a phone call
  /// or the system killing the app never loses a run.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onHide: widget.controller.saveNow,
    onPause: widget.controller.saveNow,
  );

  @override
  void initState() {
    super.initState();
    _lifecycle; // start listening
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Island Pop',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark),
      home: HomeScreen(
        controller: widget.controller,
        settings: widget.settings,
        feedback: widget.feedback,
      ),
    );
  }
}
