import 'modifiers.dart';
import 'rng.dart';

/// Generates one new row of colour indices: each tile uniform over the
/// active colours, then passed through any modifiers' `generateRow` hooks.
List<int> generateRow({
  required Rng rng,
  required int width,
  required int activeColors,
  required int turn,
  List<Modifier> modifiers = const [],
}) {
  var row = List<int>.generate(width, (_) => rng.nextInt(activeColors));
  final info = RowInfo(turn: turn, activeColors: activeColors);
  for (final m in modifiers) {
    row = m.generateRow(row, info);
  }
  return List.unmodifiable(row);
}
