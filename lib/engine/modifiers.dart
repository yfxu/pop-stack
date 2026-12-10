import 'island.dart';
import 'pipeline.dart';

/// What a `generateRow` hook knows about the row being made.
class RowInfo {
  const RowInfo({required this.turn, required this.activeColors});

  final int turn;
  final int activeColors;
}

/// A temporary rule change that hooks into the turn pipeline (the seam for
/// future power-ups). Every hook is optional: the defaults change nothing.
///
/// Modifiers must be immutable and serialisable: [toJson] plus a decoder
/// registered under [type] in a [ModifierRegistry], so saved games survive.
abstract class Modifier {
  const Modifier();

  /// Stable id used for serialisation.
  String get type;

  /// The modifier's own fields (the registry adds `type`).
  Map<String, Object?> toJson() => const {};

  /// Change which cells get popped.
  List<WaveCell> selectCells(TurnContext ctx, List<WaveCell> proposed) =>
      proposed;

  /// Return false to skip this turn's row push.
  bool shouldPushRow(TurnContext ctx) => true;

  /// Alter a freshly generated row of colour indices.
  List<int> generateRow(List<int> row, RowInfo info) => row;

  /// Change the points for a clear.
  int scorePoints(TurnContext ctx, int points) => points;

  /// Called after every turn that does not end the game. Return the
  /// modifier to keep (e.g. with a lower counter) or null to expire it.
  Modifier? onTurnEnd(TurnContext ctx) => this;
}

typedef ModifierDecoder = Modifier Function(Map<String, Object?> json);

/// Maps modifier type ids to decoders for loading saved games.
class ModifierRegistry {
  const ModifierRegistry([this.decoders = const {}]);

  final Map<String, ModifierDecoder> decoders;

  Map<String, Object?> encode(Modifier m) => {...m.toJson(), 'type': m.type};

  Modifier decode(Map<String, Object?> json) {
    final type = json['type'] as String;
    final decoder = decoders[type];
    if (decoder == null) {
      throw FormatException('Unknown modifier type "$type"');
    }
    return decoder(json);
  }
}
