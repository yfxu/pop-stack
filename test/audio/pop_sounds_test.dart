import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pop_stack/app/audio/pop_sounds.dart';
import 'package:pop_stack/app/audio/sound_effects.dart';
import 'package:pop_stack/app/game_feedback.dart';
import 'package:pop_stack/app/persistence/settings.dart';
import 'package:pop_stack/engine/engine.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  devicePlaysChosenSound();
  test('every pop sound has a bundled sample', () {
    for (final s in PopSound.all) {
      expect(File(s.asset).existsSync(), isTrue, reason: s.asset);
    }
  });

  test('ids are unique and unknown ids fall back to Classic', () {
    expect(
      PopSound.all.map((s) => s.id).toSet(),
      hasLength(PopSound.all.length),
    );
    expect(PopSound.byId('nope'), same(PopSound.classic));
    expect(PopSound.byId(null), same(PopSound.classic));
  });

  test('samples are short enough for fast waves', () {
    for (final s in PopSound.all) {
      final bytes = File(s.asset).lengthSync() - 44; // 16-bit mono WAV
      final ms = bytes / 2 / 44100 * 1000;
      expect(ms, lessThanOrEqualTo(250), reason: s.id);
    }
  });
}

class _RecordingSounds extends SoundEffects {
  final played = <String>[];
  @override
  void pop(String id, {double speed = 1, double volume = 1}) => played.add(id);
}

void devicePlaysChosenSound() {
  test('the game pops with the chosen sound', () async {
    SharedPreferences.setMockInitialValues({'popSound': 'retro'});
    final settings = await Settings.load();
    final sounds = _RecordingSounds();
    final feedback = DeviceFeedback(sounds, settings);
    const engine = GameEngine();
    final (_, result) = engine.apply(
      engine.newGame(seed: 3),
      const TapTile(Cell(0, 0)),
    );
    feedback.popStep(result, 0);
    expect(sounds.played, ['retro']);

    settings.soundOn = false;
    feedback.popStep(result, 0);
    expect(sounds.played, hasLength(1));
  });
}
