import 'package:material_ui/material_ui.dart';

import '../theme/game_layout.dart';
import '../theme/game_theme.dart';

/// Height of one line of [text] in [style], as a `Text` in [context] draws
/// it.
double lineHeightOf(BuildContext context, String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    textHeightBehavior: DefaultTextStyle.of(context).textHeightBehavior ??
        DefaultTextHeightBehavior.maybeOf(context),
    maxLines: 1,
  )..layout();
  final height = painter.height;
  painter.dispose();
  return height;
}

/// Width of [text] in [style] on one line, as a `Text` in [context] draws
/// it.
double textWidthOf(BuildContext context, String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

/// Height of [text] in [style] when it wraps at [maxWidth], as a `Text`
/// in [context] draws it.
double textHeightOf(
    BuildContext context, String text, TextStyle style, double maxWidth) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
    textDirection: Directionality.of(context),
    textAlign: TextAlign.center,
    textScaler: MediaQuery.textScalerOf(context),
    textHeightBehavior: DefaultTextStyle.of(context).textHeightBehavior ??
        DefaultTextHeightBehavior.maybeOf(context),
  )..layout(maxWidth: maxWidth);
  final height = painter.height;
  painter.dispose();
  return height;
}

/// A row of tiles with its name on the left: the shop's Shop, Bag, Drawn
/// and Items rows, and the rows of See my tiles.
///
/// The name is centred on the row's first line, which is [firstLine] high
/// (a line of tiles, or the text of an empty row, see [EmptyRowText]), so
/// it stays put when the row wraps onto more lines. An optional [note]
/// ("8 of 8 tiles left") goes under the name, a little apart from it.
class LabelledRow extends StatelessWidget {
  const LabelledRow({
    super.key,
    required this.label,
    required this.firstLine,
    required this.child,
    this.note,
    this.labelWidth,
  });

  final String label;

  /// Pixel height of the row's first line.
  final double firstLine;
  final Widget child;
  final String? note;

  /// Pixel width of the name's column; defaults to the theme's `rowLabel`.
  final double? labelWidth;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final style =
        layout.textStyle('bodyText', theme.textMuted, weight: FontWeight.bold);
    // How far the name sits below the top of the row: half of what the
    // row's first line is taller than the name (below zero: the row moves
    // down instead).
    final drop = (firstLine - lineHeightOf(context, label, style)) / 2;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: labelWidth ?? layout.px('rowLabel'),
          child: Padding(
            padding: EdgeInsets.only(top: drop > 0 ? drop : 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: style),
                // The note sits a little apart from the row's name, its own
                // lines close together.
                if (note != null) ...[
                  SizedBox(height: layout.px('rowNoteGap')),
                  Text(note!,
                      key: const ValueKey('row-note'),
                      style: layout.textStyle('smallText', theme.textMuted,
                          height: theme.size('rowNoteLineHeight'))),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(top: drop < 0 ? -drop : 0),
          child: child,
        ),
      ],
    );
  }
}

/// The text shown in place of an empty row's tiles ("None yet."). Its first
/// line is centred where the row's first line of tiles would be
/// ([lineHeight] high), and it is at least that high, so the rows below
/// keep their places when the first tile arrives.
class EmptyRowText extends StatelessWidget {
  const EmptyRowText(this.text,
      {super.key, required this.lineHeight, this.textKey});

  final String text;
  final double lineHeight;
  final Key? textKey;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    // Lines close together, like the note under a row's name.
    final style = layout.textStyle('smallText', theme.textMuted,
        height: theme.size('rowNoteLineHeight'));
    final drop = (lineHeight - lineHeightOf(context, text, style)) / 2;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: lineHeight),
      child: Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: EdgeInsets.only(top: drop > 0 ? drop : 0),
          child: Text(text, key: textKey, style: style),
        ),
      ),
    );
  }
}
