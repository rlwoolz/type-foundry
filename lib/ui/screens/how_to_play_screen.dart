import 'package:material_ui/material_ui.dart';

import '../../engine/item.dart';
import '../../engine/tuning.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/scroll_area.dart';

/// The rules, with numbers taken from the current tuning, and a way into
/// the tutorial.
class HowToPlayScreen extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final gap = SizedBox(height: layout.px('padding'));
    final back = GameButton(
      label: Strings.back,
      onPressed: () => Navigator.of(context).pop(),
      kind: GameButtonKind.secondary,
    );
    final tutorial = onTutorial == null
        ? null
        : GameButton(label: Strings.tutorial, onPressed: onTutorial);

    return Scaffold(
      backgroundColor: theme.table,
      body: SafeArea(
        // The list fills the screen (so the wheel, a drag and the scrollbar
        // work anywhere on it) and keeps its text in a centred column.
        child: LayoutBuilder(
          builder: (context, box) {
            final side = box.maxWidth > layout.px('contentWidth')
                ? (box.maxWidth - layout.px('contentWidth')) / 2
                : layout.px('padding');
            return ScrollArea(
              builder: (context, controller) => ListView(
              controller: controller,
              padding: EdgeInsets.symmetric(
                  vertical: layout.px('sectionGap'), horizontal: side),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(Strings.howToPlayHeading,
                          style: layout.textStyle('headingText', theme.text,
                              weight: FontWeight.bold)),
                    ),
                    ?tutorial,
                  ],
                ),
                gap,
                for (final s
                    in Strings.howToPlaySections(tuning, items: items)) ...[
                  Text(s.heading,
                      style: layout.textStyle('bodyText', theme.highlight,
                          weight: FontWeight.bold)),
                  SizedBox(height: layout.px('tileGap')),
                  Text(s.body, style: layout.textStyle('bodyText', theme.text)),
                  gap,
                ],
                Align(
                  alignment: Alignment.centerLeft,
                  child: ButtonRow(children: [back, ?tutorial]),
                ),
              ],
              ),
            );
          },
        ),
      ),
    );
  }
}
