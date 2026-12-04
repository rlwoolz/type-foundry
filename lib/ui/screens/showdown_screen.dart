import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../engine/game_state.dart';
import '../../engine/item.dart';
import '../../engine/scoring.dart';
import '../../engine/tuning.dart';
import '../game_controller.dart';
import '../item_book.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/hp_bar.dart';
import '../widgets/tile_view.dart';

/// Both words revealed and scored step by step, then the damage.
/// Driven entirely by the round's ScoreBreakdowns. Tap to skip ahead.
class ShowdownScreen extends StatefulWidget {
  const ShowdownScreen({super.key, required this.controller});

  final GameController controller;

  @override
  State<ShowdownScreen> createState() => _ShowdownScreenState();
}

class _ShowdownScreenState extends State<ShowdownScreen> {
  Timer? _timer;

  /// How many steps are shown, across both words then the result.
  int _revealed = 0;

  RoundResult get _result => widget.controller.state.lastResult!;

  /// Steps shown for one word (a pass is one step). Tile-level item steps
  /// are not shown one by one: the tile lights up with its final value.
  int _stepsFor(ScoreBreakdown b) =>
      b.isPass ? 1 : b.steps.where((s) => s.changesTotal).length;

  int get _totalSteps =>
      _result.order.fold(0, (sum, p) => sum + _stepsFor(_result.scores[p])) + 1;

