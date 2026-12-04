import '../engine/tuning.dart';

/// Every user-facing word in one place. Rename anything here.
abstract final class Strings {
  static const gameTitle = 'Type Foundry';
  static const tagline = 'A word duel for two';

  /// Display names for star index 0, 1, 2.
  static const starNames = ['Lead', 'Silver', 'Gold'];

  static String starName(int star) =>
      starNames[star.clamp(0, starNames.length - 1)];

  static const rotateDevice = 'Turn your device sideways to play';

  // ---------------------------------------------------------------- title
  static const continueGame = 'Continue';
  static const newGame = 'New game';
  static const howToPlay = 'How to play';

  // ------------------------------------------------------------- new game
  static const newGameHeading = 'New game';
  static const playerLabel = 'Player';
  static const defaultNames = ['Player 1', 'Player 2'];
  static const start = 'Start';
  static const back = 'Back';
  static const replaceSavedGame =
      'Starting a new game replaces the game in progress.';

  // -------------------------------------------------------------- game bar
  static const menu = 'Menu';
  static String round(int n) => 'Round $n';
  static String lastWord(String name, String word, int score) =>
      word.isEmpty ? '$name passed' : '$name: $word ($score)';
  static const hp = 'HP';

  // --------------------------------------------------------------- curtain
  static String passTo(String name) => 'Pass to $name';
  static String readyButton(String name) => "I'm $name, show my tiles";
  static const noPeeking = 'No peeking!';

  // ------------------------------------------------------------------ turn
  static const yourTurn = 'Spell a word';
  static const clear = 'Clear';
  static const shuffle = 'Shuffle';
  static const pass = 'Pass';
  static const playWord = 'Play word';
  static const tapToSpell = 'Tap tiles to spell a word';
  static String tooShort(int min) => 'Words need at least $min letters';
  static String notAWord(String w) => '$w is not in the word list';
  static String alreadyPlayed(String w) => 'You already played $w';
  static String wordScore(String w, int score) => '$w scores $score';
  static const passConfirmTitle = 'Pass this round?';
  static const passConfirmBody = 'Your word will score 0.';
  static const cancel = 'Cancel';

  // -------------------------------------------------------------- showdown
  static String showdownHeading(int round) => 'Round $round showdown';
  static const passed = 'passed';
  static String multiplier(num m) => '×${_trim(m)}';
  static String roundWinner(String winner, String loser, int damage) =>
      '$winner wins the round. $loser takes $damage damage.';
  static const tie = 'Tie. No damage.';
  static const nextRound = 'Next round';
  static const seeResult = 'See result';
  static const tapToSkip = 'Tap to skip';

  // ------------------------------------------------------------- game over
  static String winsGame(String name) => '$name wins!';
  static String afterRounds(int n) => 'after $n rounds';
  static const rematch = 'Rematch';
  static const titleScreen = 'Title screen';

  // ----------------------------------------------------------- how to play
  static const howToPlayHeading = 'How to play';

  static List<String> howToPlayParagraphs(Tuning t) {
    final mults = [
      for (final m in t.lengthMultipliers)
        if (m.multiplier != 1.0) '${m.minLength} letters ${multiplier(m.multiplier)}',
    ].join(', ');
    return [
      'Each round, both players secretly spell a word. Then you reveal them '
          'together in a showdown.',
      'On your turn you draw ${t.handSize} letter tiles from your bag. Tap '
          'tiles to spell a word of at least ${t.minWordLength} letters, then '
          'tap ${Strings.playWord}. You cannot play the same word twice in a game.',
      'Your score is the sum of your tile values, multiplied by a length '
          'bonus: $mults.',
      'The lower score loses HP. Damage starts at ${t.damageForRound(1)} and '
          'grows as the game goes on. Winning by a lot adds a little more.',
      'Each player starts with ${t.startingHp} HP. Reach 0 and you lose.',
      'Pass the device when the screen tells you to. ${Strings.noPeeking}',
      'Coming soon: a shop to buy new letters, matching three to upgrade '
          'them, and items.',
    ];
  }

  // ------------------------------------------------------------------ items
  /// Item names and one-line texts, keyed by item id in items.json.
  static const itemNames = <String, String>{
    'double_strike': 'Double Strike',
    'lucky': 'Lucky',
    'serif': 'Serif',
    'long_tail': 'Long Tail',
    'capital': 'Capital',
    'full_stop': 'Full Stop',
    'gilded': 'Gilded',
    'spinner': 'Spinner',
    'chameleon': 'Chameleon',
    'anchor': 'Anchor',
    'blotter': 'Blotter',
    'magnet': 'Magnet',
  };

  static const itemTexts = <String, String>{
    'double_strike': 'This tile ×2',
    'lucky': '1-in-3 chance this tile ×3',
    'serif': 'Tiles on either side +2',
    'long_tail': '+1 per letter beyond the 4th',
    'capital': 'If first letter: word ×1.5',
    'full_stop': 'If last letter: +3 coins',
    'gilded': '+1 coin when played',
    'spinner': '1 free reroll next shop',
    'chameleon': 'Can be played as any vowel',
    'anchor': 'Stays in hand if unused',
    'blotter': 'Next turn: swap 1 tile',
    'magnet': 'Next turn: draw 1 extra',
  };

  static String _trim(num m) {
    final s = m.toString();
    return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  }
}
