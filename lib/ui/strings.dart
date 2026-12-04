import '../engine/tuning.dart';

/// Every user-facing word in one place. Rename anything here.
abstract final class Strings {
  static const gameTitle = 'Type Foundry';
  static const tagline = 'A word duel for two';

  /// Display names for star index 0, 1, 2.
  static const starNames = ['Lead', 'Silver', 'Gold'];

  static String starName(int star) =>
      starNames[star.clamp(0, starNames.length - 1)];

  /// Drawn once per star above the first in a tile's corner.
  static const starPip = '★';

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

  // ------------------------------------------------------------------ shop
  static const shopRow = 'Shop';
  static const benchRow = 'Bench';
  static const inPlayRow = 'In play';
  static String tileCount(int n) => '$n ${n == 1 ? 'tile' : 'tiles'}';
  static const noneInPlay = 'None yet';
  static const ownedMark = '✓';
  static const ownedHint = '$ownedMark marks letters you already own';
  static const coins = 'coins';
  static String reroll(int cost) => 'Reroll: $cost ${cost == 1 ? 'coin' : 'coins'}';
  static const rerollFree = 'Reroll: free';
  static const lockShop = 'Lock shop';
  static const unlockShop = 'Unlock shop';
  static const putIntoPlay = 'Put into play';
  static const sell = 'Sell';
  static String sellFor(int coins) => 'Sell: +$coins';
  static const drawTiles = 'Draw tiles';
  static String tapToBuy(String name) => '$name, tap a letter to buy it';
  static const matchHint = 'A highlighted letter completes a match 3!';
  static const lockedHint = 'Locked: these letters stay for your next turn';
  static const benchTileHint =
      'Put it into play to draw it this turn, or sell it for full price';
  static const inPlayTileHint = 'Tiles in play sell for half price';
  static const notEnoughCoins = 'Not enough coins';
  static const benchFull = 'Your bench is full: sell a tile or put one into play';
  static const cannotDoThat = "You can't do that now";
  /// "A", "Silver A", "Gold A".
  static String tileName(String letter, int star) =>
      star == 0 ? letter : '${starName(star)} $letter';
  static String putIntoPlayTitle(String tile) => 'Put $tile into play?';
  static const putIntoPlayBody = 'It goes on top of your bag, so you draw it '
      'this turn. It cannot go back to the bench.';
  static String sellTitle(String tile, int coins) =>
      'Sell $tile for $coins ${coins == 1 ? 'coin' : 'coins'}?';
  static const sellBenchBody =
      'From the bench you get back everything you paid for it.';
  static const sellInPlayBody = 'Tiles in play sell for half price.';
  static String fused(String letter, int star, {required bool onBench}) =>
      'Match 3! $letter is now ${starName(star)}. '
      '${onBench ? 'It is on your bench.' : 'You will draw it this turn.'}';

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
  static String income(List<(String, int)> paid) =>
      'Coins: ${[for (final (name, n) in paid) '$name +$n'].join(', ')}';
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
    final silver = starName(1), gold = starName(2);
    final cheapest = t.rarities.first.cost, dearest = t.rarities.last.cost;
    return [
      'Each round, both players secretly build up their letters and spell a '
          'word. Then you reveal the words together in a showdown.',
      'Your turn starts in your shop. Tap a letter to buy it ($cheapest to '
          '$dearest coins; rarer letters are worth more). It goes to your '
          'bench. Reroll (${t.rerollCost} coins) for new letters, or lock '
          'the shop to keep its letters for your next turn.',
      'Bench tiles are not in your bag yet. Tap one and choose '
          '${Strings.putIntoPlay}: it goes on top of your bag, so you draw it '
          'this turn. Your ${t.starters.length} starting tiles are always in '
          'play. The In play row shows every tile you draw from.',
      'Match 3: own ${t.fuseCount(0)} of the same shop letter and they fuse '
          'into one $silver tile worth ${t.stars[1].valueMultiplier} times as '
          'much. ${t.fuseCount(1)} ${silver}s make a $gold, worth '
          '${t.stars[2].valueMultiplier} times as much as the plain letter. A '
          'highlighted letter in the shop completes a match. Letters you '
          'already own are marked $ownedMark and turn up in your shop more often.',
      'Sell a tile from the bench for what you paid, or from play for half. '
          'Starting tiles cannot be sold.',
      'When you are done shopping, tap ${Strings.drawTiles}: you draw '
          '${t.handSize} letter tiles from your bag. Tap tiles to spell a word '
          'of at least ${t.minWordLength} letters, then tap ${Strings.playWord}. '
          'You cannot play the same word twice in a game.',
      'Your score is the sum of your tile values, multiplied by a length '
          'bonus: $mults.',
      'The lower score loses HP. Damage starts at ${t.damageForRound(1)} and '
          'grows as the game goes on. Winning by a lot adds a little more.',
      'Each player starts with ${t.startingHp} HP and ${t.startingCoins} '
          'coins. Reach 0 HP and you lose.',
      'After each showdown you both get coins: ${t.stipendForRound(1)} at '
          'first, rising to ${t.stipendByRound.last}. You also get 1 for every '
          '${t.interestStep} coins you kept (up to ${t.interestCap}), and the '
          "round's loser gets ${t.loserBonus} more.",
      'Pass the device when the screen tells you to. ${Strings.noPeeking}',
      'Coming soon: items.',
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
