import 'package:material_ui/material_ui.dart';

import '../../engine/item.dart';
import '../game_controller.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../tutorial/tutorial_layer.dart';
import '../widgets/bot_thinking.dart';
import '../widgets/game_button.dart';
import '../widgets/item_tile.dart';
import '../widgets/labelled_row.dart' show textHeightOf;
import '../widgets/motion.dart';
import '../widgets/tiles_panel.dart';
import '../widgets/top_bar.dart';

/// The item draft between rounds, on the shared screen: items face up, each
/// player takes one in turn. Tap an item to choose it, then Take.
///
/// The line that says what the chosen item does has room for the longest
/// text among the items on offer from the start, so choosing an item moves
/// nothing. If the screen is too short for everything, the whole draft
/// shrinks to fit, so the buttons never leave the screen.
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
    final botPicking = c.isBotPicking;
    final choice = botPicking ? null : c.draftChoice;

    final String who;
    if (d.taken.isEmpty) {
      who = Strings.draftFirst(picker, d.reason, then: [
        for (final p in d.order.skip(1)) state.players[p].name,
      ]);
    } else {
      // Whoever took the last item, then whose pick it is now.
      final last = state.players[d.order[d.taken.length - 1]].name;
      who = '${Strings.draftTook(last, Strings.itemName(d.taken.last))} '
          '${botPicking ? Strings.draftBotPicking(picker) : Strings.draftNow(picker)}';
    }

    // What an item does, as the line under the items says it.
    String summary(String id) => switch (c.itemDef(id)) {
          final ItemDef def => Strings.itemSummary(Strings.itemName(def.id),
              Strings.itemText(def, t: state.tuning)),
          null => '',
        };
    final summaryStyle = layout.textStyle(
        'bodyText', choice == null ? theme.textMuted : theme.text);

    final screen = Column(
      children: [
        TopBar(state: state, onMenu: onMenu),
        Expanded(
          child: LayoutBuilder(builder: (context, box) {
            // The texts keep a margin at each side of the screen.
            final textWidth = box.maxWidth - layout.px('padding') * 2;
            // Room for the longest text among the items on offer (those
            // already taken too, so the room is the same for every pick).
            final summaryHeight = [
              Strings.draftChoose,
              for (final id in d.offers) summary(id),
            ]
                .map((s) => textHeightOf(context, s, summaryStyle, textWidth))
                .reduce((a, b) => a > b ? a : b);
            return Center(
            // Too high for the screen: everything shrinks to fit.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Container(
              width: box.maxWidth,
              // A gap under the top bar when the screen is full.
              padding: EdgeInsets.only(top: layout.px('padding')),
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
                  // The items and what the chosen one does: the tutorial
                  // lights up both and keeps its text box off them.
                  TutorialTarget(
                    id: TutorialIds.draftItems,
                    child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                  Wrap(
                    runSpacing: layout.px('tileGap'),
                    alignment: WrapAlignment.center,
                    children: [
                      for (final id in d.remaining)
                        SizedBox(
                          width: layout.px('draftItemColumn'),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Bump(
                                trigger: choice == id,
                                child: ItemTile(
                                  key: ValueKey('draft-$id'),
                                  itemId: id,
                                  size: layout.px('draftItemTile'),
                                  selected: choice == id,
                                  onTap: botPicking
                                      ? null
                                      : () => c.chooseDraftItem(id),
                                ),
                              ),
                              SizedBox(height: layout.px('tileGap')),
                              Text(Strings.itemName(id),
                                  textAlign: TextAlign.center,
                                  style: layout.textStyle('smallText',
                                      choice == id ? theme.highlight : theme.text,
                                      weight: FontWeight.bold)),
                            ],
                          ),
                        ),
                    ],
                  ),
                  gap,
                  // What the chosen item does, so nobody has to hover. It is
                  // as high as the longest text from the start, and only as
                  // wide as its own text (the tutorial puts its box beside
                  // it).
                  ConstrainedBox(
                    constraints: BoxConstraints(
                        maxWidth: textWidth, minHeight: summaryHeight),
                    child: Align(
                      alignment: Alignment.topCenter,
                      widthFactor: 1,
                      child: Text(
                          choice == null
                              ? (botPicking ? '' : Strings.draftChoose)
                              : summary(choice),
                          key: const ValueKey('chosen-item-text'),
                          textAlign: TextAlign.center,
                          style: summaryStyle),
                    ),
                  ),
                    ],
                  ),
                  ),
                  SizedBox(height: layout.px('tileGap')),
                  // The two notes share a line where there is room.
                  SizedBox(
                    width: textWidth,
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: layout.px('padding'),
                      children: [
                        Text(Strings.draftNote,
                            style:
                                layout.textStyle('smallText', theme.textMuted)),
                        if (state.tuning.oneOfEachItemPerTile)
                          Text(Strings.draftRule,
                              key: const ValueKey('one-of-each-rule'),
                              style: layout.textStyle(
                                  'smallText', theme.textMuted)),
                      ],
                    ),
                  ),
                  SizedBox(height: layout.px('sectionGap')),
                  if (botPicking)
                    // A new bar for each pick: two computer players can
                    // pick one after the other.
                    BotThinking(
                        key: ValueKey('bot-pick-${d.taken.length}'),
                        durationKey: 'botPick',
                        onDone: c.playBotDraft)
                  else
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GameButton(
                          kind: GameButtonKind.secondary,
                          label: Strings.seeMyTiles,
                          onPressed: c.toggleDraftTiles,
                        ),
                        SizedBox(width: layout.px('padding')),
                        TutorialTarget(
                          id: TutorialIds.draftTake,
                          child: GameButton(
                            label: choice == null
                                ? Strings.take
                                : Strings.takeItem(Strings.itemName(choice)),
                            onPressed: choice == null ? null : c.takeDraftItem,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            ),
          );
          }),
        ),
      ],
    );

    return Stack(
      children: [
        screen,
        // The picking player's tiles, to help choose.
        if (c.showingDraftTiles && !botPicking)
          Positioned.fill(
            child: TilesPanel(
              key: const ValueKey('tiles-panel'),
              player: state.players[d.picker],
              tuning: state.tuning,
              onClose: c.toggleDraftTiles,
            ),
          ),
      ],
    );
  }
}
