import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine/game_state.dart';
import '../../engine/item.dart';
import '../../engine/scoring.dart';
import '../../engine/tuning.dart';
import '../game_controller.dart';
import '../item_book.dart';
import '../settings.dart';
import '../sound/sounds.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../tutorial/tutorial_director.dart';
import '../tutorial/tutorial_layer.dart';
import '../widgets/effects.dart';
import '../widgets/game_button.dart';
import '../widgets/hp_bar.dart';
import '../widgets/keys.dart';
import '../widgets/labelled_row.dart' show lineHeightOf, textWidthOf;
import '../widgets/motion.dart';
import '../widgets/tile_view.dart';

/// One step of the reveal: a scoring step of one word, a pass, the result,
/// or the extra damage of a big win at the end.
class _Beat {
  const _Beat(this.kind, {this.wait = _stepWait});

  /// Null for a pass, the result or the extra damage.
  final ScoreStepKind? kind;

  /// The theme duration waited before this step: longer before the first
  /// step of the second word and before the result, longer still before
  /// the extra damage (the bar's first drop has to finish).
  final String wait;
}

const _stepWait = 'scoreStep';
const _wordWait = 'showdownPause';
const _bonusWait = 'bonusDamagePause';

/// Every word revealed and scored step by step, then the damage.
/// Driven entirely by the round's ScoreBreakdowns. Tap to skip ahead.
///
/// Each tile lights up with a tick and a rising "+points"; word bonuses
/// and multipliers chime; the total swells as it grows. A pause separates
/// the words and the result. Each loser's HP bar shakes as it drops by
/// the round's damage (with three players two bars can drop, by different
/// amounts). After a big win a bar shakes and drops a second time,
/// by the extra damage, with a "Big win" label, and the result's line
/// changes to name the win and give the HP as a sum ("Crushing win for
/// Ann. Bob loses 7 + 9 HP."). The sum is underlined: a tap on the line
/// says what makes such a win, where a tapped tile's score shows.
/// The bigger the win (big, huge, crushing: [Tuning.marginLevelFor]), the
/// longer the pause before it, the larger the label and the harder the
/// shake (the theme's `bonusDamagePause`, `bigWinLabelScale`, `bigWinForce`,
/// each with a number for the level).
class ShowdownScreen extends StatefulWidget {
  const ShowdownScreen({super.key, required this.controller});

  final GameController controller;

  @override
  State<ShowdownScreen> createState() => _ShowdownScreenState();
}

class _ShowdownScreenState extends State<ShowdownScreen> {
  Timer? _timer;
  bool _started = false;

  /// How many beats are shown, across both words then the result.
  int _revealed = 0;

  /// After the reveal: the tile tapped to see how it scored, as (player
  /// index, position in the word).
  (int, int)? _picked;

  /// After the reveal: the result was tapped to see why a big win costs
  /// extra HP (shown in place of a tile's score).
  bool _winPicked = false;

  RoundResult get _result => widget.controller.state.lastResult!;

  /// Steps shown for one word (a pass is one step). Tile-level item steps
  /// are not shown one by one: the tile lights up with its final value.
  static List<ScoreStep> _shownSteps(ScoreBreakdown b) =>
      b.steps.where((s) => s.changesTotal).toList();

  /// Each player's extra damage for a big win (0 if none): what the round
  /// cost them beyond its own damage.
  List<int> get _bonuses => _result.bonuses;

  /// How big the win over player [i] was: 1 for the smallest margin bonus
  /// (also for a result whose bonus the rules no longer have), 0 with no
  /// extra damage.
  int _levelOf(int i) => _bonuses[i] <= 0
      ? 0
      : math.max(
          1,
          widget.controller.state.tuning.marginLevelFor(
              _result.bestScore, _result.scores[i].total));

  /// The players who lose extra HP for a big win.
  late final List<int> _bigLosers = [
    for (var i = 0; i < _bonuses.length; i++)
      if (_bonuses[i] > 0) i,
  ];

