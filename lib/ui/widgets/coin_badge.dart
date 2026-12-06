import 'package:material_ui/material_ui.dart';

import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';

/// A small round sticker with a short text on it. Colours come from the
/// theme keys `<colorKey>`, `<colorKey>Edge` and `<colorKey>Text`.
class RoundBadge extends StatelessWidget {
  const RoundBadge(
      {super.key, required this.text, required this.colorKey, this.size});

  final String text;
  final String colorKey;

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
        color: theme.color(colorKey),
        shape: BoxShape.circle,
        border: Border.all(
            color: theme.color('${colorKey}Edge'),
            width: d * theme.size('coinBorder')),
      ),
      child: Center(
        child: Text(
          text,
          maxLines: 1,
          style: TextStyle(
            fontFamily: theme.fontFamily,
            fontSize: d * theme.size('coinText'),
            color: theme.color('${colorKey}Text'),
            fontWeight: FontWeight.bold,
            fontVariations: GameTheme.weightAxis(FontWeight.bold),
          ),
        ),
      ),
    );
  }
}

/// A coin with a number on it: prices in the shop, and the player's purse.
class CoinBadge extends StatelessWidget {
  const CoinBadge({super.key, required this.amount, this.size});

  final int amount;
  final double? size;

  @override
  Widget build(BuildContext context) =>
      RoundBadge(text: '$amount', colorKey: 'coin', size: size);
}

/// Marks a shop offer whose letter the player already owns.
class OwnedBadge extends StatelessWidget {
  const OwnedBadge({super.key, this.size});

  final double? size;

  @override
  Widget build(BuildContext context) =>
      RoundBadge(text: Strings.ownedMark, colorKey: 'owned', size: size);
}
