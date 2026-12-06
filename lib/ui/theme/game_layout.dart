import 'package:material_ui/material_ui.dart';

import 'game_theme.dart';

/// Turns the screen size into pixel sizes. One "unit" is one tile width.
///
/// Widgets ask the layout for sizes (`layout.px('tileGap')`) instead of using
/// fixed pixel numbers, so the game scales from a phone held sideways to an
/// iPad, and a theme can change proportions without code changes.
class GameLayout {
  GameLayout._(this.screen, this.theme, this.unit);

  factory GameLayout.of(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final theme = context.gameTheme;
    final unit = (screen.width / theme.tilesAcross) < (screen.height / theme.rowsDown)
        ? screen.width / theme.tilesAcross
        : screen.height / theme.rowsDown;
    return GameLayout._(screen, theme, unit);
  }

  final Size screen;
  final GameTheme theme;

  /// Pixel width of one tile.
  final double unit;

  bool get isPortrait => screen.height > screen.width;

  /// Pixel size of a theme size key (`theme.json` → `sizes`).
  double px(String sizeKey) => theme.size(sizeKey) * unit;

  /// A text style using a theme size key and colour.
  /// [height] is the line height as a multiple of the font size (null: the
  /// font's own).
  TextStyle textStyle(String sizeKey, Color color,
          {FontWeight? weight, double? height}) =>
      TextStyle(
        fontFamily: theme.fontFor(sizeKey),
        fontSize: px(sizeKey),
        color: color,
        fontWeight: weight,
        fontVariations: GameTheme.weightAxis(weight),
        height: height,
      );
}
