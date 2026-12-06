import 'package:material_ui/material_ui.dart';

import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';

/// A player's name and HP. Animates from [from] (if given) to [hp].
class HpBar extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final radius = BorderRadius.circular(layout.px('hpBarRadius'));

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: (from ?? hp).toDouble(), end: hp.toDouble()),
      duration: theme.duration('hpBar'),
      builder: (context, value, _) {
        // HP can go below 0 in the rules; never show a negative number.
        final shown = value.round().clamp(0, maxHp);
        final fraction = (value / maxHp).clamp(0.0, 1.0);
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
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: layout.textStyle('smallText',
                          highlighted ? theme.highlight : theme.text,
                          weight: highlighted ? FontWeight.bold : null),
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
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: fraction,
                heightFactor: 1,
                child: DecoratedBox(
                  key: const ValueKey('hp-fill'),
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    gradient: theme.face(
                        colourFor(theme, shown, fraction), 'hpFace'),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
