// Synthesises the game's sound effects into assets/sounds/ as 16-bit mono
// WAV files. Deterministic: re-running produces identical files.
//
//   dart run tool/make_sounds.dart
//
// The game varies pitch at playback (bigger islands pop higher), so each
// effect needs only one sample.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const sampleRate = 44100;

void main() {
  Directory('assets/sounds').createSync(recursive: true);
  _write('pop', _pop());
  _write('thud', _thud());
  _write('chime', _chime());
}

/// Short, dry pop: a fast downward pitch sweep with a tiny noise click on
/// the attack. ~60 ms.
List<double> _pop() {
  final noise = _Noise(1);
  return _render(0.060, (t, phase) {
    final env = _attack(t, 0.0015) * exp(-t / 0.013);
    final freq = 380 + 780 * exp(-t / 0.010);
    final body = sin(phase(freq));
    final click = t < 0.003 ? noise.next() * (1 - t / 0.003) * 0.5 : 0.0;
    return (body * 0.9 + click) * env;
  });
}

/// Low, soft thud for game over. ~400 ms.
List<double> _thud() {
  final noise = _Noise(2);
  var lp = 0.0;
  return _render(0.40, (t, phase) {
    final env = _attack(t, 0.004) * exp(-t / 0.09);
    final freq = 48 + 40 * exp(-t / 0.05);
    lp += (noise.next() - lp) * 0.05; // low-passed rumble
    return (sin(phase(freq)) * 0.95 + lp * 0.6 * exp(-t / 0.03)) * env;
  });
}

/// Gentle two-note chime (a rising fifth) for a colour unlock. ~550 ms.
List<double> _chime() {
  final a = _Osc(), b = _Osc(), a2 = _Osc(), b2 = _Osc();
  return _render(0.55, (t, _) {
    final first = _attack(t, 0.004) * exp(-t / 0.16);
    final t2 = t - 0.09;
    final second = t2 < 0 ? 0.0 : _attack(t2, 0.004) * exp(-t2 / 0.20);
    return (sin(a.step(880)) + 0.25 * sin(a2.step(1760))) * first * 0.45 +
        (sin(b.step(1318.5)) + 0.25 * sin(b2.step(2637))) * second * 0.45;
  });
}

// --- helpers ---------------------------------------------------------------

double _attack(double t, double len) => t >= len ? 1 : t / len;

/// Renders [seconds] of audio. [f] gets the time and a phase accumulator
/// for a single sweeping oscillator.
List<double> _render(
  double seconds,
  double Function(double t, double Function(double) phase) f,
) {
  final n = (seconds * sampleRate).round();
  final osc = _Osc();
  final out = List<double>.filled(n, 0);
  for (var i = 0; i < n; i++) {
    out[i] = f(i / sampleRate, osc.step);
  }
  // Short fade-out so the tail never clicks.
  final fade = (0.004 * sampleRate).round();
  for (var i = 0; i < fade; i++) {
    out[n - 1 - i] *= i / fade;
  }
  return out;
}

class _Osc {
  double _phase = 0;
  double step(double freq) {
    _phase += 2 * pi * freq / sampleRate;
    if (_phase > 2 * pi) _phase -= 2 * pi;
    return _phase;
  }
}

/// Deterministic white noise in [-1, 1].
class _Noise {
  _Noise(this._s);
  int _s;
  double next() {
    _s = (_s * 1103515245 + 12345) & 0x7fffffff;
    return _s / 0x3fffffff - 1;
  }
}

void _write(String name, List<double> samples) {
  final peak = samples.fold<double>(0, (m, s) => max(m, s.abs()));
  final gain = 0.89 / peak; // normalise to about -1 dBFS
  final data = ByteData(44 + samples.length * 2);
  void str(int o, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(o + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  data.setUint32(4, 36 + samples.length * 2, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little); // PCM
  data.setUint16(22, 1, Endian.little); // mono
  data.setUint32(24, sampleRate, Endian.little);
  data.setUint32(28, sampleRate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  str(36, 'data');
  data.setUint32(40, samples.length * 2, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    final v = (samples[i] * gain * 32767).round().clamp(-32768, 32767);
    data.setInt16(44 + i * 2, v, Endian.little);
  }
  final file = File('assets/sounds/$name.wav')
    ..writeAsBytesSync(data.buffer.asUint8List());
  stdout.writeln(
    '${file.path}: ${(samples.length / sampleRate * 1000).round()} ms',
  );
}
