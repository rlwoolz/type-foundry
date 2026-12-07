import 'package:material_ui/material_ui.dart';

import '../theme/game_theme.dart';

/// The table every screen lies on: lighter in the middle, darker towards
/// the corners, as if lit from above (theme colours `tableGlow` and
/// `tableEdge`, sizes `tableGlowRadius` and `tableGlowY`). The light is an
/// oval as wide as the screen, so a wide screen is not dark at both ends.
class TableBackground extends StatelessWidget {
  const TableBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = context.gameTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, theme.size('tableGlowY')),
          radius: theme.size('tableGlowRadius'),
          colors: [theme.color('tableGlow'), theme.color('tableEdge')],
          transform: const _AsWideAsTheBox(),
        ),
      ),
      child: child,
    );
  }
}

/// A warm glow that rises from below the screen, as from a forge, over the
/// table and under [child] (theme colour `forgeGlow`, sizes
/// `forgeGlowRadius` and `forgeGlowY`). It does not move.
class ForgeGlow extends StatelessWidget {
  const ForgeGlow({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = context.gameTheme;
    final glow = theme.color('forgeGlow');
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, theme.size('forgeGlowY')),
          radius: theme.size('forgeGlowRadius'),
          colors: [glow, glow.withValues(alpha: 0)],
          transform: const _AsWideAsTheBox(),
        ),
      ),
      child: child,
    );
  }
}

/// Stretches a round gradient sideways about the box's centre until it is
/// as wide as the box is, in proportion (a gradient's radius is measured on
/// the box's shorter side).
class _AsWideAsTheBox extends GradientTransform {
  const _AsWideAsTheBox();

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    if (bounds.height <= 0 || bounds.width <= bounds.height) return null;
    final c = bounds.center;
    return Matrix4.translationValues(c.dx, c.dy, 0)
        .multiplied(Matrix4.diagonal3Values(bounds.width / bounds.height, 1, 1))
        .multiplied(Matrix4.translationValues(-c.dx, -c.dy, 0));
  }
}