  bool get _hasBonus => _bigLosers.isNotEmpty;

  /// The biggest win of the round (0 with no extra damage).
  late final int _level =
      _bigLosers.fold(0, (most, i) => math.max(most, _levelOf(i)));

  late final List<_Beat> _beats = [
    for (final (n, p) in _result.order.indexed)
      if (_result.scores[p].isPass)
        _Beat(null, wait: n > 0 ? _wordWait : _stepWait)
      else
        for (final (i, s) in _shownSteps(_result.scores[p]).indexed)
          _Beat(s.kind, wait: n > 0 && i == 0 ? _wordWait : _stepWait),
    const _Beat(null, wait: _wordWait),
    if (_hasBonus) const _Beat(null, wait: _bonusWait),
  ];

  /// The beat that shows the result and the round's base damage.
  int get _resultBeat => _beats.length - (_hasBonus ? 2 : 1);

  bool get _resultShown => _revealed > _resultBeat;
  bool get _done => _revealed >= _beats.length;

  /// How much of the damage shows: 0 none yet, 1 the round's base damage,
  /// 2 the extra damage of a big win too.
  int get _damageStage => !_resultShown ? 0 : (_done && _hasBonus ? 2 : 1);

  /// The stage the HP bar animates from (a skip can jump from 0 to 2).
  int _damageStageBefore = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _scheduleNext();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _scheduleNext() {
    if (_done) return;
    final theme = context.gameTheme;
    final key = _beats[_revealed].wait;
    final wait = key == _bonusWait
        ? theme.levelDuration(key, _level)
        : theme.duration(key);
    _timer = Timer(wait, () {
      if (!mounted) return;
      setState(() {
        _damageStageBefore = _damageStage;
        _revealed++;
      });
      _sound(_revealed - 1);
      if (_done) _tellTutorial(TutorialEvents.showdownDone);
      _scheduleNext();
    });
  }

  void _tellTutorial(String event) => TutorialLayer.signal(context, event);

  void _sound(int beat) {
    final sounds = AppScope.soundsOf(context);
    final kind = _beats[beat].kind;
    // The result, and the extra damage after it: the bar drops.
    if (beat >= _resultBeat) {
      if (!_result.isTie) sounds.play(Sfx.damage);
      return;
    }
    switch (kind) {
      case ScoreStepKind.tile:
        sounds.play(Sfx.scoreTile);
      case ScoreStepKind.wordFlat ||
            ScoreStepKind.lengthMultiplier ||
            ScoreStepKind.wordMultiplier:
        sounds.play(Sfx.scoreWord);
      case null:
        sounds.play(Sfx.pass);
      default:
        break;
    }
  }

  void _skip() {
    if (_done) return;
    _timer?.cancel();
    setState(() {
      _damageStageBefore = _damageStage;
      _revealed = _beats.length;
    });
    _sound(_beats.length - 1);
    _tellTutorial(TutorialEvents.showdownDone);
  }

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final state = widget.controller.state;
    final r = _result;
    // Three words get smaller tiles, smaller scores and closer rows, so
    // that they fit a phone's height.
    final three = state.players.length > 2;
    final gap = SizedBox(height: layout.px('padding'));
    final rowGap = three
        ? SizedBox(height: layout.px('showdownRowGapThree'))
        : gap;
    final names = [for (final p in state.players) p.name];

