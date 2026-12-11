import 'dart:math';

import 'package:flutter/widgets.dart';

/// Colour maths for checking theme palettes (used by tests and
/// tool/palette_report.dart, never at runtime).
///
/// Distances are in OKLab ×100, a perceptual space where ~2 is a just
/// noticeable difference. Colour-vision deficiencies are simulated with the
/// Machado et al. (2009) matrices at full severity.
enum Vision { normal, protanopia, deuteranopia, tritanopia }

const _machado = {
  Vision.protanopia: [
    [0.152286, 1.052583, -0.204868],
    [0.114503, 0.786281, 0.099216],
    [-0.003882, -0.048116, 1.051998],
  ],
  Vision.deuteranopia: [
    [0.367322, 0.860646, -0.227968],
    [0.280085, 0.672501, 0.047413],
    [-0.011820, 0.042940, 0.968881],
  ],
  Vision.tritanopia: [
    [1.255528, -0.076749, -0.178779],
    [-0.078411, 0.930809, 0.147602],
    [0.004733, 0.691367, 0.303900],
  ],
};

double _toLinear(double c) =>
    c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4).toDouble();

List<double> _linearRgb(Color c) => [
  _toLinear(c.r),
  _toLinear(c.g),
  _toLinear(c.b),
];

List<double> _simulate(List<double> rgb, Vision v) {
  final m = _machado[v];
  if (m == null) return rgb;
  return [
    for (final row in m)
      (row[0] * rgb[0] + row[1] * rgb[1] + row[2] * rgb[2]).clamp(0.0, 1.0),
  ];
}

/// OKLab (L, a, b) of [c] as seen with [vision].
List<double> oklab(Color c, [Vision vision = Vision.normal]) {
  final rgb = _simulate(_linearRgb(c), vision);
  final (r, g, b) = (rgb[0], rgb[1], rgb[2]);
  double cbrt(double x) => x <= 0 ? 0 : pow(x, 1 / 3).toDouble();
  final l = cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
  final m = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
  final s = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
  return [
    0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
    1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
    0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
  ];
}

/// Perceptual distance between two colours (OKLab ×100).
double colorDistance(Color a, Color b, [Vision vision = Vision.normal]) {
  final x = oklab(a, vision), y = oklab(b, vision);
  return 100 *
      sqrt(pow(x[0] - y[0], 2) + pow(x[1] - y[1], 2) + pow(x[2] - y[2], 2));
}

/// Smallest distance between any two of [colors], and which pair.
(double, int, int) minPairDistance(
  List<Color> colors, [
  Vision vision = Vision.normal,
]) {
  var best = (double.infinity, -1, -1);
  for (var i = 0; i < colors.length; i++) {
    for (var j = i + 1; j < colors.length; j++) {
      final d = colorDistance(colors[i], colors[j], vision);
      if (d < best.$1) best = (d, i, j);
    }
  }
  return best;
}

/// WCAG 2 contrast ratio (1–21).
double contrastRatio(Color a, Color b) {
  double lum(Color c) {
    final rgb = _linearRgb(c);
    return 0.2126 * rgb[0] + 0.7152 * rgb[1] + 0.0722 * rgb[2];
  }

  final (la, lb) = (lum(a), lum(b));
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}
