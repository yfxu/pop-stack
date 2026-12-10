import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/debug_tools.dart';
import '../../app/game_controller.dart';

/// Debug and profile builds only: set the seed, jump to a colour-unlock turn, or fill
/// the board to reach game over quickly.
void showDebugSheet(BuildContext context, GameController controller) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => _DebugSheet(controller: controller),
  );
}

class _DebugSheet extends StatefulWidget {
  const _DebugSheet({required this.controller});

  final GameController controller;

  @override
  State<_DebugSheet> createState() => _DebugSheetState();
}

class _DebugSheetState extends State<_DebugSheet> {
  final _seed = TextEditingController();

  @override
  void dispose() {
    _seed.dispose();
    super.dispose();
  }

  void _apply(void Function() action) {
    action();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final s = c.state;
    final config = c.engine.config;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(
              'Seed ${s.seed} · turn ${s.turn} · '
              '${s.activeColors} colours · score ${s.score}',
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _seed,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Seed',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () => _apply(
                    () => c.newGame(seed: int.tryParse(_seed.text) ?? s.seed),
                  ),
                  child: const Text('New game'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('Jump to turn (just before each unlock)'),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                for (final t in config.colorUnlockTurns)
                  OutlinedButton(
                    onPressed: () => _apply(
                      () => c.debugReplaceState(
                        debugJumpToTurn(s, config, t - 1),
                      ),
                    ),
                    child: Text('${t - 1}'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () =>
                      _apply(() => c.debugReplaceState(debugFillBoard(s, 18))),
                  child: const Text('Fill to 18 rows'),
                ),
                OutlinedButton(
                  onPressed: () => _apply(
                    () => c.debugReplaceState(debugFillBoard(s, config.height)),
                  ),
                  child: const Text('Fill to top'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
