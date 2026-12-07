import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';

/// A player's name and HP.
///
/// When HP is lost (from [from], if given, or from the HP shown before),
/// the bar and the number drop at once and the lost part stays behind in a
/// pale colour for a moment (`hpLostHold`), then drains away (`hpBar`), so
/// the size of the hit is easy to see.
class HpBar extends StatefulWidget {
  const HpBar({
    super.key,
    required this.name,
    required this.hp,
    required this.maxHp,
    this.from,
    this.highlighted = false,
  });

  final String name;
  final int hp;
  final int maxHp;
  final int? from;
  final bool highlighted;

  /// Green, then yellow, then red as HP runs low (the theme says when).
  /// [fraction] is HP left over starting HP; [shown] the HP shown.
  static Color colourFor(GameTheme theme, int shown, double fraction) {
    if (shown <= 0 || fraction <= theme.size('hpDangerAt')) {
      return theme.color('hpDanger');
    }
    if (fraction <= theme.size('hpWarnAt')) return theme.color('hpWarn');
    return theme.hp;
  }

  @override
  State<HpBar> createState() => _HpBarState();
}

class _HpBarState extends State<HpBar> with SingleTickerProviderStateMixin {
  AnimationController? _c;

  /// The lost part drains only in the last part of the controller's run:
  /// before that it holds still.
  Animation<double> _drain = kAlwaysCompleteAnimation;

  /// The HP the pale part reaches up to when it starts to drain.
  double _lostFrom = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c != null) return;
    final theme = context.gameTheme;
    final hold = theme.duration('hpLostHold');
    final total = hold + theme.duration('hpBar');
    final c = _c = AnimationController(vsync: this, duration: total);
    _drain = CurvedAnimation(
      parent: c,
      curve: Interval(
          total == Duration.zero
              ? 0.0
              : hold.inMicroseconds / total.inMicroseconds,
          1.0,
          curve: Curves.easeOut),
    );
    final from = widget.from;
    if (from != null && from > widget.hp) {
      _lostFrom = from.toDouble();
      c.forward();
    } else {
      c.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(HpBar old) {
    super.didUpdateWidget(old);
    final c = _c;
    if (c == null || widget.hp == old.hp) return;
    if (widget.hp < old.hp) {
      // A second hit while the first still shows: one pale part for both.
      _lostFrom = math.max(_lostNow(old.hp), old.hp.toDouble());
      c.forward(from: 0);
    } else {
      c.value = 1.0;
    }
  }

  /// The HP the pale part reaches up to now, for a bar whose HP is [hp].
  double _lostNow(int hp) => hp + (_lostFrom - hp) * (1.0 - _drain.value);

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final radius = BorderRadius.circular(layout.px('hpBarRadius'));
    final maxHp = widget.maxHp;
    // HP can go below 0 in the rules; never show a negative number.
    final shown = widget.hp.clamp(0, maxHp);
    final fraction = (widget.hp / maxHp).clamp(0.0, 1.0);

    Widget part(Key key, double widthFactor, Decoration decoration) =>
        FractionallySizedBox(
          widthFactor: widthFactor,
          heightFactor: 1,
          child: DecoratedBox(key: key, decoration: decoration),
        );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: layout.px('hpBarWidth'),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: layout.textStyle('smallText',
                      widget.highlighted ? theme.highlight : theme.text,
                      weight: widget.highlighted ? FontWeight.bold : null),
                ),
              ),
              Text('${Strings.hp} $shown',
                  style: layout.textStyle('smallText', theme.textMuted)),
            ],
          ),
        ),
        // A sunken track with round ends (darker at the top, where its
        // rim casts a shadow) and a fill lit from above.
        Container(
          width: layout.px('hpBarWidth'),
          height: layout.px('hpBarHeight'),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                GameTheme.shade(
                    theme.color('hpBack'), theme.size('hpTrackTop')),
                theme.color('hpBack'),
              ],
            ),
          ),
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              // What was just lost, under the fill: pale, then draining.
              AnimatedBuilder(
                animation: _drain,
                builder: (context, _) => part(
                  const ValueKey('hp-lost'),
                  (_lostNow(widget.hp) / maxHp).clamp(fraction, 1.0),
                  BoxDecoration(
                    borderRadius: radius,
                    color: _drain.isCompleted
                        ? null
                        : theme.color('hpLost'),
                  ),
                ),
              ),
              part(
                const ValueKey('hp-fill'),
                fraction,
                BoxDecoration(
                  borderRadius: radius,
                  gradient:
                      theme.face(HpBar.colourFor(theme, shown, fraction), 'hpFace'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
