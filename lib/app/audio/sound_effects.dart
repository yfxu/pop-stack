import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import 'pop_sounds.dart';

/// Low-latency sound effects. Loads in the background; until it is ready,
/// or if audio fails to start, every call is a silent no-op.
class SoundEffects {
  final _pops = <String, AudioSource>{};
  AudioSource? _thud, _chime;

  bool get isReady => _pops.isNotEmpty;

  Future<void> init() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        // Ambient: obeys the silent switch and mixes with the player's music.
        final session = await AudioSession.instance;
        await session.configure(
          const AudioSessionConfiguration(
            avAudioSessionCategory: AVAudioSessionCategory.ambient,
          ),
        );
      }
      final soloud = SoLoud.instance;
      // ~23 ms buffer: half the default latency, still safe on low-end phones.
      await soloud.init(bufferSize: 1024, channels: Channels.mono);
      // All pop variants are tiny (5–18 KB), so load them all up front and
      // switching is instant.
      final pops = {
        for (final s in PopSound.all) s.id: await soloud.loadAsset(s.asset),
      };
      _thud = await soloud.loadAsset('assets/sounds/thud.wav');
      _chime = await soloud.loadAsset('assets/sounds/chime.wav');
      _pops.addAll(pops);
    } catch (e, st) {
      debugPrint('Sound disabled: $e\n$st');
    }
  }

  /// Plays pop sound [id]. [speed] shifts pitch (1 = original).
  void pop(String id, {double speed = 1, double volume = 1}) => _play(
    _pops[id] ?? _pops[PopSound.classic.id],
    speed: speed,
    volume: volume,
  );

  void thud() => _play(_thud, volume: 0.9);

  void chime() => _play(_chime, volume: 0.6);

  void _play(AudioSource? source, {double speed = 1, double volume = 1}) {
    if (source == null) return;
    try {
      final soloud = SoLoud.instance;
      if (speed == 1) {
        soloud.play(source, volume: volume);
      } else {
        // Start paused so the first samples already play at the new pitch.
        final h = soloud.play(source, volume: volume, paused: true);
        soloud.setRelativePlaySpeed(h, speed);
        soloud.setPause(h, false);
      }
    } catch (e) {
      debugPrint('Sound failed: $e');
    }
  }
}
