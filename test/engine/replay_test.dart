import 'dart:convert';
import 'dart:io';

import 'package:island_pop/engine/engine.dart';
import 'package:test/test.dart';

/// Stored replays must keep producing the same game. If a rule change is
/// meant to alter outcomes, re-record with `dart run tool/record_replays.dart`.
void main() {
  final files =
      Directory('test/engine/replays')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  test('fixtures exist', () => expect(files, isNotEmpty));

  for (final file in files) {
    test(file.uri.pathSegments.last, () {
      final json = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      final replay = Replay.fromJson(json['replay'] as Map<String, Object?>);
      final expected = json['expected'] as Map<String, Object?>;

      final state = replay.run(const GameEngine());
      expect(state.isOver, isTrue);
      expect(state.score, expected['score']);
      expect(state.turn, expected['turn']);
      expect(state.activeColors, expected['activeColors']);
      expect(jsonDecode(jsonEncode(state.toJson())), expected['finalState']);
    });
  }
}
