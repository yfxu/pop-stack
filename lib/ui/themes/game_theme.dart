import 'package:flutter/widgets.dart';

/// A complete look for the game screen. Tiles store a colour index, so
/// switching theme recolours everything instantly.
class GameTheme {
  const GameTheme({
    required this.id,
    required this.name,
    required this.background,
    required this.boardBackground,
    required this.dangerLine,
    required this.text,
    required this.textMuted,
    required this.tileColors,
    required this.brightness,
  });

  final String id, name;
  final Color background, boardBackground, dangerLine, text, textMuted;

  /// Exactly 7; index = Tile.colorIndex. The first 4 are the starting set.
  final List<Color> tileColors;
  final Brightness brightness;

  /// Milestone 2 placeholder: plain, clearly separated colours. The real
  /// theme set arrives in milestone 4.
  static const plain = GameTheme(
    id: 'plain',
    name: 'Plain',
    background: Color(0xFF17191D),
    boardBackground: Color(0xFF24272D),
    dangerLine: Color(0xFFE5484D),
    text: Color(0xFFF2F3F5),
    textMuted: Color(0xFF8B9099),
    tileColors: [
      Color(0xFFE5484D), // red
      Color(0xFFFFC53D), // yellow
      Color(0xFF30A46C), // green
      Color(0xFF3E63DD), // blue
      Color(0xFF8E4EC6), // purple (5th, unlocks at turn 40)
      Color(0xFFF76B15), // orange (6th)
      Color(0xFFE6E8EB), // white (7th)
    ],
    brightness: Brightness.dark,
  );
}
