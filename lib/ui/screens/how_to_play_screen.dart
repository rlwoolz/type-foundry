import 'package:material_ui/material_ui.dart';

import '../../engine/tuning.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../widgets/game_button.dart';

/// The rules, with numbers taken from the current tuning.
class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key, required this.tuning});

  final Tuning tuning;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final gap = SizedBox(height: layout.px('padding'));

    return Scaffold(
      backgroundColor: theme.table,
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: layout.px('contentWidth'),
            child: ListView(
              padding: EdgeInsets.symmetric(vertical: layout.px('sectionGap')),
              children: [
                Text(Strings.howToPlayHeading,
                    style: layout.textStyle('headingText', theme.text,
                        weight: FontWeight.bold)),
                gap,
                for (final p in Strings.howToPlayParagraphs(tuning)) ...[
                  Text(p, style: layout.textStyle('bodyText', theme.text)),
                  gap,
                ],
                Align(
                  alignment: Alignment.centerLeft,
                  child: GameButton(
                    label: Strings.back,
                    onPressed: () => Navigator.of(context).pop(),
                    kind: GameButtonKind.secondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
