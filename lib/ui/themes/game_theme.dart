import 'package:flutter/widgets.dart';

/// How light a theme's background is. The picker lists themes light to
/// dark, and there are four of each (checked by test/themes/palette_test.dart).
enum ThemeTone { light, mid, dark }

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
    required this.tone,
    this.tileShadow = const Color(0x38000000),
  });

  final String id, name;
  final Color background, boardBackground, dangerLine, text, textMuted;

  /// Exactly 7; index = Tile.colorIndex. The first 4 are the starting set,
  /// so they must be the most distinct, including for colour-blind players.
  final List<Color> tileColors;

  /// Drives the status bar and system UI.
  final Brightness brightness;

  final ThemeTone tone;

  /// The flat drop shadow under every tile (colour and opacity).
  final Color tileShadow;

  static GameTheme byId(String? id) =>
      all.firstWhere((t) => t.id == id, orElse: () => lime);

  /// Light, then mid, then dark: the picker's order.
  static const all = [
    paper, cloud, peach, lime, //
    slate, sage, clay, lavender, //
    ocean, sunset, midnight, highContrast,
  ];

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
    tone: ThemeTone.light,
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
    tone: ThemeTone.dark,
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
    tone: ThemeTone.light,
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
    tone: ThemeTone.dark,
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
    tone: ThemeTone.dark,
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
    tone: ThemeTone.dark,
    tileShadow: Color(0x80000000),
  );

  static const cloud = GameTheme(
    id: 'cloud',
    name: 'Cloud',
    background: Color(0xFFF4F6FA),
    boardBackground: Color(0xFFE2E7EF),
    dangerLine: Color(0xFFE5484D),
    text: Color(0xFF141923),
    textMuted: Color(0xFF5A6476),
    tileColors: [
      Color(0xFFE5484D), // red
      Color(0xFF1F6FEB), // blue
      Color(0xFFFFB000), // amber
      Color(0xFF141923), // ink
      Color(0xFFFF7AB6), // pink
      Color(0xFF0B3D91), // navy
      Color(0xFF7CC4FF), // sky
    ],
    brightness: Brightness.light,
    tone: ThemeTone.light,
  );

  static const peach = GameTheme(
    id: 'peach',
    name: 'Peach',
    background: Color(0xFFFFF0E6),
    boardBackground: Color(0xFFF6DCCB),
    dangerLine: Color(0xFFD7263D),
    text: Color(0xFF2B1A14),
    textMuted: Color(0xFF6E5246),
    tileColors: [
      Color(0xFFFF6B1A), // orange
      Color(0xFF2F5DA8), // blue
      Color(0xFF2B1A14), // cocoa
      Color(0xFFB9A3E8), // lilac
      Color(0xFFFF8FA3), // pink
      Color(0xFFA0522D), // sienna
      Color(0xFF1E2F5C), // navy
    ],
    brightness: Brightness.light,
    tone: ThemeTone.light,
  );

  static const slate = GameTheme(
    id: 'slate',
    name: 'Slate',
    background: Color(0xFFA3AEBE),
    boardBackground: Color(0xFF8E9AAB),
    dangerLine: Color(0xFFB3122B),
    text: Color(0xFF0E1218),
    textMuted: Color(0xFF2E3644),
    tileColors: [
      Color(0xFFFFD23F), // yellow
      Color(0xFFD7263D), // red
      Color(0xFF0E1218), // black
      Color(0xFF1F4FBF), // blue
      Color(0xFFFFFFFF), // white
      Color(0xFFFF8A3D), // orange
      Color(0xFF7FE3D4), // aqua
    ],
    brightness: Brightness.light,
    tone: ThemeTone.mid,
    tileShadow: Color(0x4D000000),
  );

  static const sage = GameTheme(
    id: 'sage',
    name: 'Sage',
    background: Color(0xFFA9BC9E),
    boardBackground: Color(0xFF94A889),
    dangerLine: Color(0xFF8C1C13),
    text: Color(0xFF141C12),
    textMuted: Color(0xFF34422F),
    tileColors: [
      Color(0xFFB5384A), // berry
      Color(0xFFF7F3E8), // cream
      Color(0xFF141C12), // ink
      Color(0xFF5E2A6E), // plum
      Color(0xFFFFC21A), // gold
      Color(0xFF1C6E8F), // blue-teal
      Color(0xFF2E4A1E), // forest
    ],
    brightness: Brightness.light,
    tone: ThemeTone.mid,
    tileShadow: Color(0x4D000000),
  );

  static const clay = GameTheme(
    id: 'clay',
    name: 'Clay',
    background: Color(0xFFD9A88A),
    boardBackground: Color(0xFFC6937A),
    dangerLine: Color(0xFF1F120C),
    text: Color(0xFF1F120C),
    textMuted: Color(0xFF4A2E22),
    tileColors: [
      Color(0xFF2F4F8F), // blue
      Color(0xFFFFF6EC), // cream
      Color(0xFF1F120C), // espresso
      Color(0xFF8E1F2F), // wine
      Color(0xFF2A7F62), // green
      Color(0xFF7EC8E3), // sky
      Color(0xFFB5E48C), // pistachio
    ],
    brightness: Brightness.light,
    tone: ThemeTone.mid,
    tileShadow: Color(0x4D000000),
  );

  static const lavender = GameTheme(
    id: 'lavender',
    name: 'Lavender',
    background: Color(0xFFADA2D8),
    boardBackground: Color(0xFF9A8EC8),
    dangerLine: Color(0xFF9E1030),
    text: Color(0xFF15102A),
    textMuted: Color(0xFF352B5C),
    tileColors: [
      Color(0xFFFFD23F), // yellow
      Color(0xFF1D4ED8), // blue
      Color(0xFFFFFFFF), // white
      Color(0xFF15102A), // ink
      Color(0xFF1E8F6E), // green
      Color(0xFFFF8A3D), // orange
      Color(0xFF5B1A6E), // plum
    ],
    brightness: Brightness.light,
    tone: ThemeTone.mid,
    tileShadow: Color(0x4D000000),
  );
}
