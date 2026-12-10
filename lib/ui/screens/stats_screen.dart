import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/persistence/stats.dart';
import '../themes/game_theme.dart';
import '../widgets/flat_button.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.controller, required this.theme});

  final GameController controller;
  final GameTheme theme;

  @override
  Widget build(BuildContext context) {
    final s = controller.stats;
    return Scaffold(
      backgroundColor: theme.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(title: 'STATS', theme: theme),
            Expanded(
              child: s.gamesPlayed == 0
                  ? Center(
                      child: Text(
                        'No games yet.\nFinish one to see your stats.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: theme.textMuted, fontSize: 16),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      children: [
                        _grid(s),
                        const SizedBox(height: 28),
                        _label('TOP 10'),
                        const SizedBox(height: 8),
                        for (final (i, e) in s.topScores.indexed)
                          _topRow(i + 1, e),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _grid(Stats s) {
    final items = [
      ('High score', '${s.highScore}'),
      ('Average score', s.averageScore.toStringAsFixed(1)),
      ('Games played', '${s.gamesPlayed}'),
      ('Most turns', '${s.mostTurns}'),
      ('Biggest island', '${s.biggestIsland}'),
      ('Tiles popped', '${s.totalTilesPopped}'),
      ('Turns played', '${s.totalTurns}'),
      ('Last played', s.lastPlayed == null ? '–' : _date(s.lastPlayed!)),
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 2,
      crossAxisSpacing: 2,
      childAspectRatio: 1.6,
      children: [
        for (final (label, value) in items)
          ColoredBox(
            color: theme.boardBackground,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _label(label.toUpperCase()),
                  const SizedBox(height: 4),
                  FittedBox(
                    child: Text(
                      value,
                      style: TextStyle(
                        fontFamily: 'JetBrainsMono',
                        color: theme.text,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _topRow(int rank, ScoreEntry e) {
    final mono = TextStyle(
      fontFamily: 'JetBrainsMono',
      color: theme.text,
      fontSize: 18,
      fontWeight: FontWeight.w800,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text('$rank', style: mono.copyWith(color: theme.textMuted)),
          ),
          Text('${e.score}', style: mono),
          const SizedBox(width: 12),
          // Shrinks (with an ellipsis) before it can overflow, e.g. with
          // large system text.
          Expanded(
            child: Text(
              '${e.turns} turns · ${_date(e.date)}',
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: theme.textMuted, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String text) => Text(
    text,
    style: TextStyle(
      color: theme.textMuted,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.5,
    ),
  );

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String _date(DateTime d) {
    final l = d.toLocal();
    return '${_months[l.month - 1]} ${l.day}, ${l.year}';
  }
}
