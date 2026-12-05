import '../engine/game_state.dart';
import '../engine/item.dart';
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
  static const settings = 'Settings';

  // ------------------------------------------------------------- settings
  static const settingsHeading = 'Settings';
  static const lookLabel = 'Look';
  static const soundLabel = 'Sound';
  static const soundOn = 'On';
  static const soundOff = 'Off';
  static const settingsNote = 'Saved on this device.';

  // ------------------------------------------------------------- new game
  static const newGameHeading = 'New game';
  static const playerLabel = 'Player';
  static const defaultNames = ['Player 1', 'Player 2'];
  static const start = 'Start';
  static const back = 'Back';
  static const replaceSavedGame =
      'Starting a new game replaces the game in progress.';
  static const twoPlayers = 'Two players';
  static const vsComputer = 'Against the computer';
  static const yourName = 'Your name';
  static const difficulty = 'Difficulty';

  /// One per level in bots.json, easiest first.
  static const botLevelNames = [
    'Very easy',
    'Easy',
    'Medium',
    'Hard',
    'Very hard',
  ];
  static const botLevelNotes = [
    'Knows only the commonest words and shops carelessly.',
    'Knows everyday words and shops sensibly.',
    'A fair match for a casual speller.',
    'Knows most words and goes for Golds.',
    'Finds the best word every time and plays the shop hard.',
  ];
  static String botLevel(int level) =>
      '${botLevelNames[level - 1]}: ${botLevelNotes[level - 1]}';

  /// The computer opponent's name: "AI " and one of [aiNames], at random.
  static String aiName(String name) => 'AI $name';
  static const aiNames = [
    'Ada', 'Bob', 'Cleo', 'Dev', 'Eve', 'Finn', 'Gus', 'Hana', 'Ivy',
    'Jack', 'Kai', 'Lisa', 'Max', 'Nina', 'Otto', 'Pia', 'Ravi', 'Sam',
    'Tess', 'Uma', 'Vic', 'Wren', 'Yuri', 'Zoe',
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

  /// The shop's draw button: how many tiles this turn's hand holds.
  static String drawCount(int n) => 'Draw ${tileCount(n)}';

  /// Under the coins in the shop: what the last showdown paid, part by part.
  static String incomeLine(Income i) => 'Last round +${i.total}: ${[
        '${i.perRound} per round',
        if (i.interest > 0) '${i.interest} interest',
        if (i.forLosing > 0) '${i.forLosing} for losing',
        if (i.fromItems > 0) '${i.fromItems} from items',
      ].join(', ')}';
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
  static String buyItemTitle(String item, int coins) =>
      'Buy $item for ${coinCount(coins)}?';
  static String buyItemBody(String item, String text) =>
      '$item: $text. It goes to your item tray.';
  static const buy = 'Buy';
  static const sellBenchBody =
      'From the bench you get back everything you paid for it.';
  static const sellInPlayBody = 'Tiles in play sell for half price.';
  /// Over the big tile of the match-3 reveal.
  static const upgradeHeading = 'Match 3!';

  /// Under it, when the match was a letter's first Silver.
  static String handGrows(int n) => 'Your hand grows to $n tiles';
  // A Gold's reward: removing a starter (after the match-3 reveal).
  static const removeStarterTitle = 'Remove a starting tile?';
  static String removeStarterBody(String gold) =>
      'Earning a $gold lets you permanently remove one of your starting '
      'tiles from the game.';
  static const keepStarters = 'Keep them all';
  static const removeStarter = 'Remove';
  static String removeStarterNamed(String letter) => 'Remove $letter';
  static String starterRemoved(String letter) =>
      'Starting tile $letter is out of the game.';

  static String fused(String letter, int star,
          {required bool onBench, int returnedItems = 0}) =>
      'Match 3! $letter is now ${starName(star)}. '
      '${onBench ? 'It is on your bench.' : 'You will draw it this turn.'}'
      '${returnedItems > 0 ? ' No room for ${returnedItems == 1 ? 'one item' : '$returnedItems items'}: '
          '${returnedItems == 1 ? 'it is' : 'they are'} back in your tray.' : ''}';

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
  static String plus(num n) => '+${_trim(n)}';
  static String minus(num n) => '−${_trim(n)}';
  static String roundWinner(String winner, String loser, int damage) =>
      '$winner wins the round. $loser takes $damage damage.';
  static const tie = 'Tie. No damage.';
  static String income(List<(String, int)> paid) =>
      'Coins: ${[for (final (name, n) in paid) '$name +$n'].join(', ')}';
  static const nextRound = 'Next round';
  static const seeResult = 'See result';
  static const tapToSkip = 'Tap to skip';

  // How one showdown tile scored (tap a tile after the reveal).
  static const tapTileHint = 'Tap a tile to see how it scored';
  static String tileScored(String tile, num value) =>
      '$tile scored ${number(value)}';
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

  // ------------------------------------------------------------- game over
  static String winsGame(String name) => '$name wins!';
  static String afterRounds(int n) => 'after $n rounds';
  static const rematch = 'Rematch';
  static const titleScreen = 'Title screen';

  // ----------------------------------------------------------- how to play
  static const howToPlayHeading = 'How to play';
  static const rarerLettersRise =
      'Rarer letters turn up more often as the game goes on.';

  static List<String> howToPlayParagraphs(Tuning t) {
    final mults = [
      for (final m in t.lengthMultipliers)
        if (m.multiplier != 1.0)
          '${m.minLength}${m == t.lengthMultipliers.last ? ' or more' : ''} '
              'letters ${multiplier(m.multiplier)}',
    ].join(', ');
    final growing = t.handSizePerUpgradedLetter > 0 && t.maxHandSize > t.handSize;
    final silver = starName(1), gold = starName(2);
    final cheapest = t.rarities.first.cost, dearest = t.rarities.last.cost;
    return [
      'Each round, both players secretly build up their letters and spell a '
          'word. Then you reveal the words together in a showdown.',
      'Your turn starts in your shop. Tap a letter to buy it ($cheapest to '
          '$dearest coins; rarer letters are worth more). It goes to your '
          'bench. Reroll (${t.rerollCost} coins) for new letters, or lock '
          'the shop to keep its letters for your next turn.'
          '${t.rarerLettersRise ? ' $rarerLettersRise' : ''}',
      'Bench tiles are not in your bag yet. Tap one and choose '
          '${Strings.putIntoPlay}: it goes on top of your bag, so you draw it '
          'this turn. Your ${t.starters.length} starting tiles are always in '
          'play. The In play row shows every tile you draw from.',
      'Match 3: own ${t.fuseCount(0)} of the same shop letter and they fuse '
          'into one $silver tile worth ${t.stars[1].valueMultiplier} times as '
          'much. ${t.fuseCount(1)} ${silver}s make a $gold, worth '
          '${t.stars[2].valueMultiplier} times as much as the plain letter. A '
          'highlighted letter in the shop completes a match. Letters you '
          'already own are marked $ownedMark'
          '${t.favourFromNextTurn ? '. Once a letter is in play, it turns up '
              'in your shop about ${number(t.ownedLetterWeight)} times as '
              'often from your next turn on.' : ' and turn up in your shop '
              'about ${number(t.ownedLetterWeight)} times as often.'}'
          '${t.topStarLeavesShop ? ' Once you have a $gold of a letter, your '
              'shop stops offering it.' : ''}'
          '${t.topStarRemovesStarter ? ' Making a $gold also lets you remove '
              'one of your starting tiles from the game, so you draw your '
              'bought tiles more often.' : ''}',
      if (growing)
        'Your hand grows: each different letter you own as a $silver or '
            '$gold lets you draw ${t.handSizePerUpgradedLetter} more '
            '${plural(t.handSizePerUpgradedLetter, 'tile', 'tiles')} each turn, '
            'from ${t.handSize} up to ${t.maxHandSize}. A second $silver of '
            'the same letter adds nothing, and selling the tile takes the '
            'extra away again.',
      'Sell a tile from the bench for what you paid, or from play for half. '
          'Starting tiles cannot be sold${t.topStarRemovesStarter ? ' (only a '
              '$gold can remove one)' : ''}.',
      'When you are done shopping, tap ${Strings.drawTiles}: you draw your '
          'hand from your bag${growing ? ' (the button says how many tiles)' : ': ${t.handSize} tiles'}. Tap tiles to spell a word '
          'of at least ${t.minWordLength} letters, then tap ${Strings.playWord}. '
          'You cannot play the same word twice in a game.',
      'Your score is the sum of your tile values, multiplied by a length '
          'bonus: $mults.',
      'The lower score loses HP. Damage starts at ${t.damageForRound(1)} and '
          'grows as the game goes on. Winning by a lot adds a little more. '
          'After the showdown, tap any tile to see how it scored.',
      'Each player starts with ${t.startingHp} HP and ${t.startingCoins} '
          'coins. Reach 0 HP and you lose.',
      'After each showdown you both get coins: ${t.stipendForRound(1)} at '
          'first, rising to ${t.stipendByRound.last}. You also get '
          '${t.interestPerStep} for every '
          '${t.interestStep} coins you kept, up to '
          '${t.interestCap * t.interestPerStep} (so '
          'keeping ${t.interestStep * t.interestCap} coins earns '
          '${t.interestCap * t.interestPerStep} more), and the round\'s loser gets '
          '${t.loserBonus} more. Your shop shows what you got last round.',
      'Items: after rounds ${listAnd(t.draftRounds)} there is an item draft. '
          '${t.draftSize} items are put face up. The player with less HP '
          'takes one first, then the other player takes one of the rest.'
          '${t.shopItemFromRound > 0 ? ' From round ${t.shopItemFromRound} '
              'your shop also sells one item, for ${coinCount(t.shopItemCost)}. '
              'A reroll changes it too.' : ''}',
      'To use an item, attach it to one of your bought tiles: in your shop or '
          'while spelling, tap the item, then the tile. '
          '${listAnd([
            for (var i = 0; i < t.stars.length; i++)
              i == 0
                  ? 'A bought tile holds ${t.stars[i].itemSlots} '
                      '${plural(t.stars[i].itemSlots, 'item', 'items')}'
                  : 'a ${starName(i)} ${t.stars[i].itemSlots}',
          ])} (the dots in its corner). Starting tiles cannot hold items.',
      t.oneOfEachItemPerTile
          ? 'An item stays on its tile for good, and a tile can\'t hold two of '
              'the same item. Items move along when tiles match (if the new '
              'tile has no room, or already has that item, it goes back to '
              'your tray), and come back to you if you sell the tile.'
          : 'An item stays on its tile for good. It moves along when tiles '
              'match (if the new tile has no room, it goes back to your tray), '
              'and comes back to you if you sell the tile.',
      'To see what the items on a tile do, point at the tile with a mouse, '
          'or press and hold it.',
      'Pass the device when the screen tells you to. ${Strings.noPeeking}',
      'To play alone, choose $vsComputer on the $newGameHeading screen and '
          'pick how strong it is, from 1 (${botLevelNames.first.toLowerCase()}) '
          'to ${botLevelNames.length} (${botLevelNames.last.toLowerCase()}). '
          'It plays by the same rules and sees only its own tiles.',
    ];
  }

  // ------------------------------------------------------------------ items
  /// Item names and one-line texts, keyed by item id in items.json.
  static const itemNames = <String, String>{
    'double_strike': 'Double Strike',
    'lucky': 'Lucky',
    'serif': 'Serif',
    'arrow': 'Arrow',
    'capital': 'Capital',
    'full_stop': 'Full Stop',
    'magnet': 'Magnet',
    'twin': 'Twin',
    'bridge': 'Bridge',
    'short_hand': 'Short Hand',
    'mirror': 'Mirror',
    'bookmark': 'Bookmark',
    'consonance': 'Consonance',
    // Switched off in items.json (December 2026); kept so they can return.
    'long_tail': 'Long Tail',
    'pair': 'Pair',
    'ditto': 'Ditto',
    'umlaut': 'Umlaut',
    'full_stop_coins': 'Full Stop',
    'gilded': 'Gilded',
    'spinner': 'Spinner',
    'chameleon': 'Chameleon',
    'anchor': 'Anchor',
    'blotter': 'Blotter',
  };

  static String itemName(String id) => itemNames[id] ?? id;

  static const vowels = 'AEIOU';
  static const ifLetterTwice = 'If its letter is in the word twice';

  /// An item's one-line effect, built from its numbers in items.json.
  static String itemText(ItemDef d) {
    String n(String key) => number(d.number(key));
    int count(String key) => d.number(key).toInt();
    final where = d.params['position'] == 'first' ? 'first' : 'last';
    return switch (d.effect) {
      EffectKind.tileMultiplier => 'This tile ×${n('factor')}',
      EffectKind.chanceTileMultiplier =>
        '1-in-${n('oneIn')} chance: this tile ×${n('factor')}',
      EffectKind.neighbourFlat => 'Tiles on either side +${n('amount')}',
      EffectKind.nextTileMultiplier => 'The tile to its right ×${n('factor')}',
      EffectKind.perLetterBeyond => '+${n('amount')} per letter after the '
          '${ordinal(count('beyond'))}',
      EffectKind.positionWordMultiplier =>
        'If $where letter: word ×${n('factor')}',
      EffectKind.positionCoins =>
        'If $where letter: +${coinCount(count('coins'))}',
      EffectKind.coinsWhenPlayed => '+${coinCount(count('coins'))} when played',
      EffectKind.freeRerollsNextShop =>
        'If played: ${count('count')} free '
            '${plural(count('count'), 'reroll', 'rerolls')} next shop',
      EffectKind.wildLetter => d.text('letters').toUpperCase() == vowels
          ? 'Can be played as any vowel'
          : 'Can be played as ${d.text('letters').toUpperCase().split('').join(', ')}',
      EffectKind.keepIfUnused => 'Stays in your hand if not played',
      EffectKind.cycleNextTurn => 'If played: next turn, swap '
          '${count('count')} ${plural(count('count'), 'tile', 'tiles')} '
          'from your hand',
      EffectKind.extraDrawNextTurn => 'If played: draw ${count('count')} extra '
          '${plural(count('count'), 'tile', 'tiles')} next turn',
      EffectKind.pairTileMultiplier =>
        '$ifLetterTwice: this tile ×${n('factor')}',
      EffectKind.pairFlat => '$ifLetterTwice: this tile +${n('amount')}',
      EffectKind.pairWordMultiplier => '$ifLetterTwice: word ×${n('factor')}',
      EffectKind.betweenVowelsMultiplier =>
        'Between two vowels: this tile ×${n('factor')}',
      EffectKind.shortWordMultiplier =>
        'Words of ${n('maxLength')} letters or fewer: word ×${n('factor')}',
      EffectKind.copyBestNeighbour => 'Worth as much as the best tile beside it',
      EffectKind.perVowel => '+${n('amount')} per vowel in the word',
      EffectKind.perConsonant => '+${n('amount')} per consonant in the word',
      EffectKind.returnWhenPlayed => 'When played, goes back on top of your bag',
    };
  }

  // ------------------------------------------------------- items on tiles
  static String freeSlots(int n) =>
      '$n free item ${plural(n, 'slot', 'slots')}';
  static const itemsRow = 'Items';
  static String noItemsYet(List<int> draftRounds) =>
      'None yet. You pick one after rounds ${listAnd(draftRounds)}.';
  static String attachHint(String item) =>
      'Tap a tile with a free slot to attach $item';
  static String attachTitle(String item, String tile) =>
      'Attach $item to $tile?';
  static const attachBody = 'Items cannot be moved once attached. If you sell '
      'the tile, the item comes back to you.';
  static const attach = 'Attach';
  static const noFreeSlot = 'That tile has no free item slot';
  static const oneOfEachItem = "A tile can't hold two of the same item.";
  static String sameItemOnTile(String item) =>
      'That tile already has $item. $oneOfEachItem';
  static const startersNoItems = 'Starting tiles cannot hold items';
  static const itemTrayHint =
      'Tap an item, then a tile, to attach it. Hold or hover to read it.';
  static String itemSummary(String name, String text) => '$name: $text';

  // --------------------------------------------------- items while spelling
  static String swapTile(int n) => n == 1 ? 'Swap a tile' : 'Swap a tile ($n)';
  static const swapHint = 'Tap a tile in your hand to swap it for a new one';
  static String playAsTitle(String letter) => 'Play $letter as…';
  static String wordScoreLucky(String w, int score) =>
      '$w scores $score, maybe more if Lucky';

  // ----------------------------------------------------------------- draft
  static const draftHeading = 'Item draft';
  static String draftFirst(String name, DraftReason reason) =>
      switch (reason) {
        DraftReason.lowerHp => '$name picks first (lower HP)',
        DraftReason.lostLastRound => '$name picks first (lost the last round)',
        DraftReason.coinToss => '$name picks first (coin toss)',
      };
  static String draftTook(String name, String item) => '$name took $item.';
  static String draftNow(String name) => '$name, pick one';
  static const draftChoose = 'Tap an item to see what it does';
  static const take = 'Take';
  static String takeItem(String item) => 'Take $item';
  static const draftNote =
      'Items go to your item tray. Attach them in your shop.';
  static const draftRule = oneOfEachItem;
  static const seeMyTiles = 'See my tiles';
  static String tilesOf(String name) => "$name's tiles";
  static const close = 'Close';

  // ------------------------------------------------------ showdown, items
  static String luckyHit(String letter, num factor) =>
      'Lucky! $letter ×${number(factor)}';
  static String coinsFromItems(int n) => '+${coinCount(n)} from items';
  static String freeRerollsNext(int n) =>
      '$n free ${plural(n, 'reroll', 'rerolls')} next shop';
  static String extraDrawNext(int n) =>
      '$n extra ${plural(n, 'tile', 'tiles')} next turn';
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

  /// "3", "3 and 6", "3, 6, 9 and 12".
  static String listAnd(List<Object> xs) => xs.length < 2
      ? xs.join()
      : '${xs.sublist(0, xs.length - 1).join(', ')} and ${xs.last}';

  /// A number without a trailing ".0".
  static String number(num m) => _trim(m);

  static String _trim(num m) {
    final s = m.toString();
    return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  }
}
