import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/game_controller.dart';
import 'ui/screens/game_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(IslandPopApp(controller: GameController()));
}

class IslandPopApp extends StatelessWidget {
  const IslandPopApp({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Island Pop',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark),
      home: Scaffold(body: GameScreen(controller: controller)),
    );
  }
}
