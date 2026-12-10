import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/audio/sound_effects.dart';
import 'app/game_controller.dart';
import 'app/game_feedback.dart';
import 'ui/screens/game_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final sounds = SoundEffects();
  sounds.init(); // loads in the background; silent until ready
  runApp(
    IslandPopApp(
      controller: GameController(),
      feedback: DeviceFeedback(sounds),
    ),
  );
}

class IslandPopApp extends StatelessWidget {
  const IslandPopApp({
    super.key,
    required this.controller,
    this.feedback = const SilentFeedback(),
  });

  final GameController controller;
  final GameFeedback feedback;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Island Pop',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark),
      home: Scaffold(
        body: GameScreen(controller: controller, feedback: feedback),
      ),
    );
  }
}
