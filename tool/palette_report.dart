// Prints how distinguishable each theme's tile colours are, with normal
// vision and the three main colour-vision deficiencies.
//
//   dart run tool/palette_report.dart
// ignore_for_file: avoid_print
import 'package:island_pop/ui/themes/game_theme.dart';
import 'package:island_pop/ui/themes/palette_check.dart';

void main() {
  for (final t in GameTheme.all) {
    print('${t.name}:');
    for (final v in Vision.values) {
      final (all, i, j) = minPairDistance(t.tileColors, v);
      final (start, si, sj) = minPairDistance(t.tileColors.sublist(0, 4), v);
      var vsBoard = double.infinity;
      for (final c in t.tileColors) {
        final d = colorDistance(c, t.boardBackground, v);
        if (d < vsBoard) vsBoard = d;
      }
      print(
        '  ${v.name.padRight(13)} all 7: ${all.toStringAsFixed(1).padLeft(5)} '
        '($i,$j)  first 4: ${start.toStringAsFixed(1).padLeft(5)} ($si,$sj)  '
        'vs board: ${vsBoard.toStringAsFixed(1)}',
      );
    }
    print(
      '  text contrast ${contrastRatio(t.text, t.background).toStringAsFixed(1)}, '
      'muted ${contrastRatio(t.textMuted, t.background).toStringAsFixed(1)}',
    );
  }
}
