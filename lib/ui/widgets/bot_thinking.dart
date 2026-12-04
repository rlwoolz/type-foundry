import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/game_layout.dart';
import '../theme/game_theme.dart';

/// A bar that fills while the computer "thinks", then calls [onDone] once.
/// The time is the theme duration [durationKey] (0 calls it at once).
class BotThinking extends StatefulWidget {
  const BotThinking({super.key, required this.durationKey, required this.onDone});

  final String durationKey;
  final VoidCallback onDone;

  @override
  State<BotThinking> createState() => _BotThinkingState();
}

class _BotThinkingState extends State<BotThinking>
    with SingleTickerProviderStateMixin {
  AnimationController? _c;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _c ??= AnimationController(
        vsync: this, duration: context.gameTheme.duration(widget.durationKey))
      ..addStatusListener((status) {
        // Not in the middle of a build or an animation tick: the callback
        // changes the game, which rebuilds the screen.
        if (status == AnimationStatus.completed) {
          scheduleMicrotask(() {
            if (mounted) widget.onDone();
          });
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final height = layout.px('thinkingBar');
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: Container(
        width: layout.px('textFieldWidth'),
        height: height,
        color: theme.color('hpBack'),
        alignment: Alignment.centerLeft,
        child: AnimatedBuilder(
          animation: _c!,
          builder: (context, _) => FractionallySizedBox(
            widthFactor: _c!.value,
            heightFactor: 1.0,
            child: ColoredBox(color: theme.highlight),
          ),
        ),
      ),
    );
  }
}
