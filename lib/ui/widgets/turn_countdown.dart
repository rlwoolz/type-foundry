import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import 'motion.dart';

/// The turn timer: counts down from [seconds], one second at a time, and
/// calls [onTimeUp] once when it reaches 0. The last [warnAt] seconds show
/// in the theme's danger colour and bump each second.
///
/// It starts when it first appears. Give it a key that changes with the
/// turn, so each turn gets a fresh countdown.
class TurnCountdown extends StatefulWidget {
  const TurnCountdown({
    super.key,
    required this.seconds,
    required this.warnAt,
    required this.onTimeUp,
  });

  final int seconds;
  final int warnAt;
  final VoidCallback onTimeUp;

  @override
  State<TurnCountdown> createState() => _TurnCountdownState();
}

class _TurnCountdownState extends State<TurnCountdown> {
  late int _left = widget.seconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (!mounted || _left <= 0) return;
    setState(() => _left--);
    if (_left <= 0) {
      _timer?.cancel();
      widget.onTimeUp();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final warning = _left <= widget.warnAt;
    return Bump(
      trigger: warning ? _left : 0,
      child: Text(
        Strings.timeLeft(_left),
        style: layout.textStyle(
            'bodyText', warning ? theme.danger : theme.text,
            weight: FontWeight.bold),
      ),
    );
  }
}
