import 'package:material_ui/material_ui.dart';

import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../theme/marks.dart';

/// A small round sticker with a short text or a picture on it. Colours come
/// from the theme keys `<colorKey>`, `<colorKey>Edge` and `<colorKey>Text`.
class RoundBadge extends StatelessWidget {
  const RoundBadge(
      {super.key, this.text, this.icon, required this.colorKey, this.size})
      : assert((text == null) != (icon == null));

  final String? text;

  /// A picture in place of the text (theme size `badgeIcon`, as a part of
  /// the sticker's width).
  final IconData? icon;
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
        child: icon != null
            ? Icon(icon,
                size: d * theme.size('badgeIcon'),
                color: theme.color('${colorKey}Text'))
            : Text(
                text!,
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
      RoundBadge(icon: ownedIcon, colorKey: 'owned', size: size);
}
