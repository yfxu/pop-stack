import 'package:flutter_test/flutter_test.dart';
import 'package:island_pop/ui/themes/game_theme.dart';
import 'package:island_pop/ui/themes/palette_check.dart';

/// Every theme must keep its tiles distinguishable, for normal vision and
/// simulated protanopia, deuteranopia and tritanopia. Distances are OKLab
/// ×100 (~2 is a just-noticeable difference). Tiles sit flush with no gap,
/// so neighbouring colours get no separator to help.
///
/// To explore changes, run `dart run tool/palette_report.dart`.
void main() {
  const cvd = [Vision.protanopia, Vision.deuteranopia, Vision.tritanopia];

  test('theme ids are unique and lookup falls back to Lime', () {
    final ids = GameTheme.all.map((t) => t.id).toSet();
    expect(ids, hasLength(GameTheme.all.length));
    expect(GameTheme.byId('nope'), same(GameTheme.lime));
    expect(GameTheme.byId(null), same(GameTheme.lime));
  });

  for (final t in GameTheme.all) {
    group(t.name, () {
      final hc = t == GameTheme.highContrast;
      final tiles = t.tileColors;
      final start = tiles.sublist(0, 4);

      test('has 7 opaque tile colours', () {
        expect(tiles, hasLength(7));
        expect(tiles.every((c) => c.a == 1), isTrue);
      });

      test('starting 4 colours are clearly distinct for everyone', () {
        expect(minPairDistance(start).$1, greaterThanOrEqualTo(17));
        for (final v in cvd) {
          expect(
            minPairDistance(start, v).$1,
            greaterThanOrEqualTo(10),
            reason: v.name,
          );
        }
      });

      test('all 7 colours stay distinct', () {
        expect(minPairDistance(tiles).$1, greaterThanOrEqualTo(hc ? 17 : 13));
        for (final v in cvd) {
          expect(
            minPairDistance(tiles, v).$1,
            greaterThanOrEqualTo(hc ? 10 : 7.5),
            reason: v.name,
          );
        }
      });

      test('every tile stands out from the board', () {
        for (final c in tiles) {
          expect(colorDistance(c, t.boardBackground), greaterThanOrEqualTo(15));
          for (final v in cvd) {
            expect(
              colorDistance(c, t.boardBackground, v),
              greaterThanOrEqualTo(9),
              reason: v.name,
            );
          }
        }
      });

      test('text is readable', () {
        expect(contrastRatio(t.text, t.background), greaterThanOrEqualTo(7));
        expect(
          contrastRatio(t.textMuted, t.background),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrastRatio(t.text, t.boardBackground),
          greaterThanOrEqualTo(4.5),
        );
      });
    });
  }
}
