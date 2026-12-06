import 'package:material_ui/material_ui.dart';

import '../../engine/item.dart';
import '../../engine/tuning.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/help_tables.dart';
import '../widgets/scroll_area.dart';
import '../widgets/table_background.dart';

/// The rules, with numbers taken from the current tuning, and a way into
/// the tutorial.
///
/// The rules are in chapters ([Strings.howToPlayChapters]): a row of
/// buttons picks one, and only its sections show, so no page is long. A
/// section may link to a lookup table (every letter, every round, every
/// item), which opens as a dialog ([showHelpTable]). The heading, the
/// chapter buttons and Back stay in place while the chapter scrolls.
class HowToPlayScreen extends StatefulWidget {
  const HowToPlayScreen({
    super.key,
    required this.tuning,
    this.items = const [],
    this.onTutorial,
  });

  final Tuning tuning;
  final List<ItemDef> items;

  /// Starts the tutorial; null if there is none.
  final VoidCallback? onTutorial;

  @override
  State<HowToPlayScreen> createState() => _HowToPlayScreenState();
}

class _HowToPlayScreenState extends State<HowToPlayScreen> {
  /// The chapter shown.
  int _chapter = 0;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final pad = layout.px('padding');
    final gap = SizedBox(height: pad);
    final chapters =
        Strings.howToPlayChapters(widget.tuning, items: widget.items);
    final chapter = chapters[_chapter.clamp(0, chapters.length - 1)];
    final onTutorial = widget.onTutorial;

    Widget link(HelpTable table) => InkWell(
          onTap: () => showHelpTable(context, table,
              tuning: widget.tuning, items: widget.items),
          child: Padding(
            padding: EdgeInsets.only(top: layout.px('tileGap')),
            child: Text(
              Strings.helpTableLink(table),
              style: layout.textStyle('bodyText', theme.highlight).copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: theme.highlight),
            ),
          ),
        );

    return Scaffold(
      backgroundColor: theme.table,
      body: TableBackground(child: SafeArea(
        // The text keeps to a centred column; the list under the buttons
        // fills the screen's width, so the wheel, a drag and the scrollbar
        // work anywhere on it.
        child: LayoutBuilder(
          builder: (context, box) {
            final side = box.maxWidth > layout.px('contentWidth')
                ? (box.maxWidth - layout.px('contentWidth')) / 2
                : pad;
            final sides = EdgeInsets.symmetric(horizontal: side);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: layout.px('sectionGap')),
                Padding(
                  padding: sides,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(Strings.howToPlayHeading,
                            style: layout.textStyle('headingText', theme.text,
                                weight: FontWeight.bold)),
                      ),
                      if (onTutorial != null)
                        GameButton(
                            label: Strings.tutorial, onPressed: onTutorial),
                    ],
                  ),
                ),
                gap,
                Padding(
                  padding: sides,
                  child: Wrap(
                    spacing: layout.px('tileGap'),
                    runSpacing: layout.px('tileGap'),
                    children: [
                      for (final (i, c) in chapters.indexed)
                        GameButton(
                          key: ValueKey('help-chapter-$i'),
                          label: c.name,
                          kind: i == _chapter
                              ? GameButtonKind.primary
                              : GameButtonKind.secondary,
                          onPressed: () => setState(() => _chapter = i),
                        ),
                    ],
                  ),
                ),
                gap,
                Expanded(
                  // A new chapter starts at its top.
                  child: ScrollArea(
                    key: ValueKey('help-chapter-text-$_chapter'),
                    builder: (context, controller) => ListView(
                      controller: controller,
                      padding: sides,
                      children: [
                        for (final s in chapter.sections) ...[
                          Text(s.heading,
                              style: layout.textStyle(
                                  'bodyText', theme.highlight,
                                  weight: FontWeight.bold)),
                          SizedBox(height: layout.px('tileGap')),
                          Text(s.body,
                              style: layout.textStyle('bodyText', theme.text)),
                          for (final table in s.tables)
                            Align(
                                alignment: Alignment.centerLeft,
                                child: link(table)),
                          gap,
                        ],
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: sides.copyWith(top: pad, bottom: pad),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: GameButton(
                      label: Strings.back,
                      onPressed: () => Navigator.of(context).pop(),
                      kind: GameButtonKind.secondary,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      )),
    );
  }
}