    // Offset of each player's first step in the reveal sequence.
    var offset = 0;
    final rows = <Widget>[];
    for (final p in r.order) {
      final b = r.scores[p];
      final count = b.isPass ? 1 : _shownSteps(b).length;
      final shown = (_revealed - offset).clamp(0, count);
      offset += count;
      rows
        ..add(_WordRow(
          name: names[p],
          tuning: state.tuning,
          tileSizeKey: three ? 'showdownTileThree' : 'showdownTile',
          scoreSizeKey: three ? 'bigNumberThree' : 'bigNumber',
          tileDraw: state.tuning
              .handSizeFor(state.players[p].lettersAtStar(1).length),
          columnTiles: [
            state.tuning.handSize,
            for (final s in r.scores) s.tiles.length,
          ].reduce(math.max),
          breakdown: b,
          shownSteps: shown,
          isWinner: _resultShown && !r.isTie && r.best.contains(p),
          picked: _picked == null ? null : (_picked!.$1 == p ? _picked!.$2 : -1),
          onPick: _done
              ? (i) {
                  setState(() {
                    _picked = (p, i);
                    _winPicked = false;
                  });
                  _tellTutorial(TutorialEvents.tileExplained);
                }
              : null,
        ))
        ..add(rowGap);
    }
    final picked = _picked;
    final explained = picked != null || _winPicked;
    final detail = _winPicked
        ? _winDetail(names)
        : picked == null
            ? [Strings.tapTileHint]
            : _tileDetail(r.scores[picked.$1], picked.$2, state.tuning,
                ItemBook.of(context));

