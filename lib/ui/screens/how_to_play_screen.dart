import 'package:material_ui/material_ui.dart';

import '../../engine/item.dart';
import '../../engine/tuning.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../widgets/game_button.dart';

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
        child: Center(
          child: SizedBox(
            width: layout.px('contentWidth'),
            child: ListView(
              padding: EdgeInsets.symmetric(vertical: layout.px('sectionGap')),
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
          ),
        ),
      ),
    );
  }
}
