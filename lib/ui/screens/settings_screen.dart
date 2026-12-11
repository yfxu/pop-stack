import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/persistence/settings.dart';
import '../themes/game_theme.dart';
import '../widgets/flat_button.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    required this.settings,
    required this.theme,
  });

  final GameController controller;
  final Settings settings;
  final GameTheme theme;

  Future<void> _confirmReset(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.boardBackground,
        shape: const RoundedRectangleBorder(),
        title: Text('Reset stats?', style: TextStyle(color: theme.text)),
        content: Text(
          'This clears your high score, top 10 and every stat. '
          'It can’t be undone.',
          style: TextStyle(color: theme.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Cancel', style: TextStyle(color: theme.text)),
          ),
          TextButton(
            key: const Key('confirmReset'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Reset', style: TextStyle(color: theme.dangerLine)),
          ),
        ],
      ),
    );
    if (ok == true) {
      controller.resetStats();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Stats reset')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: theme.background,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScreenHeader(title: 'SETTINGS', theme: theme),
              _toggle(
                key: 'sound',
                title: 'Sound',
                value: settings.soundOn,
                onChanged: (v) => settings.soundOn = v,
              ),
              _toggle(
                key: 'haptics',
                title: 'Haptics',
                value: settings.hapticsOn,
                onChanged: (v) => settings.hapticsOn = v,
              ),
              _toggle(
                key: 'symbols',
                title: 'Tile symbols',
                subtitle: 'A shape on each colour, for colour-blind play',
                value: settings.tileSymbols,
                onChanged: (v) => settings.tileSymbols = v,
              ),
              const SizedBox(height: 32),
              Center(
                child: FlatButton(
                  key: const Key('resetStats'),
                  label: 'RESET STATS',
                  theme: theme,
                  onPressed: () => _confirmReset(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _toggle({
    required String key,
    required String title,
    String? subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      key: Key(key),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      title: Text(
        title,
        style: TextStyle(
          color: theme.text,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: subtitle == null
          ? null
          : Text(subtitle, style: TextStyle(color: theme.textMuted)),
      value: value,
      onChanged: onChanged,
      activeThumbColor: theme.background,
      activeTrackColor: theme.text,
      inactiveThumbColor: theme.textMuted,
      inactiveTrackColor: theme.boardBackground,
    );
  }
}