    // The result names the round's own damage. After a big win the line
    // changes with the HP bar's second drop: it names the win (or keeps to
    // who has the best word) and gives each such loser's HP as a sum, the
    // round's damage and the extra damage ("7 + 9 HP").
    int baseDamage(int p) => r.losses[p] - _bonuses[p];
    final stage = _damageStage;
    final String resultText;
    String? bigWinText;
    if (r.isTie) {
      resultText = Strings.tie;
    } else {
      // One winner and one loser (always so with two players): the line
      // the game has always had. Else who has the best word, and what each
      // of the others loses.
      final winner = r.winner, loser = r.loser;
      final single = winner != null && loser != null;
      final best = [for (final p in r.best) names[p]];
      final losses = [for (final p in r.losers) (names[p], baseDamage(p))];
      resultText = single
          ? Strings.roundWinner(names[winner], names[loser], baseDamage(loser))
          : Strings.roundResult(best, losses);
      if (_hasBonus) {
        bigWinText = single
            ? Strings.roundBigWin(names[winner], names[loser],
                baseDamage(loser), _bonuses[loser], _levelOf(loser))
            : Strings.roundResult(best, losses,
                extras: [for (final p in r.losers) _bonuses[p]]);
      }
    }
    // The sums in that line, in its order: underlined, as a link is.
    final sums = [
      for (final p in r.losers)
        if (_bonuses[p] > 0) Strings.hpSum(baseDamage(p), _bonuses[p]),
    ];
    final resultStyle =
        layout.textStyle('bodyText', theme.highlight, weight: FontWeight.bold);
    Widget resultLine = Text(resultText,
        textAlign: TextAlign.center, style: resultStyle);
    if (bigWinText != null) {
      // Both lines keep their room, so nothing moves when one takes the
      // other's place (a line with long names may need a second row).
      resultLine = Stack(
        alignment: Alignment.center,
        children: [
          Opacity(opacity: stage >= 2 ? 0 : 1, child: resultLine),
          Opacity(
            opacity: stage >= 2 ? 1 : 0,
            child: Bump(
              trigger: stage >= 2,
              strength: theme.levelSize('bigWinForce', math.max(1, _level)),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: stage >= 2
                    ? () => setState(() {
                          _picked = null;
                          _winPicked = true;
                        })
                    : null,
                child: Text.rich(
                    TextSpan(
                        children: _withLinks(
                            bigWinText,
                            sums,
                            TextStyle(
                                decoration: TextDecoration.underline,
                                decorationColor: theme.highlight))),
                    key: const ValueKey('big-win'),
                    textAlign: TextAlign.center,
                    style: resultStyle),
              ),
            ),
          ),
        ],
      );
    }

    Widget hpBar(int i) {
      final bonus = _bonuses[i], level = _levelOf(i);
      final base = baseDamage(i);
      // The player's HP after each stage of the damage.
      int hpAt(int s) => switch (s) {
            0 => r.hpBefore[i],
            1 => r.hpBefore[i] - base,
            _ => r.hpAfter[i],
          };
      final bar = HpBar(
        key: ValueKey('hp-$i-$stage'),
        name: names[i],
        hp: hpAt(stage),
        from: hpAt(_damageStageBefore),
        maxHp: state.startingHp,
      );
      if (r.losses[i] <= 0) return bar;
      final style =
          layout.textStyle('bodyText', theme.danger, weight: FontWeight.bold);
      // A bigger win: a larger label and a harder shake. Two big wins in
      // one round keep to the smallest label, or the labels of bars side
      // by side would run into each other.
      final bigStyle = style.copyWith(
          fontSize: style.fontSize! *
              theme.levelSize('bigWinLabelScale',
                  _bigLosers.length > 1 ? 1 : math.max(1, level)));
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Bump(
              // A bar without extra damage shakes once only.
              trigger: bonus > 0 ? stage : math.min(stage, 1),
              style: BumpStyle.shake,
              strength: stage >= 2 && bonus > 0
                  ? theme.levelSize('bigWinForce', math.max(1, level))
                  : 1.0,
              child: bar),
          // The round's damage rises off the right end of the bar, a big
          // win's extra damage from above the bar (after a skip both rise
          // at once, one above the other).
          if (stage >= 1)
            Positioned(
              key: const ValueKey('damage-base'),
              right: 0,
              bottom: 0,
              child: FloatUp(child: Text(Strings.minus(base), style: style)),
            ),
          // It starts above the bar, centred on it, with room at each side:
          // a bigger win has a larger label, which may be wider than the
          // bar.
          if (stage >= 2 && bonus > 0)
            Positioned(
              key: const ValueKey('damage-big-win'),
              top: 0,
              left: -layout.px('hpBarWidth'),
              right: -layout.px('hpBarWidth'),
              child: FractionalTranslation(
                translation: const Offset(0, -1),
                child: Center(
                  child: FloatUp(
                      child: Text(Strings.bigWinDamage(bonus, level),
                          maxLines: 1, softWrap: false, style: bigStyle)),
                ),
              ),
            ),
        ],
      );
    }

    // With a keyboard, Enter does what the button under the result does,
    // once it shows (see [_onKey]).
    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) => _onKey(event),
      child: GestureDetector(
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
              TutorialTarget(
                id: TutorialIds.showdownWords,
                // The result's line is right under the words.
                room: const {AxisDirection.down: TutorialTarget.tight},
                child: Column(mainAxisSize: MainAxisSize.min, children: rows),
              ),
              TutorialTarget(
                id: TutorialIds.showdownResult,
                child: Opacity(
                opacity: _resultShown ? 1 : 0,
                child: Column(
                  children: [
                    resultLine,
                    Text(
                        Strings.income([
                          for (final p in r.order)
                            (state.players[p].name, r.income[p]),
                        ]),
                        style: layout.textStyle('smallText', theme.textMuted)),
                    // How the tapped tile scored (or how to see it), or
                    // what makes the round's big win.
                    TutorialTarget(
                      id: TutorialIds.showdownTile,
                      // The coins' line is right above (this part has a
                      // gap of its own at the top).
                      room: const {AxisDirection.up: TutorialTarget.tight},
                      child: Padding(
                      key: const ValueKey('tile-detail'),
                      padding: EdgeInsets.only(top: layout.px('tileGap')),
                      child: Column(
                        children: [
                          for (final (i, line) in detail.indexed)
                            Text(line,
                                textAlign: TextAlign.center,
                                style: layout.textStyle(
                                    'smallText',
                                    !explained
                                        ? theme.textMuted
                                        : (i == 0 ? theme.highlight : theme.text),
                                    weight: i == 0 && explained
                                        ? FontWeight.bold
                                        : null)),
                        ],
                      ),
                    ),
                    ),
                  ],
                ),
              ),
              ),
              gap,
              TutorialTarget(
                id: TutorialIds.showdownHp,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < state.players.length; i++) ...[
                      if (i > 0) SizedBox(width: layout.px('sectionGap')),
                      hpBar(i),
                    ],
                  ],
                ),
              ),
              SizedBox(height: layout.px('sectionGap')),
              if (_done)
                TutorialTarget(
                  id: TutorialIds.showdownNext,
                  child: GameButton(
                    label: state.isOver
                        ? Strings.seeResult
                        : Strings.nextRound,
                    onPressed: widget.controller.continueFromShowdown,
                  ),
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
      ),
    );
  }

  /// What a tap on the result shows after a big win: each loser's extra
  /// HP, then a line for what makes each kind of win (two kinds in one
  /// line would not fit), with what a pass counts as if one of them
  /// passed.
  List<String> _winDetail(List<String> names) {
    final r = _result, t = widget.controller.state.tuning;
    final big = [
      for (final p in r.losers)
        if (_bonuses[p] > 0) p,
    ];
    final reasons = <String>[];
    for (final p in big) {
      final tier = t.marginTierFor(r.bestScore, r.scores[p].total);
      if (tier == null) continue;
      final reason = Strings.bigWinReason(tier.ratio, _levelOf(p));
      if (!reasons.contains(reason)) reasons.add(reason);
    }
    if (big.any((p) => t.marginCountsPass(r.scores[p].total))) {
      final pass = Strings.passCounts(t.marginPassScore);
      reasons.isEmpty
          ? reasons.add(pass)
          : reasons.last = [reasons.last, pass].join(Strings.sentenceGap);
    }
    return [
      [
        for (final p in big)
          Strings.bigWinShort(names[p], _bonuses[p], _levelOf(p)),
      ].join(Strings.sentenceGap),
      ...reasons,
    ];
  }

  /// Enter leaves the showdown, as Next round (or See result) does. It
  /// does nothing while the words are still being scored, so the Enter
  /// that played a word cannot skip the reveal. In the tutorial, only when
  /// the step asks for that button.
  KeyEventResult _onKey(KeyEvent event) {
    if (!_done ||
        !isEnterPress(event) ||
        !TutorialLayer.keyAllowed(context, const [TutorialIds.showdownNext])) {
      return KeyEventResult.ignored;
    }
    widget.controller.continueFromShowdown();
    return KeyEventResult.handled;
  }
}

