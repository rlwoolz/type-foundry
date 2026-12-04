import 'package:material_ui/material_ui.dart';

import '../theme/game_layout.dart';
import '../theme/game_theme.dart';

/// A coin with a number on it: prices in the shop, and the player's purse.
class CoinBadge extends StatelessWidget {
  const CoinBadge({super.key, required this.amount, this.size});

  final int amount;

  /// Pixel diameter; defaults to the theme's `coinBadge` size.
  final double? size;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final d = size ?? layout.px('coinBadge');
    return Container(
      width: d,
      height: d,
      decoration: BoxDecoration(
        color: theme.color('coin'),
        shape: BoxShape.circle,
        border: Border.all(
            color: theme.color('coinEdge'), width: d * theme.size('coinBorder')),
      ),
      child: Center(
        child: Text(
          '$amount',
          maxLines: 1,
          style: TextStyle(
            fontFamily: theme.fontFamily,
            fontSize: d * theme.size('coinText'),
            color: theme.color('coinText'),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
