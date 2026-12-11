// Renders the app icon and launch images for Android and iOS from one
// drawing, using the game's own colours and tile shadow. Deterministic.
//
//   flutter test tool/make_icons.dart
//
// (Run through `flutter test` because it needs the Flutter engine to draw.)
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pop_stack/ui/board/tile_shadow.dart';
import 'package:pop_stack/ui/themes/game_theme.dart';

const theme = GameTheme.lime;

/// The art lives on Android's 108×108 adaptive-icon grid; launchers mask
/// it to a shape that always contains the central 66-unit circle, so
/// everything stays within ~33 units of the centre (54, 54).
const tile = 15.0;

/// Everything fits inside this radius around the centre.
const _safeRadius = 32.0;
const _blue = 0, _red = 1, _white = 2, _brown = 3;

/// (x, y, colour) of the resting tiles: a white 2-tile island along the
/// bottom, singles elsewhere, and nothing red left behind.
const _stack = [
  (30.0, 60.0, _blue), (45.0, 60.0, _white), (60.0, 60.0, _white), //
  (30.0, 45.0, _white), //
  (30.0, 30.0, _brown),
];

/// The popped island: two red tiles lifting off together, each with its
/// own direction and spin, above the white pair they sat on. (centre, angle)
const _flying = [(Offset(55, 46), 0.26), (Offset(73.5, 47.5), -0.22)];

enum Style { full, foreground, monochrome }

/// Draws the art in 108-unit space onto [canvas]. [full] fills the
/// background; [monochrome] draws plain white shapes with small gaps so the
/// tiles still read when the system tints them.
void drawArt(Canvas canvas, Style style) {
  final paint = Paint()..isAntiAlias = true;
  if (style == Style.full) {
    paint.color = theme.background;
    canvas.drawRect(const Rect.fromLTWH(0, 0, 108, 108), paint);
  }
  // Centre the art's bounding box on (54, 54) and scale it so its farthest
  // corner sits on the 33-unit safe circle.
  final corners = [
    for (final t in _stack)
      for (final (dx, dy) in [(0.0, 0.0), (1.0, 0.0), (0.0, 1.0), (1.0, 1.0)])
        Offset(t.$1 + dx * tile, t.$2 + dy * tile),
    for (final (c, a) in _flying)
      for (final k in [1, 3, 5, 7])
        c + Offset.fromDirection(a + k * pi / 4, tile / sqrt2),
  ];
  final box = Rect.fromPoints(
    Offset(
      corners.map((p) => p.dx).reduce(min),
      corners.map((p) => p.dy).reduce(min),
    ),
    Offset(
      corners.map((p) => p.dx).reduce(max),
      corners.map((p) => p.dy).reduce(max),
    ),
  );
  final reach = corners.map((p) => (p - box.center).distance).reduce(max);
  canvas.save();
  canvas.translate(54, 54);
  canvas.scale(_safeRadius / reach);
  canvas.translate(-box.center.dx, -box.center.dy);
  Rect rectOf((double, double, int) t) => Rect.fromLTWH(t.$1, t.$2, tile, tile);
  const square = Rect.fromLTWH(-tile / 2, -tile / 2, tile, tile);
  void drawFlying(Offset centre, double angle, Rect rect) {
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.rotate(angle);
    canvas.drawRect(rect, paint);
    canvas.restore();
  }

  if (style == Style.monochrome) {
    paint.color = const Color(0xFFFFFFFF);
    for (final t in _stack) {
      canvas.drawRect(rectOf(t).deflate(1), paint);
    }
    for (final (c, a) in _flying) {
      drawFlying(c, a, square.deflate(1));
    }
    canvas.restore();
    return;
  }

  const shadow = Offset(1.6, 1.6);
  TileShadow.drawFlat(
    canvas,
    const Rect.fromLTWH(0, 0, 108, 108),
    theme.tileShadow,
    shadow,
    [for (final t in _stack) (rectOf(t).inflate(0.3), 1.0)],
  );
  for (final t in _stack) {
    paint.color = theme.tileColors[t.$3];
    // A hair of overlap hides anti-aliasing seams between neighbours.
    canvas.drawRect(rectOf(t).inflate(0.3), paint);
  }
  // Flying tiles sit higher, so their shadows fall further away.
  for (final (c, a) in _flying) {
    paint.color = theme.tileShadow;
    drawFlying(c + shadow * 1.6, a, square);
    paint.color = theme.tileColors[_red];
    drawFlying(c, a, square);
  }
  canvas.restore();
}

/// Renders [px]×[px] showing the [view] square of the 108-unit art.
/// [cornerRadius] (fraction of size) rounds a full icon's corners.
Future<List<int>> render(
  int px,
  Style style, {
  Rect view = const Rect.fromLTWH(0, 0, 108, 108),
  double cornerRadius = 0,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  if (cornerRadius > 0) {
    canvas.clipRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, px.toDouble(), px.toDouble()),
        Radius.circular(px * cornerRadius),
      ),
    );
  }
  canvas.scale(px / view.width);
  canvas.translate(-view.left, -view.top);
  drawArt(canvas, style);
  final image = await recorder.endRecording().toImage(px, px);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

Future<void> write(String path, Future<List<int>> png) async {
  final f = File(path)..parent.createSync(recursive: true);
  f.writeAsBytesSync(await png);
  stdout.writeln(path);
}

/// Full icons zoom in on the art (launchers don't mask legacy/iOS icons
/// as tightly as adaptive ones).
const fullView = Rect.fromLTWH(17, 17, 74, 74);

void main() {
  testWidgets('make icons', (tester) async {
    await tester.runAsync(() async {
      const res = 'android/app/src/main/res';
      const densities = {
        'mdpi': 1.0,
        'hdpi': 1.5,
        'xhdpi': 2.0,
        'xxhdpi': 3.0,
        'xxxhdpi': 4.0,
      };
      for (final MapEntry(key: d, value: scale) in densities.entries) {
        // Adaptive layers (Android 8+), 108 dp.
        final adaptive = (108 * scale).round();
        await write(
          '$res/mipmap-$d/ic_launcher_foreground.png',
          render(adaptive, Style.foreground),
        );
        await write(
          '$res/mipmap-$d/ic_launcher_monochrome.png',
          render(adaptive, Style.monochrome),
        );
        // Legacy icon (Android 7), 48 dp.
        await write(
          '$res/mipmap-$d/ic_launcher.png',
          render(
            (48 * scale).round(),
            Style.full,
            view: fullView,
            cornerRadius: 0.16,
          ),
        );
      }

      // iOS: every size listed in the asset catalogue, opaque, square
      // (iOS rounds the corners itself).
      const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
      final name = RegExp(r'Icon-App-([\d.]+)x[\d.]+@(\d)x\.png');
      for (final f in Directory(ios).listSync().whereType<File>()) {
        final m = name.firstMatch(f.path);
        if (m == null) continue;
        final px = (double.parse(m[1]!) * int.parse(m[2]!)).round();
        await write(f.path, render(px, Style.full, view: fullView));
      }

      // iOS launch image: the art alone, centred on the Lime background
      // set in LaunchScreen.storyboard. 120 pt.
      const launch = 'ios/Runner/Assets.xcassets/LaunchImage.imageset';
      for (final (suffix, s) in [('', 1), ('@2x', 2), ('@3x', 3)]) {
        await write(
          '$launch/LaunchImage$suffix.png',
          render(120 * s, Style.foreground),
        );
      }
    });
  });
}