  bool get _done => _revealed >= _totalSteps;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer ??= Timer.periodic(context.gameTheme.duration('scoreStep'), (_) {
      if (!mounted) return;
      setState(() => _revealed++);
      if (_done) _timer?.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _skip() {
    if (_done) return;
    _timer?.cancel();
    setState(() => _revealed = _totalSteps);
  }

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final state = widget.controller.state;
    final r = _result;
    final gap = SizedBox(height: layout.px('padding'));

    // Offset of each player's first step in the reveal sequence.
    var offset = 0;
    final rows = <Widget>[];
    for (final p in r.order) {
      final b = r.scores[p];
      final shown = (_revealed - offset).clamp(0, _stepsFor(b));
      offset += _stepsFor(b);
      rows
        ..add(_WordRow(
          name: state.players[p].name,
          tuning: state.tuning,
          breakdown: b,
          shownSteps: shown,
          isWinner: _done && r.winner == p,
        ))
        ..add(gap);
    }

    final String resultText;
    if (r.isTie) {
      resultText = Strings.tie;
    } else {
      resultText = Strings.roundWinner(state.players[r.winner!].name,
          state.players[r.loser!].name, r.damage);
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _skip,
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(Strings.showdownHeading(r.round),
                  style: layout.textStyle('headingText', theme.text,
                      weight: FontWeight.bold)),
              SizedBox(height: layout.px('sectionGap')),
              ...rows,
              Opacity(
                opacity: _done ? 1 : 0,
                child: Column(
                  children: [
                    Text(resultText,
                        style: layout.textStyle('bodyText', theme.highlight,
                            weight: FontWeight.bold)),
                    Text(
                        Strings.income([
                          for (final p in r.order)
                            (state.players[p].name, r.income[p]),
                        ]),
                        style: layout.textStyle('smallText', theme.textMuted)),
                  ],
                ),
              ),
              gap,
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < state.players.length; i++) ...[
                    if (i > 0) SizedBox(width: layout.px('sectionGap')),
                    HpBar(
                      key: ValueKey('hp-$i-$_done'),
                      name: state.players[i].name,
                      hp: _done ? r.hpAfter[i] : r.hpBefore[i],
                      from: r.hpBefore[i],
                      maxHp: state.tuning.startingHp,
                    ),
                  ],
                ],
              ),
              SizedBox(height: layout.px('sectionGap')),
              if (_done)
                GameButton(
                  label: state.winner != null
                      ? Strings.seeResult
                      : Strings.nextRound,
                  onPressed: widget.controller.continueFromShowdown,
                )
              else
                SizedBox(
                  height: layout.px('buttonHeight'),
                  child: Center(
                    child: Text(Strings.tapToSkip,
                        style: layout.textStyle('smallText', theme.textMuted)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One player's word in the showdown: name, tiles lighting up as they
/// score, multiplier, running total.
class _WordRow extends StatelessWidget {
  const _WordRow({
    required this.name,
    required this.tuning,
    required this.breakdown,
    required this.shownSteps,
    required this.isWinner,
  });

  final String name;
  final Tuning tuning;
  final ScoreBreakdown breakdown;
  final int shownSteps;
  final bool isWinner;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final b = breakdown;
    final book = ItemBook.of(context);
    final tileSize = layout.px('showdownTile');
    final maxTiles = tuning.handSize + tuning.maxExtraDraw;
    final shown =
        b.steps.where((s) => s.changesTotal).take(shownSteps).toList();

    final litTiles = {
      for (final s in shown)
        if (s.kind == ScoreStepKind.tile) s.tileIndex!,
    };
    // Word bonuses and multipliers, in order: "+2 ×1.5".
    final wordSteps = [
      for (final s in shown)
        switch (s.kind) {
          ScoreStepKind.wordFlat => Strings.plus(s.amount),
          ScoreStepKind.lengthMultiplier ||
          ScoreStepKind.wordMultiplier =>
            Strings.multiplier(s.amount),
          _ => null,
        },
    ].whereType<String>();
    final running = shown.isEmpty ? null : shown.last.running;
    final finished = shown.isNotEmpty && shown.last.kind == ScoreStepKind.total;

    // What the items did, once the word is fully scored.
    final notes = <String>[];
    if (finished && !b.isPass) {
      for (final s in b.steps) {
        if (s.kind == ScoreStepKind.tileMultiplier &&
            book[s.itemId]?.effect == EffectKind.chanceTileMultiplier) {
          notes.add(Strings.luckyHit(b.word[s.tileIndex!], s.amount));
        }
      }
      final e = playedEffects(b.tiles, book);
      if (e.coins > 0) notes.add(Strings.coinsFromItems(e.coins));
      if (e.freeRerolls > 0) notes.add(Strings.freeRerollsNext(e.freeRerolls));
      if (e.extraDraw > 0) {
        notes.add(Strings.extraDrawNext(
            e.extraDraw.clamp(0, tuning.maxExtraDraw)));
      }
      if (e.swaps > 0) notes.add(Strings.swapsNext(e.swaps));
    }

    final Widget tiles = b.isPass
        ? Text(shownSteps > 0 ? Strings.passed : '',
            style: layout.textStyle('bodyText', theme.textMuted))
        : TileRow(size: tileSize, children: [
            for (var i = 0; i < b.tiles.length; i++)
              TileView.forTile(b.tiles[i], tuning,
                  size: tileSize,
                  // The letter as played (Chameleon) and, once lit, the
                  // value it scored with its items.
                  letter: b.word.length == b.tiles.length ? b.word[i] : null,
                  value: litTiles.contains(i) ? b.tileValues[i] : null,
                  highlighted: litTiles.contains(i),
                  dimmed: !litTiles.contains(i),
                  showSlots: false),
          ]);

    final scoreText = b.isPass
        ? (shownSteps > 0 ? '${b.total}' : '')
        : running == null
            ? ''
            : finished
                ? '${b.total}'
                : running.toStringAsFixed(running % 1 == 0 ? 0 : 1);

    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: layout.px('nameColumn'),
          child: Text(name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: layout.textStyle('bodyText',
                  isWinner ? theme.highlight : theme.text,
                  weight: FontWeight.bold)),
        ),
        SizedBox(width: layout.px('padding')),
        // Fixed-width columns so both players' words line up.
        SizedBox(
          width: maxTiles * tileSize +
              (maxTiles - 1) * theme.size('tileGap') * tileSize,
          child: Align(alignment: Alignment.centerLeft, child: tiles),
        ),
        SizedBox(
          width: layout.px('multiplierColumn'),
          child: Text(wordSteps.join(' '),
              textAlign: TextAlign.center,
              style: layout.textStyle('bodyText', theme.highlight)),
        ),
        SizedBox(
          width: layout.px('scoreColumn'),
          child: Text(scoreText,
              textAlign: TextAlign.right,
              style: layout.textStyle('bigNumber',
                  finished && isWinner ? theme.highlight : theme.text,
                  weight: finished ? FontWeight.bold : null)),
        ),
      ],
    );
    if (notes.isEmpty) return row;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row,
        Text(notes.join(Strings.noteSeparator),
            style: layout.textStyle('smallText', theme.color('itemTextMuted'))),
      ],
    );
  }
}
