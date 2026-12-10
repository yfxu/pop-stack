import 'package:flutter/widgets.dart';

/// The score, set sideways. On a gain it ticks up and gives a short scale
/// bump; a new gain mid-tick continues from the number on screen.
class ScoreCounter extends StatefulWidget {
  const ScoreCounter({super.key, required this.score, required this.style});

  final int score;
  final TextStyle style;

  static const tickDuration = Duration(milliseconds: 220);
  static const bumpScale = 0.14;

  @override
  State<ScoreCounter> createState() => _ScoreCounterState();
}

class _ScoreCounterState extends State<ScoreCounter>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: ScoreCounter.tickDuration,
  );
  late int _from = widget.score;

  int get _shown {
    final t = Curves.easeOut.transform(_controller.value);
    return (_from + (widget.score - _from) * t).round();
  }

  @override
  void didUpdateWidget(ScoreCounter old) {
    super.didUpdateWidget(old);
    if (widget.score == old.score) return;
    if (widget.score < old.score) {
      // New game: no count-down, just show it.
      _from = widget.score;
      _controller.value = 1;
      return;
    }
    _from = _controller.isAnimating
        ? (_from +
                  (old.score - _from) *
                      Curves.easeOut.transform(_controller.value))
              .round()
        : old.score;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        // Bump: up fast, settle back over the tick.
        final v = _controller.isAnimating ? _controller.value : 1.0;
        final bump = v < 0.25 ? v / 0.25 : 1 - (v - 0.25) / 0.75;
        return Transform.scale(
          scale: 1 + ScoreCounter.bumpScale * bump,
          child: RotatedBox(
            quarterTurns: 1,
            child: Text(
              '${_controller.isAnimating ? _shown : widget.score}',
              key: const Key('score'),
              maxLines: 1,
              style: widget.style,
            ),
          ),
        );
      },
    );
  }
}
