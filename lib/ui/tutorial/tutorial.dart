import '../../engine/game_script.dart';

/// What finishes a tutorial step.
enum TutorialUntil {
  /// The player taps Next.
  next,

  /// The last step: the player keeps playing or leaves.
  end,

  /// A tile of [TutorialStep.letter] is on the bench.
  onBench,

  /// A bought tile of [TutorialStep.letter] is in play.
  inPlay,

  /// The player owns [TutorialStep.count] bought tiles of the letter.
  owns,

  /// The player owns the letter at [TutorialStep.star] or better.
  star,

  /// The player's hand is drawn and they are spelling.
  spelling,

  /// The word row spells this round's scripted word.
  word,

  /// The player has played their word (or passed).
  submitted,

  /// The showdown has finished revealing the words.
  showdownDone,

  /// The player has tapped a showdown tile to see how it scored.
  tileExplained,

  /// [TutorialStep.round] has begun.
  round,

  /// The player's shop is open.
  myShop,

  /// The match-3 reveal is over.
  revealDone,

  /// The player has rerolled.
  rerolled,

  /// [TutorialStep.item] is in the player's item tray.
  itemInTray,

  /// The player's tiles hold [TutorialStep.count] items in all.
  attached,

  /// The player's shop is locked.
  locked,

  /// A draft is on.
  drafting,

  /// It is the player's pick in the draft.
  myDraftPick,

  /// The player has tapped a draft item.
  draftChosen,

  /// The player has taken their draft item.
  draftTaken,
}

/// One step of the tutorial: what it points at and what finishes it. Its
/// text is `Strings.tutorialText(id, …)`.
class TutorialStep {
  const TutorialStep({
    required this.id,
    this.targets = const [],
    required this.until,
    this.hidden = false,
    this.letter,
    this.count,
    this.star,
    this.round,
    this.item,
  });

  final String id;

  /// Ids of the [TutorialTarget]s to light up. The player can tap them,
  /// unless the step waits for Next.
  final List<String> targets;
  final TutorialUntil until;

  /// Shows nothing and lets the game run until the step is done (the
  /// computer's turn, an animation).
  final bool hidden;

  final String? letter;
  final int? count;
  final int? star;
  final int? round;
  final String? item;

  /// The player finishes the step with a button in its text box.
  bool get waitsForButton =>
      until == TutorialUntil.next || until == TutorialUntil.end;

  factory TutorialStep.fromJson(Map<String, dynamic> j) => TutorialStep(
        id: j['id'] as String,
        targets: List<String>.from((j['targets'] ?? const []) as List),
        until: TutorialUntil.values.byName(j['until'] as String),
        hidden: (j['hidden'] ?? false) as bool,
        letter: (j['letter'] as String?)?.toUpperCase(),
        count: j['count'] as int?,
        star: j['star'] as int?,
        round: j['round'] as int?,
        item: j['item'] as String?,
      );
}

/// The tutorial (`assets/config/tutorial.json`): its scripted game and its
/// steps.
class Tutorial {
  const Tutorial({required this.script, required this.steps});

  final TutorialScript script;
  final List<TutorialStep> steps;

  factory Tutorial.fromJson(Map<String, dynamic> j) => Tutorial(
        script: TutorialScript.fromJson(j),
        steps: [
          for (final s in j['steps'] as List)
            TutorialStep.fromJson(Map<String, dynamic>.from(s as Map)),
        ],
      );
}
