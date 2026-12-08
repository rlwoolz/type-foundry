import '../engine/game_script.dart';
import '../engine/game_state.dart';
import '../engine/item.dart';
import '../engine/merge.dart';
import '../engine/player_state.dart';
import '../engine/scoring.dart';
import '../engine/tuning.dart';

/// A lookup table How to play can open: every letter, every round, every
/// item.
enum HelpTable { letters, rounds, items }

/// A section of the How to play screen: a heading, its text, and the lookup
/// tables it links to.
class HelpSection {
  const HelpSection({
    required this.heading,
    required this.body,
    this.tables = const [],
  });

  final String heading;
  final String body;
  final List<HelpTable> tables;
}

/// A chapter of the How to play screen: a short name for its button, and
/// its sections.
class HelpChapter {
  const HelpChapter({required this.name, required this.sections});

  final String name;
  final List<HelpSection> sections;
}

/// Every user-facing word in one place. Rename anything here.
///
/// A title at the top of a screen or a dialog has capitals like a book
/// title ("Item Draft", "Round 3 Showdown", "How to Play"). Buttons,
/// section headings and questions are sentences.
abstract final class Strings {
  static const gameTitle = 'Forgeword';

  /// Letters of [gameTitle] drawn as white starting tiles on the title
  /// screen, so no two tiles of one colour sit side by side. Keep in step
  /// with the title when renaming.
  static const titleStarterLetters = 'OD';
  static const tagline = 'A battle of words and mettle';

  /// Display names for star index 0, 1, 2.
  static const starNames = ['Lead', 'Silver', 'Gold'];

  static String starName(int star) =>
      starNames[star.clamp(0, starNames.length - 1)];

  /// Drawn once per star above the first in a tile's corner.

  static const rotateDevice = 'Turn your device sideways to play.';

  // ---------------------------------------------------------------- title
  static const continueGame = 'Continue';
  static const newGame = 'New game';
  static const howToPlay = 'How to play';
  static const settings = 'Settings';

  // ------------------------------------------------------------- settings
  static const settingsHeading = 'Settings';
  static const lookLabel = 'Look';
  static const soundLabel = 'Sound';
  static const soundOn = 'On';
  static const soundOff = 'Off';
  static const settingsNote = 'Your settings are saved on this device.';
  static const turnTimerLabel = 'Turn timer';
  static const turnTimerNote =
      'The turn timer limits the time each player has to spell a word. When '
      'the time runs out, the game plays your word if it is valid. '
      'Otherwise, you pass.';

  /// A turn timer choice: "Off", "30 seconds", "1 minute", "5 minutes".
  static String turnTimerOption(int seconds) {
    if (seconds <= 0) return soundOff;
    final minutes = seconds ~/ 60, rest = seconds % 60;
    return [
      if (minutes > 0) '$minutes ${plural(minutes, 'minute', 'minutes')}',
      if (rest > 0) '$rest ${plural(rest, 'second', 'seconds')}',
    ].join(' ');
  }

  /// The countdown while spelling: "Time left: 1:05".
  static String timeLeft(int seconds) => 'Time left: ${seconds ~/ 60}:'
      '${(seconds % 60).toString().padLeft(2, '0')}';

  // ------------------------------------------------------------- new game
  static const newGameHeading = 'New Game';
  static const playerLabel = 'Player';
  static const defaultNames = ['Player 1', 'Player 2', 'Player 3'];

  /// The two choices at the top of the New Game screen: how many players,
  /// and how many of them the computer plays.
  static const playersLabel = 'Players';
  static const computerPlayersLabel = 'Computer players';
  static const start = 'Start';
  static const back = 'Back';
  static const replaceSavedGame =
      'Starting a new game replaces the game in progress.';
  static const yourName = 'Your name';
  static const difficulty = 'Computer difficulty';

  /// One per level in bots.json, easiest first.
  static const botLevelNames = [
    'Easy',
    'Medium',
    'Hard',
    'Very hard',
    'Expert',
  ];
  static const botLevelNotes = [
    'Knows everyday words and shops sensibly.',
    'A fair match for a casual speller.',
    'Knows most words and shops well.',
    'Knows most words and shops like an expert.',
    'Always finds the best word and shops like an expert.',
  ];
  static String botLevel(int level) =>
      '${botLevelNames[level - 1]}: ${botLevelNotes[level - 1]}';

  /// The computer opponent's name: "Bot " and one of [aiNames], at random.
  /// (It was "AI Finn" until testers read the AI as the name Al.)
  /// The names are common American first names, short and of at most two
  /// syllables, each with its own first letter (Robert, December 2026).
  static String aiName(String name) => 'Bot $name';
  static const aiNames = [
    'Amy', 'Ben', 'Chris', 'Dan', 'Emma', 'Frank', 'Grace', 'Hank', 'Ivy',
    'Jack', 'Kate', 'Luke', 'Max', 'Nora', 'Owen', 'Pam', 'Quinn', 'Rose',
    'Sam', 'Tom', 'Vince', 'Will', 'Zoe',
  ];

  // ------------------------------------------------------ computer's turn
  static String botTurn(String name) => "$name's turn";
  static const botThinking = 'Shopping and spelling…';
  static String draftBotPicking(String name) => '$name is picking…';

  // -------------------------------------------------------------- game bar
  static const menu = 'Menu';
  static String round(int n) => 'Round $n';
  static String lastWord(String name, String word, int score) =>
      word.isEmpty ? '$name passed' : '$name: $word ($score)';
  static const hp = 'HP';

  /// The first mention in How to play and the tutorial spells it out.
  static const hpLong = 'Health Points ($hp)';

  // --------------------------------------------------------------- curtain
  static String passTo(String name) => 'Pass to $name';
  static String readyButton(String name) => "I'm $name, show my tiles";
  static const noPeeking = 'No peeking!';

  // ------------------------------------------------------------------ shop
  static const shopRow = 'Shop';
  static const bagRow = 'Bag';

  /// The row under the Bag row: the tiles already drawn, which are out of
  /// the bag until it runs out.
  static const drawnRow = 'Drawn';
  static const bagEmpty =
      'Your bag is empty. The drawn tiles go back into it when you draw.';
  static const drawnEmpty = 'None yet.';

  /// Under the Bag row's name: how many tiles are still to draw before the
  /// bag is refilled. Breaks only before "tiles".
  static String bagLeft(int left, int total) =>
      '$left\u00A0of\u00A0$total tiles\u00A0left';
  static String tileCount(int n) => '$n ${n == 1 ? 'tile' : 'tiles'}';
  static const ownedHint = 'A check mark shows a letter you already own.';
  static const coins = 'coins';
  static const rerollName = 'Reroll';
  static String reroll(int cost) => '$rerollName: ${coinCount(cost)}';
  static const rerollFree = '$rerollName: free';
  static const lockShop = 'Lock shop';
  static const unlockShop = 'Unlock shop';
  static const sell = 'Sell';
  static String sellFor(int coins) => '$sell: ${coinCount(coins)}';
  static const drawTiles = 'Draw tiles';

  /// The shop's draw button: how many tiles this turn's hand holds.
  static String drawCount(int n) => 'Draw ${tileCount(n)}';

  /// The name for how many tiles a player draws each turn. Always this,
  /// never "hand size" or "word length".
  static const tileDraw = 'Tile draw';

