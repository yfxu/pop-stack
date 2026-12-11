import 'package:flutter/widgets.dart';

/// A complete look for every screen. Tiles store a colour index, so
/// switching theme recolours everything instantly, mid-game included.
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
    this.tileShadow = const Color(0x38000000),
  });

  final String id, name;
  final Color background, boardBackground, dangerLine, text, textMuted;

  /// Exactly 7; index = Tile.colorIndex. The first 4 are the starting set,
  /// so they must be the most distinct, including for colour-blind players.
  final List<Color> tileColors;

  /// Drives the status bar and system UI.
  final Brightness brightness;

  /// The flat drop shadow under every tile (colour and opacity).
  final Color tileShadow;

  static GameTheme byId(String? id) =>
      all.firstWhere((t) => t.id == id, orElse: () => lime);

  static const all = [lime, midnight, paper, ocean, sunset, highContrast];

  static const lime = GameTheme(
    id: 'lime',
    name: 'Lime',
    background: Color(0xFFBDE34B),
    boardBackground: Color(0xFFA5CB35),
    dangerLine: Color(0xFF1C2610),
    text: Color(0xFF1C2610),
    textMuted: Color(0xFF45561F),
    tileColors: [
      Color(0xFF1F5FD6), // blue
      Color(0xFFE5484D), // red
      Color(0xFFFFFFFF), // white
      Color(0xFF7A3E12), // brown
      Color(0xFF11A3A6), // teal (5th, unlocks at turn 40)
      Color(0xFF1B2A6B), // navy (6th)
      Color(0xFF7FC8FF), // sky (7th)
    ],
    brightness: Brightness.light,
  );

  static const midnight = GameTheme(
    id: 'midnight',
    name: 'Midnight',
    background: Color(0xFF0B0D12),
    boardBackground: Color(0xFF181C25),
    dangerLine: Color(0xFFFF4D6D),
    text: Color(0xFFF2F4F8),
    textMuted: Color(0xFF8A93A6),
    tileColors: [
      Color(0xFFFF4D6D), // pink-red
      Color(0xFFFFD23F), // yellow
      Color(0xFF00C2FF), // cyan
      Color(0xFF2B44B8), // deep blue
      Color(0xFFB26BFF), // violet
      Color(0xFFF2F4F8), // white
      Color(0xFF9C4A1A), // amber-brown
    ],
    brightness: Brightness.dark,
    tileShadow: Color(0x80000000),
  );

  static const paper = GameTheme(
    id: 'paper',
    name: 'Paper',
    background: Color(0xFFF4F1EA),
    boardBackground: Color(0xFFE4DED1),
    dangerLine: Color(0xFFB8432F),
    text: Color(0xFF2A2620),
    textMuted: Color(0xFF6F675B),
    tileColors: [
      Color(0xFF2A2620), // ink
      Color(0xFF7E5A9B), // plum
      Color(0xFF5E8C61), // sage
      Color(0xFFD98BA6), // rose
      Color(0xFF8C5A2B), // brown
      Color(0xFF9BBF6A), // leaf
      Color(0xFF4A3A7A), // indigo
    ],
    brightness: Brightness.light,
  );

  static const ocean = GameTheme(
    id: 'ocean',
    name: 'Ocean',
    background: Color(0xFF0A1F33),
    boardBackground: Color(0xFF123049),
    dangerLine: Color(0xFFFF6B6B),
    text: Color(0xFFE8F4FF),
    textMuted: Color(0xFF7FA3C0),
    tileColors: [
      Color(0xFF5B4FE0), // indigo
      Color(0xFF2EE6C5), // aqua
      Color(0xFFB48CFF), // lavender
      Color(0xFFFF8A5C), // coral
      Color(0xFFF2F7FA), // foam
      Color(0xFFFFE066), // yellow
      Color(0xFF1FB5A0), // teal
    ],
    brightness: Brightness.dark,
    tileShadow: Color(0x80000000),
  );

  static const sunset = GameTheme(
    id: 'sunset',
    name: 'Sunset',
    background: Color(0xFF2B1531),
    boardBackground: Color(0xFF3F2147),
    dangerLine: Color(0xFFFFD166),
    text: Color(0xFFFFF1E6),
    textMuted: Color(0xFFC9A3B8),
    tileColors: [
      Color(0xFF8E5CFF), // violet
      Color(0xFFFFF1E6), // cream
      Color(0xFFFF3D7F), // magenta
      Color(0xFFFF8A00), // orange
      Color(0xFFB5651D), // rust
      Color(0xFFFF9ECF), // pink
      Color(0xFF4FA3FF), // blue
    ],
    brightness: Brightness.dark,
    tileShadow: Color(0x80000000),
  );

  /// Built from the Okabe–Ito and Tol colour-blind-safe palettes.
  static const highContrast = GameTheme(
    id: 'high-contrast',
    name: 'High contrast',
    background: Color(0xFF000000),
    boardBackground: Color(0xFF1C1C1C),
    dangerLine: Color(0xFFFFFFFF),
    text: Color(0xFFFFFFFF),
    textMuted: Color(0xFFBDBDBD),
    tileColors: [
      Color(0xFF56B4E9), // sky blue
      Color(0xFFF0E442), // yellow
      Color(0xFFD55E00), // vermillion
      Color(0xFF332288), // indigo
      Color(0xFF009E73), // bluish green
      Color(0xFFFFFFFF), // white
      Color(0xFF882255), // wine
    ],
    brightness: Brightness.dark,
    tileShadow: Color(0x80000000),
  );
}
