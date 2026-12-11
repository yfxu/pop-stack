import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';

import '../engine/engine.dart';
import 'audio/pop_sounds.dart';
import 'audio/sound_effects.dart';
import 'persistence/settings.dart';

/// Sound and haptics for game events. The board animation calls these in
/// time with what is on screen.
abstract class GameFeedback {
  /// A turn was accepted (called the instant the finger lands).
  void turnStarted(TurnResult result);

  /// One wave step of a pop is starting.
  void popStep(TurnResult result, int step);

  void colourUnlocked();

  void gameOver();

  /// Plays a short sample of pop sound [id] (the sound picker).
  void previewPop(String id);
}

/// For tests and anywhere feedback is unwanted.
class SilentFeedback implements GameFeedback {
  const SilentFeedback();
  @override
  void turnStarted(TurnResult result) {}
  @override
  void popStep(TurnResult result, int step) {}
  @override
  void colourUnlocked() {}
  @override
  void gameOver() {}
  @override
  void previewPop(String id) {}
}

class DeviceFeedback implements GameFeedback {
  DeviceFeedback(this.sounds, this.settings);

  final SoundEffects sounds;
  final Settings settings;

  bool get soundOn => settings.soundOn;
  bool get hapticsOn => settings.hapticsOn;

  /// Islands this big get a heavier haptic.
  static const bigIsland = 8;

  @override
  void turnStarted(TurnResult result) {
    if (!hapticsOn) return;
    if (result.popped.length >= bigIsland) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.lightImpact();
    }
  }

  @override
  void popStep(TurnResult result, int step) {
    if (!soundOn) return;
    final size = result.popped.length;
    // Bigger islands pop higher, and pitch climbs through the wave. A small
    // per-turn detune keeps repeated pops from sounding mechanical.
    final sizeLift = 0.035 * min(size - 1, 16);
    final waveLift = 0.03 * min(step, 12);
    final detune = ((result.popped.first.tile.id * 37) % 7 - 3) * 0.008;
    // Many tiles on one step: a touch louder, never clipping.
    final onStep = result.popped.where((p) => p.step == step).length;
    sounds.pop(
      PopSound.byId(settings.popSound).id,
      speed: 1 + sizeLift + waveLift + detune,
      volume: min(1.0, 0.6 + 0.1 * onStep),
    );
  }

  @override
  void colourUnlocked() {
    if (soundOn) sounds.chime();
  }

  @override
  void gameOver() {
    if (soundOn) sounds.thud();
    if (hapticsOn) HapticFeedback.vibrate();
  }

  /// Three rising pops, like a small island's wave, so the sound is heard
  /// as it plays in a game. Plays even with sound off: the player asked.
  @override
  void previewPop(String id) {
    for (var i = 0; i < 3; i++) {
      Timer(Duration(milliseconds: 90 * i), () {
        sounds.pop(id, speed: 1 + 0.07 * i, volume: 0.8);
      });
    }
  }
}
