import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../engine/game_engine.dart';
import '../../engine/scoring.dart';
import '../../engine/tile.dart';
import '../game_controller.dart';
import '../item_book.dart';
import '../settings.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../tutorial/tutorial_layer.dart';
import '../widgets/attach_flow.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/effects.dart';
import '../widgets/game_button.dart';
import '../widgets/hand_row.dart';
import '../widgets/item_tile.dart';
import '../widgets/keys.dart';
import '../widgets/motion.dart';
import '../widgets/tile_view.dart';
import '../widgets/top_bar.dart';
import '../widgets/travel.dart';
import '../widgets/turn_countdown.dart';

/// A player's private turn: build a word from the hand and lock it in.
/// Tap a hand tile to add it to the word; tap a word tile to take it back.
/// Drag a hand tile along the hand to put it in another place.
///
/// Items can be attached here too (tap an item, then a tile). A tile that
/// may be played as another letter asks which letter when it is placed.
class TurnScreen extends StatelessWidget {
  const TurnScreen({super.key, required this.controller, required this.onMenu});

  final GameController controller;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) =>
      AfterFirstFrame(
          builder: (context, started) =>
              TravelScope(child: _build(context, started)));

  /// [started] is false on the screen's first frame, when the hand is dealt
  /// in one tile after another; later arrivals just pop in.
  Widget _build(BuildContext context, bool started) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final c = controller;
    final state = c.state;
    final p = state.activePlayer;
    final tuning = state.tuning;
    final check = c.check;
    final pickedItem = c.selectedItemId;
    final gap = SizedBox(height: layout.px('padding'));
    // The turn timer from Settings (0: none). The tutorial has no timer.
    final timer = c.script != null
        ? 0
        : AppScope.maybeOf(context)?.settings.turnTimer ?? 0;

    // With an item picked, tapping any of your tiles attaches it.
    VoidCallback tapFor(Tile x, VoidCallback normal) =>
        pickedItem != null ? () => attachPickedItemTo(context, c, x) : normal;

    // One place for each tile in the hand: a word can use them all. A tile
    // flies between the hand and the word; it is in its new place, and can
    // be tapped there, from the start.
    final maxWord = p.hand.length;
    final wordRow = TileRow(children: [
      for (var i = 0; i < maxWord; i++)
        if ((i < c.word.length ? c.handTile(c.word[i]) : null)
            case final Tile x)
          Travel(
            key: ValueKey('place-${x.id}'),
            id: x.id,
            zone: 'word',
            place: const TileSlot(),
            ghost: (size) => TileView.forTile(x, tuning,
                letter: c.playAs[x.id], size: size),
            child: TileView.forTile(x, tuning,
                key: ValueKey('word-${x.id}'),
                letter: c.playAs[x.id],
                highlighted: pickedItem != null && c.canAttachTo(x),
                onTap: tapFor(x, () => c.toggleTile(x.id))),
          )
        else
          const TileSlot(),
    ]);

    // Keyed by the shuffle count too, so Shuffle deals the hand again. A
    // tile can be dragged to another place in the hand, but not while a
    // tap means something else (attaching an item, swapping a tile).
    final handRow = HandRow(
      order: c.handOrder,
      deal: c.shuffles,
      canDrag: pickedItem == null && !c.swapMode,
      onLift: c.liftHandTile,
      onMove: c.moveHandTile,
      tileBuilder: (context, id, i, drag) {
        final x = c.word.contains(id) ? null : c.handTile(id);
        if (x == null) return null;
        return Travel(
          key: ValueKey('deal-$id-${c.shuffles}'),
          id: id,
          zone: 'hand',
          place: const TileSlot(),
          enabled: started,
          entrance: started ? Entrance.pop : Entrance.flip,
          order: started ? 0 : i,
          ghost: (size) => TileView.forTile(x, tuning, size: size),
          // A Silver or Gold tile glints once as it is dealt, not when
          // it comes back from the word or is shuffled.
          child: Glint(
            play: !started && x.star > 0,
            order: i,
            wait: theme.duration('deal'),
            radius: layout.px('tileRadius'),
            child: TileView.forTile(x, tuning,
                key: ValueKey('hand-$id'),
                highlighted: pickedItem != null && c.canAttachTo(x),
                onTap: tapFor(x, () => _place(context, id)),
                drag: drag),
          ),
        );
      },
    );

    final lucky = check.isOk &&
        hasChanceItems(
            [for (final id in c.word) c.handTile(id)!], ItemBook.of(context));
    final (String message, Color color) = switch (c.failure) {
      Failure.noFreeSlot => (Strings.noFreeSlot, theme.danger),
      Failure.cannotHoldItems => (Strings.startersNoItems, theme.danger),
      Failure.sameItemOnTile when pickedItem != null =>
        (Strings.sameItemOnTile(Strings.itemName(pickedItem)), theme.danger),
      Failure() => (Strings.cannotDoThat, theme.danger),
      null when pickedItem != null => (
          Strings.attachHint(Strings.itemName(pickedItem)),
          theme.highlight
        ),
      null when c.swapMode => (Strings.swapHint, theme.highlight),
      null => switch (check.status) {
          WordStatus.empty => (Strings.tapToSpell, theme.textMuted),
          WordStatus.tooShort =>
            (Strings.tooShort(tuning.minWordLength), theme.textMuted),
          WordStatus.notAWord => (Strings.notAWord(check.word), theme.danger),
          WordStatus.alreadyPlayed =>
            (Strings.alreadyPlayed(check.word), theme.danger),
          WordStatus.ok => (
              lucky
                  ? Strings.wordScoreLucky(check.word, check.preview!.total)
                  : Strings.wordScore(check.word, check.preview!.total),
              theme.color('ok')
            ),
        },
    };

    // Under a valid word's score: how it is worked out (tile points, then
    // the length bonus and any word items). Empty otherwise, so the hand
    // below does not move when it comes and goes.
    final showsScore = c.failure == null &&
        pickedItem == null &&
        !c.swapMode &&
        check.status == WordStatus.ok;
    final scoreParts =
        showsScore ? Strings.scoreParts(check.preview!, tuning) : '';

    // With a keyboard, the word can also be typed (see [_onKey]).
    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) => _onKey(context, event),
      child: Column(
      children: [
        TopBar(state: state, onMenu: onMenu),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              // A gap under the top bar when the screen is full.
              padding: EdgeInsets.only(top: layout.px('padding')),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(Strings.yourTurn(p.name),
                      style: layout.textStyle('bodyText', theme.textMuted)),
                  if (timer > 0) ...[
                    SizedBox(height: layout.px('tileGap')),
                    TurnCountdown(
                      // A fresh countdown for each player's turn.
                      key: ValueKey('timer-${state.round}-${state.active}'),
                      seconds: timer,
                      warnAt: c.assets.turnTimer.warnAtSeconds,
                      onTimeUp: () => _timeUp(context),
                    ),
                  ],
                  gap,
                  TutorialTarget(
                    id: TutorialIds.spellArea,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        wordRow,
                        gap,
                        TutorialTarget(
                          id: TutorialIds.spellScore,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(message,
                                  style: layout.textStyle('bodyText', color,
                                      weight: FontWeight.bold)),
                              Text(scoreParts,
                                  key: const ValueKey('score-parts'),
                                  style: layout.textStyle(
                                      'smallText', theme.textMuted)),
                            ],
                          ),
                        ),
                        gap,
                        handRow,
                      ],
                    ),
                  ),
                  if (p.itemTray.isNotEmpty) ...[
                    gap,
                    ItemTray(
                      items: p.itemTray,
                      width: maxWord * layout.unit,
                      selected: c.selectedItemIndex,
                      onTap: c.selectItem,
                    ),
                  ],
                  SizedBox(height: layout.px('sectionGap')),
                  TutorialTarget(
                    id: TutorialIds.spellButtons,
                    child: ButtonRow(children: [
                    GameButton(
                      label: Strings.clear,
                      kind: GameButtonKind.secondary,
                      onPressed: c.word.isEmpty ? null : c.clearWord,
                    ),
                    GameButton(
                      label: Strings.shuffle,
                      kind: GameButtonKind.secondary,
                      onPressed: c.shuffleHand,
                    ),
                    if (p.swaps > 0)
                      GameButton(
                        label: Strings.swapTile(p.swaps),
                        kind: c.swapMode
                            ? GameButtonKind.primary
                            : GameButtonKind.secondary,
                        onPressed: c.toggleSwapMode,
                      ),
                    GameButton(
                      label: Strings.pass,
                      kind: GameButtonKind.secondary,
                      onPressed: () => _confirmPass(context),
                    ),
                    TutorialTarget(
                      id: TutorialIds.spellPlay,
                      child: GameButton(
                        label: Strings.playWord,
                        onPressed: check.isOk ? c.submitWord : null,
                      ),
                    ),
                  ]),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
      ),
    );
  }

  /// Spelling with a keyboard, for anyone who has one (a computer, or an
  /// iPad with a keyboard): a letter key adds a tile showing that letter,
  /// Backspace takes back the last one, Enter plays a valid word. Keys with
  /// Ctrl, Alt or Cmd are left to the browser.
  KeyEventResult _onKey(BuildContext context, KeyEvent event) {
    if (event is KeyUpEvent || modifierHeld()) return KeyEventResult.ignored;
    final c = controller;
    final key = event.logicalKey;
    final bool done;
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      done = isEnterPress(event) &&
          TutorialLayer.keyAllowed(
              context, const [TutorialIds.spellPlay, TutorialIds.spellButtons]) &&
          c.playIfValid();
    } else if (!TutorialLayer.keyAllowed(
        context, const [TutorialIds.spellArea])) {
      done = false;
    } else if (key == LogicalKeyboardKey.backspace) {
      done = c.takeBackLast();
    } else {
      // A held letter key adds its letter once.
      done = event is KeyDownEvent &&
          event.character != null &&
          c.typeLetter(event.character!.toUpperCase());
    }
    return done ? KeyEventResult.handled : KeyEventResult.ignored;
  }

  /// A hand tile was tapped: swap it, or move it into the word (asking
  /// which letter if it may be played as another one).
  Future<void> _place(BuildContext context, int id) async {
    final c = controller;
    if (c.swapMode) {
      c.swap(id);
      return;
    }
    final tile = c.handTile(id);
    if (tile == null) return;
    final wild = c.engine.wildLetters(tile);
    if (wild.isEmpty) {
      c.toggleTile(id);
      return;
    }
    final letter = await _pickLetter(context, tile, wild);
    if (letter != null) c.toggleTile(id, letter: letter);
  }

  /// Asks which letter [tile] is played as: its own or one of [wild].
  Future<String?> _pickLetter(BuildContext context, Tile tile, String wild) {
    final tuning = controller.state.tuning;
    return showDialog<String>(
      context: context,
      builder: (context) {
        final layout = GameLayout.of(context);
        final size = layout.px('pickerTile');
        final gap = layout.theme.size('tileGap') * size;
        return GameDialog(
          title: GameDialog.titleText(
              context, Strings.playAsTitle(tile.letter)),
          content: Wrap(
            alignment: WrapAlignment.center,
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final letter in [tile.letter, ...wild.split('')])
                TileView.forTile(tile, tuning,
                    key: ValueKey('as-$letter'),
                    letter: letter,
                    size: size,
                    onTap: () => Navigator.of(context).pop(letter)),
            ],
          ),
          actions: [
            GameButton(
              label: Strings.cancel,
              kind: GameButtonKind.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
  }

  /// The turn timer ran out: closes any open dialog (Pass, attach, play
  /// as), then the word is played if it is valid, else the turn is a pass.
  void _timeUp(BuildContext context) {
    Navigator.of(context).popUntil((route) => route is! PopupRoute);
    controller.timeUp();
  }

  Future<void> _confirmPass(BuildContext context) async {
    if (await confirmAction(context,
        title: Strings.passConfirmTitle,
        body: Strings.passConfirmBody,
        confirmLabel: Strings.pass)) {
      controller.pass();
    }
  }
}
