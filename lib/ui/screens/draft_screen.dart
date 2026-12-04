import 'package:material_ui/material_ui.dart';

import '../game_controller.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/item_chip.dart';
import '../widgets/top_bar.dart';

/// The item draft between rounds, on the shared screen: items face up, each
/// player takes one in turn. Tap an item to choose it, then Take.
class DraftScreen extends StatelessWidget {
  const DraftScreen({super.key, required this.controller, required this.onMenu});

  final GameController controller;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final c = controller;
    final state = c.state;
    final d = state.draft!;
    final picker = state.players[d.picker].name;
    final gap = SizedBox(height: layout.px('padding'));
    final choice = c.draftChoice;

    final String who;
    if (d.taken.isEmpty) {
      who = Strings.draftFirst(picker, d.reason);
    } else {
      final first = state.players[d.order.first].name;
      who = '${Strings.draftTook(first, Strings.itemName(d.taken.last))} '
          '${Strings.draftNow(picker)}';
    }

    return Column(
      children: [
        TopBar(state: state, onMenu: onMenu),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(Strings.draftHeading,
                      style: layout.textStyle('headingText', theme.text,
                          weight: FontWeight.bold)),
                  gap,
                  Text(who,
                      style: layout.textStyle('bodyText', theme.highlight,
                          weight: FontWeight.bold)),
                  gap,
                  Wrap(
                    spacing: layout.px('tileGap'),
                    runSpacing: layout.px('tileGap'),
                    alignment: WrapAlignment.center,
                    children: [
                      for (final id in d.remaining)
                        if (c.itemDef(id) case final def?)
                          ItemChip(
                            key: ValueKey('draft-$id'),
                            item: def,
                            widthKey: 'itemCardWidth',
                            selected: choice == id,
                            onTap: () => c.chooseDraftItem(id),
                          ),
                    ],
                  ),
                  gap,
                  Text(Strings.draftNote,
                      style: layout.textStyle('smallText', theme.textMuted)),
                  SizedBox(height: layout.px('sectionGap')),
                  GameButton(
                    label: choice == null
                        ? Strings.draftChoose
                        : Strings.takeItem(Strings.itemName(choice)),
                    onPressed: choice == null ? null : c.takeDraftItem,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