  /// In the shop, after a coin showing the total: what the last showdown
  /// paid, part by part. Reads on from the coin: "(5) coins received after
  /// the last round: 4 for the round, 1 interest".
  static String incomeLine(Income i) =>
      '${plural(i.total, 'coin', 'coins')} received after the last round: ${[
        '${i.perRound} for the round',
        if (i.interest > 0) '${i.interest} interest',
        if (i.forLosing > 0) '${i.forLosing} for losing',
        if (i.fromItems > 0) '${i.fromItems} from items',
      ].join(', ')}';
  static String tapToBuy(String name) => '$name, tap a letter to buy it.';
  static const forgeHint = 'Buy a highlighted letter to forge a Silver tile.';
  static const lockedHint =
      'Your shop is locked. It keeps these letters next turn and refills '
      'its empty slots.';
  static const sellFullHint =
      'You bought this tile this turn, so it sells for full price.';
  static const sellHalfHint = 'This tile sells for half price.';
  static const bagRefilled =
      'Your bag ran out last turn, so the tiles you had drawn went back '
      'into it.';
  static const notEnoughCoins = 'You do not have enough coins.';
  static const cannotDoThat = 'You cannot do that now.';
  /// "A", "Silver A", "Gold A".
  static String tileName(String letter, int star) =>
      star == 0 ? letter : '${starName(star)} $letter';

  static String sellTitle(String tile, int coins) =>
      'Sell $tile for $coins ${coins == 1 ? 'coin' : 'coins'}?';
  static String buyItemTitle(String item, int coins) =>
      'Buy $item for ${coinCount(coins)}?';
  static String buyItemBody(String text) =>
      '$text The item goes to your item tray.';
  static const buy = 'Buy';
  static const sellFullBody =
      'You bought this tile this turn, so it sells for the full price you '
      'paid.';
  static const sellHalfBody =
      'This tile sells for half the price you paid. Only a tile you bought '
      'this turn sells for the full price.';

  // The same question for an item in the item tray.
  static const sellItemFullBody =
      'You bought this item this turn, so it sells for the full price you '
      'paid.';
  static const sellItemHalfBody =
      'This item sells for half the shop\'s price for an item. Only an item '
      'you bought this turn sells for the full price.';

  /// Over the big tile of the forge reveal.
  static const upgradeHeading = 'Forged!';

  /// Under it, when the tile is a letter's first Silver.
  static String tileDrawGrows(int n, {required int from}) =>
      'Your tile draw increases from $from to $n tiles.';

  /// Under it, when the tile is a Gold: the shop then asks which starting
  /// tile to remove.
  static const goldRemovesStarter =
      'Next, you may remove one of your starting tiles.';

  /// At the foot of the forge reveal, which stays until a tap.
  static const tapToContinue = 'Tap anywhere to continue.';

  // A Gold's reward: removing a starter (after the forge reveal).
  static const removeStarterTitle = 'Remove a starting tile?';
  static String removeStarterBody(String gold) =>
      'Because you forged a $gold, you may permanently remove one of your '
      'starting tiles from the game.';
  static const keepStarters = 'Keep them all';
  static const removeStarter = 'Remove';
  static String removeStarterNamed(String letter) => 'Remove $letter';
  static String starterRemoved(String letter) =>
      'Your starting tile $letter has been removed from the game.';

  /// [returned] are the items the forge sent back to the tray, and [slots]
  /// the item slots of the forged tile: the line names each item and says
  /// why it went back.
  static String fused(String letter, int star,
      {List<ReturnedItem> returned = const [], int slots = 0}) {
    final repeats = [
      for (final r in returned)
        if (r.repeat) itemName(r.id),
    ];
    final noRoom = [
      for (final r in returned)
        if (!r.repeat) itemName(r.id),
    ];
    return 'Forged! Your $letter is now ${starName(star)}. '
        'You will draw it this turn.'
        '${repeats.isEmpty ? '' : ' ${listAnd(repeats)} went back to your '
            'item tray. $oneOfEachItem'}'
        '${noRoom.isEmpty ? '' : ' A ${starName(star)} tile holds $slots '
            'items, so ${listAnd(noRoom)}, the '
            '${plural(noRoom.length, 'item', 'items')} you attached last, '
            'went back to your item tray.'}';
  }

  // ------------------------------------------------------------------ turn
  /// Over the hand while spelling: whose turn it is.
  static String yourTurn(String name) => '$name, spell a word.';
  static const clear = 'Clear';
  static const shuffle = 'Shuffle';

  /// How to put the hand in another order (How to play).
  static const rearrangeHand =
      'To put the tiles in your hand in another order, drag a tile to '
      'another place in your hand, or tap $shuffle.';
  static const pass = 'Pass';
  static const playWord = 'Play word';
  static const tapToSpell = 'Tap tiles to spell a word.';
  static String tooShort(int min) => 'A word needs at least $min letters.';
  static String notAWord(String w) => '$w is not in the word list.';
  static String alreadyPlayed(String w) => 'You already played $w.';
  static String wordScore(String w, int score) =>
      '$w scores ${pointCount(score)}.';

  /// Under the score while spelling: how it is worked out, so the length
  /// bonus is in plain sight. "5 tile points × 1.25 for 5 letters = 6.25,
  /// rounded to 6", or with items "(12 tile points + 4 Consonance) × 1.5 for
  /// 6 letters × 1.5 Capital". A word too short for a length bonus says
  /// where the bonus starts.
  static String scoreParts(ScoreBreakdown b, Tuning t) {
    final sum = b.tileValues.fold<num>(0, (a, v) => a + v);
    final n = b.tiles.length;
    final tiles = '${number(sum)} tile ${sum == 1 ? 'point' : 'points'}';
    final adds = [
      for (final s in b.steps)
        if (s.kind == ScoreStepKind.wordFlat)
          ' + ${number(s.amount)} ${itemName(s.itemId ?? '')}',
    ];
    final times = [
      for (final s in b.steps)
        if (s.kind == ScoreStepKind.lengthMultiplier)
          ' × ${number(s.amount)} for $n letters'
        else if (s.kind == ScoreStepKind.wordMultiplier)
          ' × ${number(s.amount)} ${itemName(s.itemId ?? '')}',
    ];
    final base = adds.isEmpty || times.isEmpty
        ? '$tiles${adds.join()}'
        : '($tiles${adds.join()})';
    if (times.isEmpty) {
      final bonusFrom = [
        for (final m in t.lengthMultipliers)
          if (m.multiplier > 1) m.minLength
      ];
      return bonusFrom.isEmpty
          ? base
          : '$base. Words of ${bonusFrom.first} or more letters earn a '
              'length bonus.';
    }
    // The exact total before rounding (two decimals are enough to show it).
    final exact = b.steps.length < 2
        ? b.total.toDouble()
        : b.steps[b.steps.length - 2].running;
    final shown = (exact * 100).round() / 100;
    return '$base${times.join()}'
        '${shown == b.total ? '' : ' = ${number(shown)}, rounded to ${b.total}'}';
  }
  static const passConfirmTitle = 'Pass this round?';
  static const passConfirmBody = 'You will score 0 points this round.';
  static const cancel = 'Cancel';

  // -------------------------------------------------------------- showdown
  static String showdownHeading(int round) => 'Round $round Showdown';
  static const passed = 'Passed';

  /// A word for a score: it rises off a word's score in the showdown when
  /// the word ends on exactly that many points (Robert, 7 December 2026).
  static const scoreCheers = <int, String>{69: 'Nice'};
  static String multiplier(num m) => '×${_trim(m)}';
  static String plus(num n) => '+${_trim(n)}';
  static String minus(num n) => '−${_trim(n)}';
  static String roundWinner(String winner, String loser, int damage) =>
      '$winner wins the round. $loser loses $damage HP.';
  static const tie = 'Tie. Nobody loses HP.';

  /// The result with three players: who has the best word, and what each
  /// of the others loses. "Ann has the best word. Bob loses 1 HP and Kai
  /// loses 5 HP."
  ///
  /// After a big win, a loser's extra HP ([extras], in the order of
  /// [losses]) is added as a sum: "Bob loses 2 + 6 HP and Kai loses 5 HP."
  static String roundResult(List<String> best, List<(String, int)> losses,
          {List<int>? extras}) =>
      '${listAnd(best)} ${best.length == 1 ? 'has' : 'have'} the best word. '
      '${listAnd([
            for (final (i, (name, n)) in losses.indexed)
              '$name loses '
                  '${(extras?[i] ?? 0) > 0 ? hpSum(n, extras![i]) : '$n $hp'}',
          ])}.';

  /// What a loser loses in a round with a big win: the round's own damage
  /// and the extra damage, as a sum ("7 + 9 HP"). The showdown underlines
  /// it in its result: a tap there says why.
  static String hpSum(int base, int extra) => '$base + $extra $hp';

  /// The result of a round with one winner and one loser once a big win's
  /// extra damage has shown: "Crushing win for Ann. Bob loses 7 + 9 HP."
  static String roundBigWin(
          String winner, String loser, int base, int extra, int level) =>
      '${winName(level)} for $winner. $loser loses ${hpSum(base, extra)}.';

  /// The names of a win by a wide margin, which costs the loser extra HP,
  /// from the smallest margin bonus to the largest
  /// ([Tuning.marginLevelFor]).
  static const winNames = ['Big win', 'Huge win', 'Crushing win'];

  /// The name of a win of [level] (1 for the smallest margin bonus); a
  /// level past the last name has the last name.
  static String winName(int level) =>
      winNames[(level - 1).clamp(0, winNames.length - 1)];

  // What a tap on the showdown's result shows after a big win, where a
  // tapped tile's score shows: a sentence for each loser of extra HP, then
  // what makes such a win.

  /// "Huge win: Bob loses 6 extra HP."
  static String bigWinShort(String loser, int extra, int level) =>
      '${winName(level)}: $loser loses $extra extra $hp.';

  /// "A huge win is a score at least 3 times the loser's score."
  static String bigWinReason(num ratio, int level) =>
      'A ${winName(level).toLowerCase()} is a score at least '
      '${number(ratio)} times the loser\'s score.';

  /// Against a pass, which counts as [passScore] points for these wins.
  static String passCounts(int passScore) =>
      'A pass counts as ${pointCount(passScore)}.';

  /// The label that rises off the loser's HP bar with the extra damage.
  static String bigWinDamage(int extra, int level) =>
      '${winName(level)} ${minus(extra)}';
  static String income(List<(String, int)> paid) =>
      'Coins: ${[for (final (name, n) in paid) '$name +$n'].join(', ')}';
  static const nextRound = 'Next round';
  static const seeResult = 'See result';
  static const tapToSkip = 'Tap to skip.';

  // How one showdown tile scored (tap a tile after the reveal).
  static const tapTileHint = 'Tap a tile to see how it scored.';
  static String tileScored(String tile, num value) =>
      '$tile scored ${pointCount(value)}.';
  static String starterWorth(num value) => 'starting tile: ${number(value)}';
  static String letterWorth(num value) => 'letter: ${number(value)}';
  static String starWorth(num base, num times, int star) =>
      'letter ${number(base)} × ${number(times)} for ${starName(star)} '
      '= ${number(base * times)}';
  static String byItem(String change, String itemId) =>
      '${itemName(itemId)} $change';
  static String missed(String itemId) => '${itemName(itemId)} missed';
  static String equals(num value) => '= ${number(value)}';
  static String wordBy(String change, String itemId) =>
      '${itemName(itemId)}: word $change';
  static const detailSeparator = ',  ';

  /// Between two sentences on one line.
  static const sentenceGap = ' ';

  // ------------------------------------------------------------- game over
  static String winsGame(String name) => '$name wins!';

  /// Two or more players end with the same, highest HP.
  static String shareWin(List<String> names) =>
      '${listAnd(names)} share the win!';

  /// Under the winner with three players: what everyone has left, the most
  /// first. "HP left: Ann 31, Kai 12, Bob 0".
  static String hpLeft(List<(String, int)> left) =>
      '$hp left: ${[for (final (name, n) in left) '$name $n'].join(', ')}';
  static String afterRounds(int n) =>
      'The game lasted $n ${plural(n, 'round', 'rounds')}.';
  static const rematch = 'Rematch';
  static const titleScreen = 'Title screen';

  // ----------------------------------------------------------- how to play
  static const howToPlayHeading = 'How to Play';
  static const rarerLettersRise =
      'Rarer letters appear more often as the game goes on.';

  /// The lookup tables How to play can open: the link under a section, and
  /// the dialog's title.
  static String helpTableLink(HelpTable table) => switch (table) {
        HelpTable.letters => 'See all letters',
        HelpTable.rounds => 'See the round table',
        HelpTable.items => 'See all items',
      };
  static String helpTableTitle(HelpTable table) => switch (table) {
        HelpTable.letters => 'All Letters',
        HelpTable.rounds => 'Round by Round',
        HelpTable.items => 'All Items',
      };

  static const lettersTableHeaders = [
    'Letters',
    'Price',
    'Points',
    'Copies of each',
  ];
  static List<String> lettersTableNotes(Tuning t) => [
        'Copies of each: how many tiles of each letter the shared supply '
            'holds for all players.',
        'Your ${t.starterCount} starting tiles score '
            '${pointCount(t.starterValue)} each. ${startingLetters(t)} The '
            'shop does not sell starting tiles, and they are not part of '
            'the supply.',
        if (t.stars.length > 2)
          'A ${starName(1)} tile scores '
              '${number(t.stars[1].valueMultiplier)} times as many points '
              'as the plain letter, and a ${starName(2)} tile '
              '${number(t.stars[2].valueMultiplier)} times as many.',
      ];

  /// Which letters the starting tiles are: the ones every game has, and
  /// the ones picked by chance (A to Z).
  static String startingLetters(Tuning t) {
    final random = t.starterCount - t.starters.length;
    if (random <= 0) return 'They are ${listAnd(t.starters)}.';
    final pool = [...t.randomStarterPool]..sort();
    return 'Every game has ${listAnd(t.starters)}. The other $random are '
        'picked at random for each game from ${listAnd(pool)}.';
  }

  static List<String> roundsTableHeaders(Tuning t) => [
        'Round',
        'Coins',
        '$hp lost',
        for (final r in t.rarities) '${r.cost}-coin letters',
      ];
  static String roundsLabel(int from, int? to) => to == null
      ? '$from and later'
      : (from == to ? '$from' : '$from to $to');
  static String fromAmount(int n) => 'from $n';
  static String percent(num n) => '${number(n)}%';
  static List<String> roundsTableNotes(Tuning t) => [
        'Coins: what each player receives after the showdown of that round. '
            'Interest and the ${coinCount(t.loserBonus)} for the loser of '
            'the round are extra.',
        '$hp lost: what the loser of that round loses. A win by many points '
            'costs extra $hp.${damageGrowth(t)}',
        if (t.maxPlayers > 2)
          'With three players, the player with the lowest score loses this '
              'much. The player in between loses ${secondPlaceShare(t)}.',
        'The other columns show how many of the letters in your shop cost '
            'that many coins, on average.',
      ];

  static const itemsTableHeaders = ['', 'Item', 'What it does'];

  /// The rules as chapters, each a few short sections, with numbers from
  /// the tuning. The screen shows one chapter at a time.
  static List<HelpChapter> howToPlayChapters(Tuning t,
      {List<ItemDef> items = const []}) {
    final mults = [
      for (final m in t.lengthMultipliers)
        if (m.multiplier != 1.0)
          '${m.minLength}${m == t.lengthMultipliers.last ? ' or more' : ''} '
              'letters ${multiplier(m.multiplier)}',
    ].join(', ');
    final growing = t.handSizePerUpgradedLetter > 0 && t.maxHandSize > t.handSize;
    // Only worth saying when an item in the game adds tiles to a draw.
    final extraDraw =
        items.any((d) => d.effect == EffectKind.extraDrawNextTurn);
    final silver = starName(1), gold = starName(2);
    final cheapest = t.rarities.first.cost, dearest = t.rarities.last.cost;
    final match = t.fuseCount(0);
    final often = number(t.ownedLetterWeight);
    final extraTiles = '${t.handSizePerUpgradedLetter} more '
        '${plural(t.handSizePerUpgradedLetter, 'tile', 'tiles')}';
    final interest = '${t.interestPerStep} extra '
        '${plural(t.interestPerStep, 'coin', 'coins')}';
    final slots = listAnd([
      for (var i = 0; i < t.stars.length; i++)
        i == 0
            ? 'A bought tile holds ${t.stars[i].itemSlots} '
                '${plural(t.stars[i].itemSlots, 'item', 'items')}'
            : 'a ${starName(i)} tile holds ${t.stars[i].itemSlots}',
    ]);
    // Copies of each letter in the shared supply: the fewest and the most.
    final copies = [for (final r in t.rarities) r.poolCopies]..sort();
    final supply = copies.first == copies.last
        ? '${copies.first} copies of each letter'
        : '${copies.first} to ${copies.last} copies of each letter';
    final hasBigWins = t.marginBonuses.isNotEmpty;
    final three = t.maxPlayers > 2;

    final basics = HelpChapter(name: 'Basics', sections: [
      HelpSection(
        heading: 'The game',
        body: '$gameTitle is a word '
            '${three ? 'battle for two or three' : 'duel for two'} '
            'players. Each player starts '
            'with ${t.startingHp} $hpLong and ${coinCount(t.startingCoins)}. '
            'The first player to reach 0 HP loses the game.',
      ),
      const HelpSection(
        heading: 'A round',
        body: 'Each round, every player takes a turn. On your turn, you shop '
            'for letter tiles. Then you draw tiles from your bag and '
            'secretly spell a word. After the last turn, the showdown '
            'reveals the words. A player whose word scores less than the '
            'best word loses HP. Then every player receives coins for the '
            'next round.',
      ),
      HelpSection(
        heading: 'Starting tiles',
        body: 'Each player starts with ${t.starterCount} starting tiles in '
            'their bag. ${startingLetters(t)} Every player starts with the '
            'same tiles. A starting tile scores '
            '${pointCount(t.starterValue)}.',
      ),
      HelpSection(
        heading: 'Players',
        body: '${three ? 'On the $newGameHeading screen, choose two or three '
                'players. ' : ''}'
            'When more than one person plays, pass the device when the '
            'screen tells you to. $noPeeking',
      ),
      HelpSection(
        heading: computerPlayersLabel,
        body: 'The computer can play one of the players'
            '${three ? ', or two of three' : ''}. On the $newGameHeading '
            'screen, choose the number of computer players. '
            'Then choose a difficulty from 1 '
            '(${botLevelNames.first.toLowerCase()}) to '
            '${botLevelNames.length} (${botLevelNames.last.toLowerCase()}). '
            'A computer player follows the same rules and sees only its '
            'own tiles. To play alone, let the computer play every other '
            'player.',
      ),
      if (three)
        HelpSection(heading: threePlayersHeading, body: threePlayersRule(t)),
    ]);

    final shop = HelpChapter(name: 'Shop', sections: [
      HelpSection(
        heading: 'Buying letters',
        body: 'Your turn starts in your shop. Tap a letter to buy it. '
            'Letters cost $cheapest to $dearest coins. Rarer letters cost '
            'more and score more points. A letter you buy goes into your '
            'bag.',
        tables: const [HelpTable.letters],
      ),
      HelpSection(
        heading: '$rerollName and $lockShop',
        body: 'If you do not want the letters on offer, tap '
            '$rerollName (${coinCount(t.rerollCost)}) to replace them with new '
            'letters. To keep the letters for your next turn, tap $lockShop. '
            'A locked shop keeps the letters you did not buy and refills '
            'its empty slots.'
            '${t.rarerLettersRise ? ' $rarerLettersRise' : ''}',
        tables: [if (t.rarerLettersRise) HelpTable.rounds],
      ),
      HelpSection(
        heading: 'Your bag',
        body: 'Your bag holds every tile you own: your ${t.starterCount} '
            'starting tiles and the tiles you buy. Each turn, you draw your '
            'hand from the top of your bag. A tile you buy goes on top of '
            'your bag, so you draw it this turn. After your turn, the tiles '
            'you drew stay out of your bag, whether you played them or not. '
            'When your bag runs out, the drawn tiles go back into it in a '
            'new random order. In your shop, the $bagRow row shows the '
            'tiles still in your bag and says how many are left to draw. '
            'The $drawnRow row shows the tiles you have drawn.',
      ),
      HelpSection(
        heading: 'Selling tiles',
        body: 'To sell a bought tile, tap it in the $bagRow row or the '
            '$drawnRow row and then tap '
            '$sell. A tile you bought this turn sells for the full price '
            'you paid, until you draw your tiles. Any other tile sells for '
            'half. You cannot sell starting tiles.',
      ),
      HelpSection(
        heading: 'The shared supply of letters',
        body: 'All players buy from one shared supply of letter tiles. The '
            'supply holds $supply. A $gold tile takes ${t.copiesInStar(2)} '
            'copies of a letter. If two players collect the same letter, '
            'there may not be enough copies for both to forge a $gold tile. '
            'When the supply runs out of a letter, that letter stops '
            'appearing in the shops. If a player sells a tile, its copies go '
            'back to the supply. Starting tiles are not part of the '
            'supply.',
        tables: const [HelpTable.letters],
      ),
    ]);

    final stars = HelpChapter(name: '$silver and $gold', sections: [
      HelpSection(
        heading: 'Forging $silver and $gold tiles',
        body: 'Collect $match copies of the same bought letter to forge '
            'one $silver tile. A $silver tile scores '
            '${t.stars[1].valueMultiplier} times as many points as the plain '
            'letter. Collect ${t.fuseCount(1)} $silver tiles of the same '
            'letter to forge a $gold tile, which scores '
            '${t.stars[2].valueMultiplier} times as many points as the plain '
            'letter. The game forges the tile as soon as you buy the last '
            'copy, and you draw the new tile this turn.',
      ),
      HelpSection(
        heading: 'Letters you own',
        body: 'Your shop marks letters you already own with a check mark, '
            'and it highlights a letter that would forge a $silver tile. '
            '${t.favourFromNextTurn ? 'Once you own a letter, it appears '
                'in your shop about $often times as often, starting on your '
                'next turn.' : 'Letters you own appear in your shop about '
                '$often times as often.'}'
            '${t.topStarLeavesShop ? ' Once you own a $gold tile of a '
                'letter, your shop stops offering that letter.' : ''}',
      ),
      if (growing)
        HelpSection(
          heading: tileDraw,
          body: 'Your tile draw is the number of tiles you draw each turn. '
              'It starts at ${t.handSize}. For each different letter you '
              'own as a $silver or $gold tile, you draw $extraTiles each '
              'turn, up to ${t.maxHandSize} tiles. A second $silver tile of '
              'the same letter does not add another. '
              'If you sell the tile, your tile draw goes down again.'
              '${extraDraw ? ' An item can add extra tiles for one turn. '
                  'You never draw more than ${t.maxDraw} tiles in a turn.' : ''}',
        ),
      if (t.topStarRemovesStarter)
        HelpSection(
          heading: 'Removing a starting tile',
          body: 'When you forge a $gold tile, you may remove one of your '
              'starting tiles from the game. With fewer starting tiles in '
              'your bag, you draw your bought tiles more often. Forging a '
              '$gold tile is the only way to remove a starting tile.',
        ),
    ]);

    final words = HelpChapter(name: 'Words and $hp', sections: [
      HelpSection(
        heading: 'Spelling your word',
        body: 'When you finish shopping, tap $drawTiles to draw your hand '
            'from your bag. '
            '${growing ? 'The button shows how many tiles you will draw.' : 'You draw ${t.handSize} tiles.'} '
            'Tap tiles to spell a word of at least ${t.minWordLength} '
            'letters, then tap $playWord. $rearrangeHand '
            '${t.noRepeatWords ? 'You cannot play the same word twice in one game. ' : ''}'
            'If you cannot spell a word, tap $pass. A pass scores 0 '
            'points. With a keyboard, you can also type your '
            'word. Backspace takes back the last letter, and Enter plays '
            'the word.',
      ),
      HelpSection(
        heading: 'Scoring',
        body: 'Your score is the total of the points on your tiles, '
            'multiplied by a length bonus for longer words: $mults. After '
            'the showdown, tap any tile to see how it scored.',
      ),
      HelpSection(
        heading: 'Losing HP',
        body: damageRule(t),
        tables: const [HelpTable.rounds],
      ),
      if (hasBigWins)
        HelpSection(heading: winsHeading, body: bigWinRule(t)),
      if (three)
        HelpSection(
          heading: threePlayersHpHeading,
          body: threePlayersHpRule(t),
          tables: const [HelpTable.rounds],
        ),
      HelpSection(
        heading: 'Coins',
        body: 'After each showdown, every player receives coins: '
            '${t.stipendForRound(1)} in the first rounds, rising to '
            '${t.stipendByRound.last} later. You also earn interest: '
            '$interest for every ${t.interestStep} coins you have saved, up '
            'to ${t.interestCap * t.interestPerStep} extra coins. The player '
            'who lost the round receives ${t.loserBonus} extra '
            '${plural(t.loserBonus, 'coin', 'coins')}. Your shop shows what '
            'you received after the last round.',
        tables: const [HelpTable.rounds],
      ),
      const HelpSection(
        heading: turnTimerLabel,
        body: 'You can limit the time each player has to spell a word. '
            'Choose a limit on the $settings screen. The time left shows '
            'above your word. When the time runs out, the game plays the '
            'word you have spelled if it is valid. Otherwise, you pass and '
            'score 0 points.',
      ),
    ]);

    final itemChapter = HelpChapter(name: 'Items', sections: [
      HelpSection(
        heading: 'Getting items',
        body: 'After rounds ${listAnd(t.draftRounds)}, there is an item '
            'draft. The game shows ${t.draftSize} items. The player with '
            'less HP picks one first, and then the other player picks one '
            'of the remaining items.'
            '${three ? ' With three players, the player with the least HP '
                'picks first and the player with the most HP picks last.' : ''}'
            '${t.shopItemFromRound > 0 ? ' From round ${t.shopItemFromRound} '
                'on, your shop also sells one item each turn for '
                '${coinCount(t.shopItemCost)}. A reroll replaces the item '
                'too.' : ''}',
        tables: [if (items.isNotEmpty) HelpTable.items],
      ),
      HelpSection(
        heading: 'Using items',
        body: 'To use an item, attach it to one of your bought tiles. In '
            'your shop or while spelling, tap the item and then tap the '
            'tile. $slots. The small squares in a tile\'s corner show its '
            'item slots, also on the letters in your shop. An empty square '
            'is a free slot. Starting tiles cannot hold items. To read what '
            'the items on a tile do, press and hold the tile, or point at '
            'it with a mouse.',
      ),
      HelpSection(
        heading: 'Keeping items',
        body: t.oneOfEachItemPerTile
            ? 'Once attached, an item stays on its tile, and a tile cannot '
                'hold two of the same item. When the game forges tiles into '
                'one, their items move to the new tile. An item that does not '
                'fit, or that the new tile already has, goes back to your '
                'item tray. If you sell a tile, its items also go back to '
                'your item tray.'
            : 'Once attached, an item stays on its tile. When the game forges '
                'tiles into one, their items move to the new tile. An item that '
                'does not fit goes back to your item tray. If you sell a tile, '
                'its items also go back to your item tray.',
      ),
      HelpSection(heading: 'Selling items', body: sellItemRule(t)),
      if (strongerTileRule(items, t) case final String rule when rule.isNotEmpty)
        HelpSection(heading: 'Items on $silver and $gold tiles', body: rule),
      if (items.isNotEmpty)
        HelpSection(
            heading: 'How item bonuses combine', body: scoreRule(items)),
    ]);

    return [basics, shop, stars, words, itemChapter];
  }

  /// Every section of How to play, in order.
  static List<HelpSection> howToPlaySections(Tuning t,
          {List<ItemDef> items = const []}) =>
      [
        for (final c in howToPlayChapters(t, items: items)) ...c.sections,
      ];

  /// How much HP the loser of a round loses: the first round's loss, how
  /// far it grows, and what happens after the schedule (the round table
  /// has every round).
  static String damageRule(Tuning t) {
    final first = t.damageByRound.first, last = t.damageByRound.last;
    final rounds = t.damageByRound.length;
    final growth = t.damageGrowthAfterSchedule;
    final String byRound;
    if (first == last && growth == 0) {
      byRound = 'The loser loses $first $hp each round.';
    } else if (rounds == 1) {
      byRound = 'The loser loses $first $hp in round 1.';
    } else if (first == last) {
      byRound = 'The loser loses $first $hp in rounds 1 to $rounds.';
    } else {
      byRound = 'The loser loses $first $hp in round 1. The loss grows as '
          'the game goes on, to $last $hp in round $rounds.';
    }
    return 'The player whose word scores less loses $hp. $byRound'
        '${damageGrowth(t)} In a tie, nobody loses $hp.';
  }

  /// How the loss keeps growing after the rounds the tuning lists, as a
  /// sentence with a space before it; empty when it does not grow.
  static String damageGrowth(Tuning t) {
    final growth = t.damageGrowthAfterSchedule;
    if (growth <= 0) return '';
    final rounds = t.damageByRound.length;
    return rounds == 1
        ? ' The loss grows by $growth $hp each round.'
        : ' From round ${rounds + 1} on, the loss grows by $growth $hp '
            'each round.';
  }

  static const threePlayersHeading = 'Three players';
  static const threePlayersHpHeading = 'Losing HP with three players';

  /// What the player in between loses with three players: "a third of
  /// that, rounded to the nearest whole number (2 HP in round 1)".
  static String secondPlaceShare(Tuning t) {
    const players = 3;
    final rounded = switch (t.damageShareRounding) {
      Rounding.nearest => 'rounded to the nearest whole number',
      Rounding.up => 'rounded up',
      Rounding.down => 'rounded down',
    };
    return '${shareName(t.secondPlaceDamageShare)} of that, $rounded '
        '(${t.damageShareForRound(1, 1, players)} $hp in round 1)';
  }

  /// A share in words when it is one part of a few ("half", "a third", "a
  /// quarter", "a fifth"), else in percent ("40%").
  static const shareNames = ['half', 'a third', 'a quarter', 'a fifth'];
  static String shareName(double share) {
    const close = 0.001;
    for (final (i, name) in shareNames.indexed) {
      if ((share * (i + 2) - 1).abs() < close * (i + 2)) return name;
    }
    return percent((share * 100).round());
  }

  /// What is different in a game for three, in short: the turns, the end
  /// of the game and where the other differences are explained.
  static String threePlayersRule(Tuning t) {
    const players = 3;
    final start = t.startingHpFor(players);
    return 'A game for three follows the same rules, with these '
        'differences. '
        '${start == t.startingHp ? '' : 'Each player starts with $start $hp. '}'
        'Two players can lose $hp in the same round. The section '
        '"$threePlayersHpHeading" in the chapter "Words and $hp" says who '
        'loses how much. The game ends as soon as one player reaches 0 '
        '$hp. The player with the most $hp left wins, and players with the '
        'same $hp left share the win.';
  }

  /// Who loses how much HP in a round with three players, with every
  /// number from the tuning.
  static String threePlayersHpRule(Tuning t) {
    final full = t.damageForRound(1);
    final all = t.marginBonusAppliesTo == MarginScope.all;
    return 'With three players, the player with the best word loses no '
        '$hp. The player with the lowest score loses as much as the loser '
        'in a game for two ($full $hp in round 1). The player in between '
        'loses ${secondPlaceShare(t)}. '
        'Only higher scores count. Two players who tie for the best word '
        'both lose no $hp. Two players who tie behind the best word both '
        'lose the smaller amount. '
        '${t.marginBonuses.isEmpty ? '' : 'A big, huge or crushing win is '
            'measured against the best word. '
            '${all ? 'Every player who is beaten by that much loses the '
                'extra $hp.' : 'Only the player with the lowest score can '
                'lose the extra $hp.'} '}'
        'Every player who loses $hp receives the '
        '${coinCount(t.loserBonus)} for losing.';
  }

  /// The heading of How to play's section on wins by many points.
  static const winsHeading = 'Big, huge and crushing wins';

  /// How to sell an item and what it pays, with every number from the
  /// tuning.
  static String sellItemRule(Tuning t) {
    final kept = t.itemSellValue(boughtThisTurn: false);
    final fresh = t.itemSellValue(boughtThisTurn: true);
    return 'To sell an item you do not want, tap it in your item tray while '
        'you are in your shop, and then tap $sell. An item sells for '
        '${coinCount(kept)}.'
        '${t.shopItemFromRound > 0 && fresh != kept ? ' An item you bought '
            'this turn sells for ${coinCount(fresh)}, until you draw your '
            'tiles.' : ''}'
        ' You cannot sell an item that is on a tile.';
  }

  /// The extra HP a win by many points costs the loser, one sentence for
  /// each kind of win, with every number from the tuning.
  static String bigWinRule(Tuning t) {
    // From the smallest bonus up.
    final tiers = [...t.marginBonuses]
      ..sort((a, b) => a.bonus.compareTo(b.bonus));
    if (tiers.isEmpty) return '';
    final margins = [
      for (final (i, m) in tiers.indexed)
        ' A ${winName(i + 1).toLowerCase()} is a score at least '
            '${number(m.ratio)} times the loser\'s score, and it costs '
            '${m.bonus} extra $hp.',
    ].join();
    final gap = t.marginMinDifference;
    final top = winName(tiers.length).toLowerCase();
    final pass = t.marginPassScore;
    return 'A win by many points costs the loser extra $hp.$margins'
        '${gap > 0 ? ' The loser loses this extra $hp only if the two '
            'scores are at least $gap points apart.' : ''}'
        '${pass > 0 ? ' For these wins, a pass counts as '
            '${pointCount(pass)}.' : ' A pass scores 0 points, so '
            '${gap > 0 ? 'a win of at least $gap points' : 'any win'} '
            'against a pass is a $top.'}'
        ' After the showdown, tap the result of such a win to see why.';
  }

  // ------------------------------------------------------------------ items
  /// Item names and one-line texts, keyed by item id in items.json. The
  /// ids keep the items' first names: Brackets was Serif, Ampersand was
  /// Twin and Ligature was Mirror (Robert, December 2026).
  static const itemNames = <String, String>{
    'double_strike': 'Double Strike',
    'lucky': 'Horseshoe',
    'serif': 'Brackets',
    'elementary': 'Elementary',
    'capital': 'Capital',
    'full_stop': 'Full Stop',
    'magnet': 'Magnet',
    'twin': 'Ampersand',
    'bridge': 'Bridge',
    'short_hand': 'Shorthand',
    'mirror': 'Ligature',
    'bookmark': 'Bookmark',
    'consonance': 'Consonance',
    // Switched off in items.json (December 2026); kept so they can return.
    'long_tail': 'Long Tail',
    'pair': 'Pair',
    'ditto': 'Ditto',
    'umlaut': 'Umlaut',
    'full_stop_coins': 'Full Stop',
    'arrow': 'Arrow',
    'mirror_best': 'Mirror',
    'mirror_copy': 'Mirror',
    'gilded': 'Gilded',
    'spinner': 'Spinner',
    'chameleon': 'Chameleon',
    'anchor': 'Anchor',
    'blotter': 'Blotter',
  };

  static String itemName(String id) => itemNames[id] ?? id;

  static const vowels = 'AEIOU';
  static const ifLetterTwice =
      'If your word has this tile\'s letter at least twice';

  /// One line under the item card: the order items count in.
  static const scoreRuleShort =
      'The game adds points first, then multiplies the result.';

  /// "1 point", "3 points".
  static String pointCount(num n) =>
      '${number(n)} ${n == 1 ? 'point' : 'points'}';

  /// How to play: the items that add a set number of points add more on a
  /// Silver or Gold tile ([Tuning.flatItemsScaleWithStar]), with the first
  /// such item as the example. Empty when the rule is off or no item in
  /// [items] adds points.
  static String strongerTileRule(List<ItemDef> items, Tuning t) {
    final adders = [
      for (final d in items)
        if (d.effect.addsPoints) d
    ];
    if (!t.flatItemsScaleWithStar || adders.isEmpty || t.stars.length < 2) {
      return '';
    }
    final one = adders.length == 1;
    final stronger = [
      for (var s = 1; s < t.stars.length; s++)
        '${number(t.stars[s].valueMultiplier)} times as many '
            '${s == 1 ? 'points ' : ''}on a ${starName(s)} tile',
    ];
    final first = adders.first;
    final example = [
      '${pointCount(first.number('amount'))} on a plain tile',
      for (var s = 1; s < t.stars.length; s++)
        '${pointCount(first.number('amount') * t.stars[s].valueMultiplier)} '
            'on a ${starName(s)} tile',
    ];
    return '${listAnd([for (final d in adders) itemName(d.id)])} '
        '${one ? 'adds' : 'add'} a set number of points. '
        '${one ? 'It adds' : 'They add'} more when '
        '${one ? 'it is' : 'they are'} on a stronger tile: '
        '${listAnd(stronger)}. For example, the bonus from '
        '${itemName(first.id)} is ${listAnd(example)}. Each item\'s card '
        'shows the number for the tile it is on. Items that multiply do not '
        'change with the tile.';
  }

  /// How a score is worked out, naming the items that act at each step.
  static String scoreRule(List<ItemDef> items) {
    String named(ScoreLevel level) {
      final names = [
        for (final d in items)
          if (d.effect.scoreLevel == level) itemName(d.id)
      ];
      return names.isEmpty ? '' : ' (${listAnd(names)})';
    }

    // The example uses tile multipliers that do not depend on luck first.
    const preferred = [
      EffectKind.tileMultiplier,
      EffectKind.pairTileMultiplier,
      EffectKind.betweenVowelsMultiplier,
      EffectKind.chanceTileMultiplier,
    ];
    final mults = [
      for (final k in preferred)
        for (final d in items)
          if (d.effect == k) d
    ];
    final adds = [
      for (final d in items)
        if (d.effect == EffectKind.neighbourFlat) d
    ];
    num factor(ItemDef d) => d.number('factor');
    final example = [
      if (mults.length > 1)
        '${itemName(mults[0].id)} (${multiplier(factor(mults[0]))}) and '
            '${itemName(mults[1].id)} (${multiplier(factor(mults[1]))}) on '
            'one tile make it '
            '${multiplier(factor(mults[0]) * factor(mults[1]))}',
      if (mults.isNotEmpty && adds.isNotEmpty)
        '${itemName(adds[0].id)} beside a ${itemName(mults[0].id)} tile '
            'adds ${plus(adds[0].number('amount') * factor(mults[0]))} to it, '
            'not ${plus(adds[0].number('amount'))}',
    ];
    // Ligature: what it takes from the tiles beside it.
    final mirror = [
      for (final d in items)
        if (d.effect == EffectKind.addNeighbours)
          '${itemName(d.id)} adds only the numbers shown on the tiles '
              'beside it, not the bonuses from those tiles\' items.'
        else if (d.effect == EffectKind.addBestNeighbour)
          '${itemName(d.id)} adds only the number shown on the tile beside '
              'it, not the bonuses from that tile\'s items.'
        else if (d.effect == EffectKind.copyBestNeighbour)
          '${itemName(d.id)} copies only the number shown on the tile '
              'beside it, not the bonuses from that tile\'s items.'
    ];
    return 'The game scores each tile first. A tile starts with the number '
        'shown on it. Next, the game adds the points from items that add '
        'to the tile${named(ScoreLevel.tileAdd)}. Then the game multiplies '
        'the result by each item that multiplies the tile'
        '${named(ScoreLevel.tileMultiply)}. Because the game multiplies '
        'after it adds, each multiplying item also multiplies the added '
        'points and the other multiplying items.'
        '${example.isEmpty ? '' : ' For example, ${example.join(', and ')}.'} '
        'The game then adds up the tiles and adds the points from items '
        'that add to the whole word${named(ScoreLevel.wordAdd)}. Last, the '
        'game multiplies that total by the length bonus and by each item '
        'that multiplies the word${named(ScoreLevel.wordMultiply)}.'
        '${mirror.isEmpty ? '' : ' ${mirror.first}'}';
  }

  /// What an item does, in full sentences, built from its numbers in
  /// items.json. Every text says what the item adds to or multiplies (this
  /// tile's points, a neighbour's points, the word's score) and when; "this
  /// tile" is the tile the item is attached to. (Robert, December 2026:
  /// testers did not follow the short forms, "This tile ×2".)
  ///
  /// An item that adds points adds more on a Silver or Gold tile
  /// ([Tuning.flatItemsScaleWithStar]; needs [t]). With [star], the star of
  /// the tile the item is on, the text gives the number for that tile and,
  /// above the first star, how it comes about. Without (an item in the
  /// tray, the shop or a draft), it gives the number for each star.
  static String itemText(ItemDef d, {Tuning? t, int? star}) {
    String n(String key) => number(d.number(key));
    int count(String key) => d.number(key).toInt();
    String pts(num v) => pointCount(v);
    final scales =
        t != null && t.flatItemsScaleWithStar && d.effect.addsPoints;
    final times = scales && star != null ? t.stars[star].valueMultiplier : 1;
    // The amount of an item that adds points, on the tile it is on.
    String points(String key) => pts(d.number(key) * times);
    // After such an item's sentence: why the number, or what it grows to.
    final String growth;
    if (!scales) {
      growth = '';
    } else if (times != 1) {
      growth = ' That is ${pts(d.number('amount'))} multiplied by '
          '${number(times)}, because this is a ${starName(star!)} tile.';
    } else {
      final bigger = [
        for (var s = 1; s < t.stars.length; s++)
          '${pts(d.number('amount') * t.stars[s].valueMultiplier)} on a '
              '${starName(s)} tile',
      ];
      growth = bigger.isEmpty ? '' : ' The bonus is ${listAnd(bigger)}.';
    }
    // "by 1.5", kept together so the number never starts a line alone.
    String by(String key) => 'by ${n(key)}';
    final where = d.params['position'] == 'first' ? 'first' : 'last';
    final ifAt = 'If this tile is the $where letter of your word';
    const whenPlayed = 'When you play this tile';
    return switch (d.effect) {
      EffectKind.tileMultiplier =>
        'Multiplies this tile\'s points ${by('factor')}.',
      EffectKind.chanceTileMultiplier => 'Each time you play this tile, it '
          'has a 1 in ${n('oneIn')} chance to multiply its points '
          '${by('factor')}.',
      EffectKind.neighbourFlat =>
        'Adds ${points('amount')} to the tile on each side of this tile.$growth',
      EffectKind.nextTileMultiplier => 'Multiplies the points of the next '
          'tile to the right ${by('factor')}.',
      EffectKind.perLetterBeyond => 'Adds ${points('amount')} to your word '
          'for each letter after the ${ordinal(count('beyond'))}.$growth',
      EffectKind.positionWordMultiplier =>
        '$ifAt, multiplies the word\'s score ${by('factor')}.',
      EffectKind.positionCoins =>
        '$ifAt, you receive ${coinCount(count('coins'))}.',
      EffectKind.coinsWhenPlayed =>
        '$whenPlayed, you receive ${coinCount(count('coins'))}.',
      EffectKind.freeRerollsNextShop => '$whenPlayed, you get '
          '${count('count')} free '
          '${plural(count('count'), 'reroll', 'rerolls')} in your next shop.',
      EffectKind.wildLetter => d.text('letters').toUpperCase() == vowels
          ? 'You can play this tile as any vowel.'
          : 'You can play this tile as '
              '${listOr(d.text('letters').toUpperCase().split(''))}.',
      EffectKind.keepIfUnused => 'If you do not play this tile, it stays in '
          'your hand for your next turn.',
      EffectKind.cycleNextTurn => '$whenPlayed, you can swap '
          '${count('count')} ${plural(count('count'), 'tile', 'tiles')} '
          'from your hand next turn.',
      EffectKind.extraDrawNextTurn => '$whenPlayed, you draw '
          '${count('count')} extra '
          '${plural(count('count'), 'tile', 'tiles')} next turn.',
      EffectKind.pairTileMultiplier =>
        '$ifLetterTwice, multiplies this tile\'s points ${by('factor')}.',
      EffectKind.pairFlat =>
        '$ifLetterTwice, adds ${points('amount')} to this tile.$growth',
      EffectKind.pairWordMultiplier =>
        '$ifLetterTwice, multiplies the word\'s score ${by('factor')}.',
      EffectKind.betweenVowelsMultiplier => 'If the letters on both sides of '
          'this tile are vowels, multiplies this tile\'s points '
          '${by('factor')}.',
      EffectKind.shortWordMultiplier => 'If your word has ${n('maxLength')} '
          'letters or fewer, multiplies the word\'s score ${by('factor')}.',
      EffectKind.copyBestNeighbour => 'This tile scores the same points as '
          'the higher-scoring tile beside it. It copies only the number '
          'shown on that tile, not the bonuses from its items.',
      EffectKind.addBestNeighbour => 'Adds the points shown on the '
          'higher-scoring tile beside it to this tile. It adds only the '
          'number shown on that tile, not the bonuses from its items.',
      EffectKind.addNeighbours => 'Adds the points shown on the tiles on '
          'both sides of this tile to this tile. It adds only the numbers '
          'shown on those tiles, not the bonuses from their items.',
      EffectKind.perStarter => 'Adds ${points('amount')} to your word for '
          'each starting tile in it.$growth',
      EffectKind.perVowel =>
        'Adds ${points('amount')} to your word for each vowel in it.$growth',
      EffectKind.perConsonant =>
        'Adds ${points('amount')} to your word for each consonant in it.$growth',
      EffectKind.returnWhenPlayed => '$whenPlayed, it goes back on top of '
          'your bag, so you draw it again next turn.',
    };
  }

  // ------------------------------------------------------- items on tiles
  static String freeSlots(int n) =>
      '$n free item ${plural(n, 'slot', 'slots')}';
  static const itemsRow = 'Items';
  static String noItemsYet(List<int> draftRounds) =>
      'None yet. You pick one after rounds ${listAnd(draftRounds)}.';
  static String attachHint(String item) =>
      'Tap a tile with a free slot to attach $item.';
  /// The same in the shop, where the picked item can also be sold.
  static String attachOrSellHint(String item) =>
      'Tap a tile with a free slot to attach $item, or tap $sell to sell '
      'it.';
  static String attachTitle(String item, String tile) =>
      'Attach $item to $tile?';
  static const attachBody = 'An attached item cannot be moved to another '
      'tile. If you sell the tile, the item goes back to your item tray.';
  static const attach = 'Attach';
  static const noFreeSlot = 'That tile has no free item slot.';
  static const oneOfEachItem = 'A tile cannot hold two of the same item.';
  static String sameItemOnTile(String item) =>
      'That tile already has $item. $oneOfEachItem';
  static const startersNoItems = 'Starting tiles cannot hold items.';
  static const itemTrayHint =
      'To attach or sell an item, tap it first. Press and hold an item to '
      'read it.';
  static String itemSummary(String name, String text) => '$name: $text';

  // --------------------------------------------------- items while spelling
  static String swapTile(int n) => n == 1 ? 'Swap a tile' : 'Swap a tile ($n)';
  static const swapHint = 'Tap a tile in your hand to swap it for a new one.';
  static String playAsTitle(String letter) => 'Play $letter as…';
  static String wordScoreLucky(String w, int score) =>
      '$w scores ${pointCount(score)}, or more if ${itemName('lucky')} '
      'brings luck.';

  // ----------------------------------------------------------------- draft
  static const draftHeading = 'Item Draft';
  /// Who picks first and why. [then] are the other pickers in order: with
  /// two of them (a game of three) the line names them too.
  static String draftFirst(String name, DraftReason reason,
      {List<String> then = const []}) {
    final three = then.length > 1;
    final why = switch (reason) {
      DraftReason.lowerHp => three ? 'least HP' : 'less HP',
      DraftReason.lostLastRound =>
        three ? 'lost more HP in the last round' : 'lost the last round',
      DraftReason.coinToss => 'coin toss',
    };
    return '$name picks first ($why)'
        '${three ? [for (final n in then) ', then $n'].join() : ''}.';
  }
  static String draftTook(String name, String item) => '$name took $item.';
  static String draftNow(String name) => '$name, pick one.';
  static const draftChoose = 'Tap an item to see what it does.';
  static const take = 'Take';
  static String takeItem(String item) => 'Take $item';
  static const draftNote =
      'Items go to your item tray. Attach them in your shop.';
  static const draftRule = oneOfEachItem;

  /// Under the items: the notes as one text, so the words keep their
  /// usual spacing and wrap together.
  static String draftNotes({required bool oneOfEach}) =>
      oneOfEach ? '$draftNote $draftRule' : draftNote;
  static const seeMyTiles = 'See my tiles';
  static String tilesOf(String name) => "$name's Tiles";
  static const close = 'Close';

  // ------------------------------------------------------ showdown, items
  static String luckyHit(String letter, num factor) =>
      'Lucky! $letter ×${number(factor)}';
  static String coinsFromItems(int n) => '+${coinCount(n)} from items';
  static String freeRerollsNext(int n) =>
      '$n free ${plural(n, 'reroll', 'rerolls')} next shop';
  /// [most] is given when the player's items added more tiles than they can
  /// draw: the most tiles a player draws in a turn.
  static String extraDrawNext(int n, {int? most}) =>
      '${n == 0 ? 'no' : n} extra ${plural(n, 'tile', 'tiles')} next turn'
      '${most == null ? '' : ' (you can draw $most tiles at most)'}';

  /// In the shop, when items added more tiles than the player can draw.
  static String drawLimit(int most, int lost) =>
      'You can draw $most tiles at most, so $lost extra '
      '${plural(lost, 'tile', 'tiles')} from your items '
      '${plural(lost, 'is', 'are')} lost.';
  static String swapsNext(int n) => '$n ${plural(n, 'swap', 'swaps')} next turn';
  static const noteSeparator = ' · ';

  // --------------------------------------------------------------- helpers
  static String plural(int n, String one, String many) => n == 1 ? one : many;
  static String coinCount(int n) => '$n ${plural(n, 'coin', 'coins')}';

  /// "1st", "2nd", "3rd", "4th", … "11th", "21st".
  static String ordinal(int n) {
    final teen = n % 100 >= 11 && n % 100 <= 13;
    final suffix = teen
        ? 'th'
        : switch (n % 10) { 1 => 'st', 2 => 'nd', 3 => 'rd', _ => 'th' };
    return '$n$suffix';
  }

  // -------------------------------------------------------------- tutorial
  static const tutorial = 'Play the tutorial';
  static const tutorialNext = 'Next';
  static const endTutorial = 'End tutorial';
  static const keepPlaying = 'Keep playing';
  static const keepGameTitle = 'Keep playing this game?';
  static const keepGameBody =
      'This will replace your saved game in progress.';

  /// The text of tutorial step [id] (see tutorial.json), with numbers from
  /// the tuning and the game so far.
  static String tutorialText(String id, TutorialFacts f) {
    final t = f.t;
    final me = f.me;
    final cpu = f.computer.name;
    final silver = starName(1), gold = starName(2);
    final word = f.word ?? '';
    final costs = [for (final r in t.rarities) r.cost];
    final drawNow = drawCount(f.drawCount);
    String item(String? id) => id == null ? '' : itemName(id);
    final match = t.fuseCount(0);
    final attached = me.itemTray.isEmpty ? null : me.itemTray.first;
    final extraTiles = '${t.handSizePerUpgradedLetter} more '
        '${plural(t.handSizePerUpgradedLetter, 'tile', 'tiles')}';
    final interestMost = t.interestCap * t.interestPerStep;
    return switch (id) {
      'welcome' => 'Welcome to $gameTitle! This short game against the '
          'computer teaches you how to play. Tap $tutorialNext to continue. '
          'To leave at any time, tap $endTutorial in the lower-left corner.',
      'hp' => 'You and $cpu each start with ${t.startingHp} $hpLong. Each '
          'round, the player whose word scores less loses HP. The first '
          'player to reach 0 HP loses the game.',
      'shop' => 'This is your shop. The coin on each letter shows its price '
          '(${costs.reduce((a, b) => a < b ? a : b)} to '
          '${costs.reduce((a, b) => a > b ? a : b)} coins). The small number '
          'on the tile shows the points it scores. Rarer letters cost more '
          'and score more.',
      'coins' => 'You have ${coinCount(me.coins)} to spend now. You receive '
          'more coins after every round. Coins you do not spend stay with '
          'you for later rounds.',
      'buyFirst' => 'Tap the L to buy it.',
      'bag' => 'You bought the L, so it is now in your bag. The $bagRow row '
          'shows the tiles in your bag: your ${t.starterCount} starting tiles, '
          'which score ${t.starterValue} '
          '${plural(t.starterValue, 'point', 'points')} each, and your new '
          'L. Each turn, you draw your hand from your bag. You always draw '
          'the tiles you bought this turn.',
      'bagLeft' => 'The $drawnRow row shows the tiles you drew last turn. '
          'They stay out of your bag for now. The $bagRow row shows the '
          'tiles still in your bag: ${me.tilesLeft} of your '
          '${me.ownedTiles.length} tiles are left. When your bag runs out, '
          'the drawn tiles go back into it.',
      'buySecond' => 'The check mark on this L shows that you already own an '
          'L. Collect $match copies of the same letter to forge a stronger '
          'tile. Tap this L to buy your second copy.',
      'draw' || 'draw2' || 'draw3' || 'draw4' => 'When you finish shopping, '
          'tap $drawNow to draw your hand from your bag.',
      'spell' || 'spell2' || 'spell3' => 'Tap the tiles in your hand to '
          'spell $word. To remove a letter from the word, tap it.',
      'spellButtons' => '$clear removes every letter from your word. '
          '$shuffle rearranges your hand. You can also drag a tile to '
          'another place in your hand. $pass skips the round, and you '
          'score 0 points.',
      'play' || 'play2' || 'play3' => '${_previewText(f)} Tap $playWord.',
      'tapTile' => 'The game scored both words one tile at a time. Tap one '
          'of your tiles to see how it scored.',
      'tileScore' => 'These lines show how the tile you tapped scored. In '
          'every showdown, you can tap a tile to see how it scored.',
      'tileScore3' => _itemTileText(f),
      'result' => _resultText(f, explainHp: true),
      'result2' || 'result3' || 'result4' => _resultText(f),
      'income' => 'After each showdown, both players receive coins. Each '
          'player receives ${t.stipendForRound(1)} coins now, and '
          '${t.stipendByRound.last} in later rounds. The player who lost the '
          'round receives ${t.loserBonus} extra '
          '${plural(t.loserBonus, 'coin', 'coins')}.',
      'nextRound' || 'nextRound2' || 'toDraft' => 'Tap $nextRound.',
      'income2' => 'This line shows the coins you received after the last '
          'round.',
      'forge' => 'This L is highlighted because it would be your '
          '${ordinal(match)} L. Tap it to buy it and forge a $silver L.',
      'silver' => 'You forged your $match Ls into one $silver L. It scores '
          '${t.stars[1].valueMultiplier} times as many points as a plain L '
          'and can hold ${t.stars[1].itemSlots} items. The $silver L is on '
          'top of your bag, so you will draw it this turn.',
      'handGrows' => 'A $silver or $gold tile also increases your '
          '${tileDraw.toLowerCase()}, the number of tiles you draw each '
          'turn. For each different letter you own as a $silver or '
          '$gold tile, you draw $extraTiles. You now draw '
          '${tileCount(f.drawCount)} instead of '
          '${f.drawCount - t.handSizePerUpgradedLetter}.',
      'gold' => 'Collect ${t.fuseCount(1)} $silver tiles of the same letter '
          'to forge a $gold tile. That takes ${t.copiesInStar(2)} copies of the '
          'letter in all. A $gold tile scores '
          '${t.stars[2].valueMultiplier} times as many points as the plain '
          'letter and can hold ${t.stars[2].itemSlots} items.',
      'supply' => 'You and $cpu buy from one shared supply of letters, and '
          'each letter has a limited number of copies. If you both collect '
          'the same letter, there may not be enough copies for both of you '
          'to forge a $gold tile.',
      'goldReward' => t.topStarRemovesStarter
          ? 'When you forge a $gold tile, you may also remove one of your '
              'starting tiles from the game. With fewer starting tiles, you '
              'draw your better tiles more often.'
          : 'A $gold tile is the strongest tile in the game.',
      'interest' => 'You have ${coinCount(me.coins)}. Coins that you save '
          'earn interest. After each showdown, you receive '
          '${t.interestPerStep} extra '
          '${plural(t.interestPerStep, 'coin', 'coins')} for every '
          '${t.interestStep} coins you have saved, up to $interestMost extra '
          'coins. Save your coins this turn.',
      'income3' => 'After the last round you received '
          '${coinCount(t.stipendForRound(2))}, plus interest on the coins '
          'you saved.',
      'reroll' => 'If the shop has nothing you want, you can pay '
          '${coinCount(t.rerollCost)} to replace its letters with '
          '${t.shopSize} new ones. Tap the $rerollName button now.',
      'buyItem' => 'From round ${t.shopItemFromRound} on, your shop also '
          'sells one item each turn for ${coinCount(t.shopItemCost)}. Tap '
          '${item(me.shopItem)}, then tap $buy.',
      'attach' => 'Items make tiles stronger. Only bought tiles can hold '
          'items, and the small squares in a tile\'s corner show how many. '
          'To attach ${item(attached)}, tap it in your $itemsRow row, then '
          'tap your $silver L. Once attached, an item cannot be moved to '
          'another tile.',
      'lock' => 'The K is a valuable letter, but it costs '
          '${coinCount(_costOf(f, 'K'))} and you have only ${me.coins}. Tap '
          '$lockShop. Your shop will keep these letters for your next turn, '
          'when you can afford the K.',
      'tapTile3' => 'Tap your L to see how its item changed its score.',
      'draft' => 'After rounds ${listAnd(t.draftRounds)}, each player picks '
          'one free item from a set of ${t.draftSize}. This is the item '
          'draft. The player with less HP picks first, so $cpu has already '
          'taken ${item(f.state.draft?.taken.firstOrNull)}. Now it is your '
          'turn to pick.',
      'draftAdds' => _draftAddsText(f),
      'draftChoose' => draftChoose,
      'draftTake' => 'Tap the $take button to keep this item, or tap another '
          'item to read about it first.',
      'locked' => 'Because you locked your shop, it kept its letters from '
          'last turn. You now have enough coins to buy the K.',
      'buyK' => 'Tap the K to buy it.',
      'attach4' => 'The K is now on top of your bag, so you will draw it this '
          'turn. Now attach the item you picked in the draft. Tap the '
          'item, then tap a bought tile that has a free item slot. An empty '
          'square in a tile\'s corner is a free slot. To read the items '
          'on a tile, press and hold the tile, or point at it with a mouse.',
      'sell' => 'The last button is $sell. To sell a bought tile, tap the '
          'tile, then tap $sell. A tile you bought this turn sells for the '
          'full price you paid. Any other tile sells for half. You cannot '
          'sell starting tiles.',
      'spell4' => 'This time, the word is your choice. Spell any word of '
          '${t.minWordLength} or more letters, then tap $playWord.',
      'end' => 'You have now seen every part of the game. Remember: $match '
          'copies of a letter forge a $silver tile, and ${t.fuseCount(1)} '
          '$silver tiles forge a $gold tile. The first player to reach 0 HP '
          'loses. '
          'Tap $keepPlaying to finish this game against $cpu, or tap '
          '$titleScreen to leave.',
      _ => '',
    };
  }

  /// The word being spelled and how its score adds up.
  static String _previewText(TutorialFacts f) {
    final b = f.preview;
    if (b == null) return '';
    final n = b.tiles.length;
    final sum = b.tileValues.fold<num>(0, (a, v) => a + v);
    final length = f.t.lengthMultiplierFor(n);
    final boosted = [
      for (final s in b.steps)
        if (s.kind == ScoreStepKind.tileMultiplier &&
            s.itemId != null &&
            s.tileIndex != null)
          '${itemName(s.itemId!)} makes your '
              '${tileName(b.tiles[s.tileIndex!].letter, b.tiles[s.tileIndex!].star)} '
              'worth ${number(b.tileValues[s.tileIndex!])}',
    ];
    // Only the length multiplies the tiles' sum: say when it was rounded.
    final raw = sum * length;
    final rounded = raw != b.total &&
        !b.steps.any((s) =>
            s.kind == ScoreStepKind.wordFlat ||
            s.kind == ScoreStepKind.wordMultiplier);
    return '${b.word} scores ${pointCount(b.total)}. Its tiles add up to '
        '${number(sum)}'
        '${boosted.isEmpty ? '' : ', because ${boosted.first}'}.'
        '${length == 1 ? '' : ' A $n-letter word earns a length bonus of '
            '${multiplier(length)}'
            '${rounded ? ', which makes ${number(raw)}, rounded to ${b.total}' : ''}.'}';
  }

  /// How the person's tile with an item scored in the last showdown: its
  /// letter, its star, then each item that multiplied it.
  /// At the draft: an item on offer that adds points, and how much it adds
  /// on each kind of tile ([Tuning.flatItemsScaleWithStar]).
  static String _draftAddsText(TutorialFacts f) {
    final t = f.t;
    final adder = [
      for (final id in f.state.draft?.remaining ?? const <String>[])
        if (f.items[id] case final ItemDef d when d.effect.addsPoints) d
    ].firstOrNull;
    if (adder == null || !t.flatItemsScaleWithStar) {
      return 'Each item\'s card says what the item does.';
    }
    final amounts = [
      '${pointCount(adder.number('amount'))} on a plain tile',
      for (var s = 1; s < t.stars.length; s++)
        '${pointCount(adder.number('amount') * t.stars[s].valueMultiplier)} '
            'on a ${starName(s)} tile',
    ];
    // No longer than the step before it: its box stands in the same place
    // and must keep off the line under the items.
    return 'Most items multiply points. ${itemName(adder.id)} adds points '
        'instead. It adds more on a stronger tile: ${listAnd(amounts)}. Its '
        'card shows the number.';
  }

  static String _itemTileText(TutorialFacts f) {
    final b = f.state.lastResult?.scores[TutorialScript.person];
    if (b == null) return '';
    final i = b.tiles.indexWhere((x) => x.items.isNotEmpty);
    if (i < 0) return '';
    final tile = b.tiles[i];
    final name = tileName(tile.letter, tile.star);
    final letter = f.t.rarities[tile.rarity].baseValue;
    final times = f.t.stars[tile.star].valueMultiplier;
    final items = [
      for (final s in b.steps)
        if (s.kind == ScoreStepKind.tileMultiplier &&
            s.tileIndex == i &&
            s.itemId != null)
          '${itemName(s.itemId!)} then multiplies it by ${number(s.amount)}',
    ];
    return 'These lines show how your $name scored. A plain ${tile.letter} '
        'scores ${number(letter)}. '
        '${tile.star == 0 ? '' : 'A $name scores ${number(times)} times that, '
            'which makes ${number(letter * times)}. '}'
        '${items.isEmpty ? '' : '${items.join('. ')}, which makes '
            '${number(b.tileValues[i])}.'}';
  }

  /// Who won the last round, with both scores, and the HP lost. With
  /// [explainHp], also what makes a round cost more HP.
  static String _resultText(TutorialFacts f, {bool explainHp = false}) {
    final r = f.state.lastResult;
    if (r == null) return '';
    if (r.isTie) return tie;
    final me = TutorialScript.person;
    final cpu = f.computer.name;
    final mine = r.scores[me], theirs = r.scores[1 - me];
    final won = r.winner == me;
    final extra = r.damage - f.t.damageForRound(r.round);
    final level = f.t.marginLevelFor(
        r.scores[r.winner!].total, r.scores[r.loser!].total);
    final theirWord = '$cpu\'s word ${theirs.word} scored ${theirs.total}';
    return '${won ? 'Your word ${mine.word} scored ${mine.total}, and $theirWord' : '$theirWord, and your word ${mine.word} scored ${mine.total}'}. '
        '${won ? 'You won the round, so $cpu loses' : '$cpu won the round, so you lose'} '
        '${r.damage} HP.'
        '${extra > 0 ? ' That includes $extra extra HP for a ${winName(level).toLowerCase()}.' : ''}'
        '${explainHp && extra <= 0 ? ' The loser of a round loses more HP in '
            'later rounds, and extra HP when the scores are far apart.' : ''}';
  }

  static int _costOf(TutorialFacts f, String letter) =>
      f.t.rarities[f.t.rarityIndexOf(letter)].cost;

  /// "3", "3 and 6", "3, 6, 9 and 12".
  static String listAnd(List<Object> xs) => xs.length < 2
      ? xs.join()
      : '${xs.sublist(0, xs.length - 1).join(', ')} and ${xs.last}';

  /// "4", "4 or 5", "3, 4 or 5".
  static String listOr(List<Object> xs) => xs.length < 2
      ? xs.join()
      : '${xs.sublist(0, xs.length - 1).join(', ')} or ${xs.last}';

  /// A number without a trailing ".0".
  static String number(num m) => _trim(m);

  static String _trim(num m) {
    final s = m.toString();
    return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  }
}

/// What the tutorial's texts are built from.
class TutorialFacts {
  const TutorialFacts({
    required this.state,
    required this.items,
    required this.drawCount,
    this.word,
    this.preview,
  });

  final GameState state;
  final Map<String, ItemDef> items;

  /// Tiles the person draws this turn.
  final int drawCount;

  /// The word the tutorial asks for this round, if any.
  final String? word;

  /// The word being spelled, if it is a valid one.
  final ScoreBreakdown? preview;

  Tuning get t => state.tuning;
  PlayerState get me => state.players[TutorialScript.person];
  PlayerState get computer => state.players[TutorialScript.computer];
}
