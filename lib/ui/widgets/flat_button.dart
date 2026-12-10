import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../themes/game_theme.dart';

/// Square, flat button matching the tiles. Primary buttons are filled;
/// secondary ones are outlined. Unlike the board, menu buttons fire on a
/// normal tap (finger up), so a stray touch while scrolling never triggers
/// them.
class FlatButton extends StatelessWidget {
  const FlatButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.theme,
    this.primary = false,
    this.icon,
    this.width = 220,
  });

  final String label;
  final VoidCallback? onPressed;
  final GameTheme theme;
  final bool primary;
  final IconData? icon;
  final double width;

  @override
  Widget build(BuildContext context) {
    final fg = primary ? theme.background : theme.text;
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 20, color: fg),
          const SizedBox(width: 8),
        ],
        Text(
          label,
          style: TextStyle(
            fontFamily: 'JetBrainsMono',
            fontSize: primary ? 20 : 16,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
            color: fg,
          ),
        ),
      ],
    );
    final style = ButtonStyle(
      shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
      minimumSize: WidgetStatePropertyAll(Size(width, primary ? 60 : 48)),
      backgroundColor: WidgetStatePropertyAll(
        primary ? theme.text : Colors.transparent,
      ),
      side: primary
          ? null
          : WidgetStatePropertyAll(
              BorderSide(color: theme.textMuted, width: 1.5),
            ),
      overlayColor: WidgetStatePropertyAll(fg.withValues(alpha: 0.12)),
      splashFactory: NoSplash.splashFactory,
    );
    return TextButton(
      onPressed: onPressed == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onPressed!();
            },
      style: style,
      child: child,
    );
  }
}

/// Fast fade between screens: menus should feel as quick as the game.
Route<T> fadeRoute<T>(Widget page) => PageRouteBuilder<T>(
  transitionDuration: const Duration(milliseconds: 160),
  reverseTransitionDuration: const Duration(milliseconds: 120),
  pageBuilder: (_, _, _) => page,
  transitionsBuilder: (_, animation, _, child) =>
      FadeTransition(opacity: animation, child: child),
);

/// Screen title row with a back arrow, for Stats and Settings.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, required this.theme});

  final String title;
  final GameTheme theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            icon: Icon(Icons.arrow_back, color: theme.text),
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 4),
          Text(
            title,
            style: TextStyle(
              fontFamily: 'JetBrainsMono',
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: 2,
              color: theme.text,
            ),
          ),
        ],
      ),
    );
  }
}