/// [text] as spans, with each of [links] (in the order they stand in the
/// text) in [linkStyle].
List<InlineSpan> _withLinks(
    String text, List<String> links, TextStyle linkStyle) {
  final spans = <InlineSpan>[];
  var at = 0;
  for (final link in links) {
    final i = text.indexOf(link, at);
    if (i < 0) continue;
    if (i > at) spans.add(TextSpan(text: text.substring(at, i)));
    spans.add(TextSpan(text: link, style: linkStyle));
    at = i + link.length;
  }
  if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
  return spans;
}

/// How tile [i] of word [b] scored, as lines: a heading ("Gold E scored
/// 40"), the sum ("letter 2 × 9 for Gold = 18, Serif +2, Double Strike ×2,
/// = 40") and what its items did to the whole word, if anything.
List<String> _tileDetail(
    ScoreBreakdown b, int i, Tuning t, Map<String, ItemDef> book) {
  final tile = b.tiles[i];
  final base = tile.baseValue(t);
  final sum = <String>[
    if (tile.isStarter)
      Strings.starterWorth(base)
    else if (tile.star == 0)
      Strings.letterWorth(base)
    else
      Strings.starWorth(t.rarities[tile.rarity].baseValue,
          t.stars[tile.star].valueMultiplier, tile.star),
  ];
  final word = <String>[];
  var changed = false;
  for (final s in b.steps) {
    final id = s.itemId;
    if (id == null) continue;
    switch (s.kind) {
      case ScoreStepKind.tileFlat when s.tileIndex == i:
        sum.add(Strings.byItem(Strings.plus(s.amount), id));
        changed = true;
      case ScoreStepKind.tileMultiplier when s.tileIndex == i:
        sum.add(Strings.byItem(Strings.multiplier(s.amount), id));
        changed = true;
      case ScoreStepKind.wordMultiplier when s.tileIndex == i:
        word.add(Strings.wordBy(Strings.multiplier(s.amount), id));
      // Older saved results have no tile index on word bonuses.
      case ScoreStepKind.wordFlat
          when s.tileIndex == i ||
              (s.tileIndex == null && tile.items.contains(id)):
        word.add(Strings.wordBy(Strings.plus(s.amount), id));
      default:
        break;
    }
  }
  // Chance items on this tile that did not fire.
  for (final id in tile.items.toSet()) {
    if (book[id]?.effect != EffectKind.chanceTileMultiplier) continue;
    final fired = b.steps
        .where((s) =>
            s.kind == ScoreStepKind.tileMultiplier &&
            s.tileIndex == i &&
            s.itemId == id)
        .length;
    if (fired < tile.items.where((x) => x == id).length) {
      sum.add(Strings.missed(id));
    }
  }
  if (changed) sum.add(Strings.equals(b.tileValues[i]));
  return [
    Strings.tileScored(Strings.tileName(tile.letter, tile.star), b.tileValues[i]),
    sum.join(Strings.detailSeparator),
    if (word.isNotEmpty) word.join(Strings.detailSeparator),
  ];
}

/// One player's word in the showdown: name, tiles lighting up as they
/// score, multiplier, running total.
class _WordRow extends StatelessWidget {
  const _WordRow({
    required this.name,
    required this.tuning,
    required this.tileSizeKey,
    required this.scoreSizeKey,
    required this.tileDraw,
    required this.columnTiles,
    required this.breakdown,
    required this.shownSteps,
    required this.isWinner,
    this.picked,
    this.onPick,
  });

  final String name;
  final Tuning tuning;

  /// The theme size of a tile at its largest (smaller with three words).
  final String tileSizeKey;

  /// The theme size of the running score's text (smaller with three
  /// words: the score's line sets the height of a row).
  final String scoreSizeKey;

  /// The player's tile draw, to say how many of the extra tiles their
  /// items add they can draw next turn.
  final int tileDraw;

  /// Tiles the word column has room for: the longest word of the round,
  /// so the rows line up.
  final int columnTiles;
  final ScoreBreakdown breakdown;
  final int shownSteps;
  final bool isWinner;

  /// Null: no tile is picked. Else the picked tile's position in this word,
  /// or -1 if the picked tile is in the other word.
  final int? picked;

  /// Tapping a tile picks it (after the reveal), else null.
  final void Function(int index)? onPick;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final b = breakdown;
    final book = ItemBook.of(context);
    // Long words get smaller tiles, so the row still fits the screen.
    final maxTiles = columnTiles;
    final gapShare = theme.size('tileGap');
    // The other columns, the gap after the name and a margin each side.
    final pad = layout.px('padding');
    final otherColumns = layout.px('nameColumn') +
        layout.px('multiplierColumn') +
        layout.px('scoreColumn') +
        pad + pad + pad;
    final tileSize = math.min(
        layout.px(tileSizeKey),
        (layout.screen.width - otherColumns) /
            (maxTiles + (maxTiles - 1) * gapShare));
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
    ].whereType<String>().toList();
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
        // Each Magnet adds a tile, up to the most a player can draw.
        final drawn = tuning.drawCountFor(tileDraw, e.extraDraw) - tileDraw;
        notes.add(Strings.extraDrawNext(drawn,
            most: drawn < e.extraDraw ? tuning.maxDraw : null));
      }
      if (e.swaps > 0) notes.add(Strings.swapsNext(e.swaps));
    }

    // A tile swells as it lights, and its points rise off it.
    Widget tile(int i) {
      final lit = litTiles.contains(i);
      final pick = onPick;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Bump(
            trigger: (lit, picked == i),
            // When the result shows, a shine runs along the winning word.
            child: Glint(
              play: isWinner,
              order: i,
              radius: theme.size('tileRadius') * tileSize,
              child: TileView.forTile(b.tiles[i], tuning,
                  key: ValueKey('showdown-tile-${b.tiles[i].id}'),
                  size: tileSize,
                  // The letter as played (Chameleon) and, once lit, the
                  // value it scored with its items.
                  letter: b.word.length == b.tiles.length ? b.word[i] : null,
                  value: lit ? b.tileValues[i] : null,
                  // Once a tile is picked, only it stays highlighted.
                  highlighted: lit && (picked == null || picked == i),
                  // Every scored tile is lit: no ring, or the rings of
                  // neighbours would run together.
                  ring: false,
                  dimmed: !lit,
                  showSlots: false,
                  onTap: pick == null ? null : () => pick(i)),
            ),
          ),
          if (lit)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: FloatUp(
                child: Text(Strings.plus(b.tileValues[i]),
                    textAlign: TextAlign.center,
                    style: layout.textStyle('bodyText', theme.highlight,
                        weight: FontWeight.bold)),
              ),
            ),
        ],
      );
    }

    final Widget tiles = b.isPass
        ? Text(shownSteps > 0 ? Strings.passed : '',
            style: layout.textStyle('bodyText', theme.textMuted))
        : TileRow(size: tileSize, children: [
            for (var i = 0; i < b.tiles.length; i++) tile(i),
          ]);

    final scoreText = b.isPass
        ? (shownSteps > 0 ? '${b.total}' : '')
        : running == null
            ? ''
            : finished
                ? '${b.total}'
                : running.toStringAsFixed(running % 1 == 0 ? 0 : 1);
    final scoreStyle = layout.textStyle(
        scoreSizeKey, finished && isWinner ? theme.highlight : theme.text,
        weight: finished ? FontWeight.bold : null);
    // A score with a word of its own ("Nice"), once the word has it.
    final cheer = finished ? Strings.scoreCheers[b.total] : null;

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
          child: Bump(
            trigger: wordSteps.length,
            child: Text(wordSteps.join(' '),
                textAlign: TextAlign.center,
                style: layout.textStyle('bodyText', theme.highlight)),
          ),
        ),
        // The score keeps to one line of its own height: a long one (a half
        // point while counting, or a big total) shrinks to fit the column
        // instead of wrapping, which would push everything below it down.
        Stack(
          clipBehavior: Clip.none,
          children: [
            SizedBox(
              width: layout.px('scoreColumn'),
              height: lineHeightOf(context, scoreText, scoreStyle),
              child: Align(
                alignment: Alignment.centerRight,
                child: Bump(
                  trigger: (running, isWinner),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(scoreText,
                        maxLines: 1,
                        softWrap: false,
                        textAlign: TextAlign.right,
                        style: scoreStyle),
                  ),
                ),
              ),
            ),
            // The score's word rises and fades, once, as the extra damage
            // of a big win does off an HP bar. It starts beside the score,
            // on its left, where the column is empty: above the score it
            // would rise through the score of the row above.
            if (cheer != null)
              Positioned(
                key: const ValueKey('score-cheer'),
                top: 0,
                bottom: 0,
                right: textWidthOf(context, scoreText, scoreStyle) +
                    layout.px('scoreCheerGap'),
                child: Center(
                  child: FloatUp(
                    // In the big win label's red, so that it stands out
                    // from the gold of the points around it.
                    child: Text(cheer,
                        maxLines: 1,
                        softWrap: false,
                        style: layout.textStyle('bodyText', theme.danger,
                            weight: FontWeight.bold)),
                  ),
                ),
              ),
          ],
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
