import 'tile.dart';

/// What a player locked in this round, waiting for the showdown.
class Submission {
  Submission({required this.tiles, required this.word});

  /// A pass: no tiles, scores 0.
  Submission.pass()
      : tiles = [],
        word = '';

  /// Snapshot of the tiles in word order (empty for a pass).
  final List<Tile> tiles;
  final String word;

  bool get isPass => tiles.isEmpty;

  Map<String, dynamic> toJson() => {'tiles': tilesToJson(tiles), 'word': word};

  factory Submission.fromJson(Map<String, dynamic> j) =>
      Submission(tiles: tilesFromJson(j['tiles']), word: j['word'] as String);
}

class PlayerState {
  PlayerState({
    required this.name,
    required this.hp,
    required this.coins,
    List<Tile>? bag,
    List<Tile>? discard,
    List<Tile>? hand,
    List<String>? itemTray,
    List<String>? wordsPlayed,
    List<Tile?>? shop,
    this.shopLocked = false,
    this.shopItem,
    this.freeRerolls = 0,
    this.extraDraw = 0,
    this.swaps = 0,
    this.starterRemovals = 0,
    this.submission,
    this.botLevel,
    this.botSeed = 0,
    this.favouredLetters,
    Set<int>? boughtThisTurn,
    List<String>? itemsBoughtThisTurn,
    this.bagRefilled = false,
  })  : bag = bag ?? [],
        discard = discard ?? [],
        hand = hand ?? [],
        itemTray = itemTray ?? [],
        wordsPlayed = wordsPlayed ?? [],
        shop = shop ?? [],
        boughtThisTurn = boughtThisTurn ?? {},
        itemsBoughtThisTurn = itemsBoughtThisTurn ?? [];

  String name;
  int hp;
  int coins;

  /// The difficulty (1 = easiest) if the computer plays this player, else
  /// null.
  final int? botLevel;

  /// Fixes the computer player's style and the words it knows for the whole
  /// game, also after a resume.
  final int botSeed;

  bool get isBot => botLevel != null;

  /// This player's shop offers; null marks a slot already bought.
  final List<Tile?> shop;

  /// A locked shop is not refilled at the start of the next shop phase.
  bool shopLocked;

  /// The item id this player's shop offers for sale, or null (none yet, or
  /// bought). See `Tuning.shopItemFromRound`.
  String? shopItem;

  /// Shop letters this player owned when their latest turn began:
  /// the letters their shop favours this turn when
  /// `Tuning.favourFromNextTurn` is on. Null before their first turn (and
  /// in saves from before this rule).
  Set<String>? favouredLetters;

  /// Rerolls that cost nothing in this player's next shop (from items).
  /// Unused ones expire when that shop ends.
  int freeRerolls;

  /// Extra tiles drawn with the next hand (from items, capped by tuning).
  int extraDraw;

  /// Hand tiles this player may swap (discard 1, draw 1) in their next
  /// spelling phase (from items). Unused ones expire when it ends.
  int swaps;

  /// Starters this player may remove from the game in this shop phase (from
  /// making a Gold, with `Tuning.topStarRemovesStarter`). Unused ones expire
  /// when the shop ends.
  int starterRemovals;

  /// Draw pile; index 0 is the top (drawn next).
  final List<Tile> bag;
  final List<Tile> discard;
  final List<Tile> hand;
  final List<String> itemTray;

  /// Ids of the tiles this player bought in the shop phase they are in.
  /// They sell back at `Tuning.sellRefundSameTurn` until the player draws.
  /// A fused tile is in here only if every copy it was made from was.
  final Set<int> boughtThisTurn;

  /// The items this player bought from the shop in the shop phase they are
  /// in (an id for each one). An item of such an id sells back from the
  /// tray at `Tuning.sellRefundSameTurn` until the player draws.
  final List<String> itemsBoughtThisTurn;

  /// True if this player's bag ran out and was refilled from the discard
  /// since their last shop phase ended (so their next shop can say so).
  bool bagRefilled;

  /// Lower-case words this player has played this game.
  final List<String> wordsPlayed;

  /// Locked-in word for the current round, or null if not yet played.
  Submission? submission;

  Map<String, dynamic> toJson() => {
        'name': name,
        'hp': hp,
        'coins': coins,
        'bag': tilesToJson(bag),
        'discard': tilesToJson(discard),
        'hand': tilesToJson(hand),
        if (boughtThisTurn.isNotEmpty)
          'boughtThisTurn': (boughtThisTurn.toList()..sort()),
        if (bagRefilled) 'bagRefilled': true,
        'itemTray': itemTray,
        if (itemsBoughtThisTurn.isNotEmpty)
          'itemsBoughtThisTurn': itemsBoughtThisTurn,
        'wordsPlayed': wordsPlayed,
        'shop': [for (final t in shop) t?.toJson()],
        'shopLocked': shopLocked,
        if (shopItem != null) 'shopItem': shopItem,
        'freeRerolls': freeRerolls,
        'extraDraw': extraDraw,
        'swaps': swaps,
        if (starterRemovals > 0) 'starterRemovals': starterRemovals,
        'submission': submission?.toJson(),
        if (botLevel != null) 'botLevel': botLevel,
        if (botLevel != null) 'botSeed': botSeed,
        if (favouredLetters != null)
          'favoured': (favouredLetters!.toList()..sort()),
      };

  /// Every tile this player owns (not the shop offers): hand, bag and
  /// discard.
  Iterable<Tile> get ownedTiles => [...hand, ...bag, ...discard];

  /// Tiles still to draw before the bag is refilled: the bag, and any tiles
  /// kept in hand.
  int get tilesLeft => bag.length + hand.length;

  /// Letters of the shop tiles this player owns, any star. Starters do not
  /// count (they never fuse).
  Set<String> get ownedShopLetters => {
        for (final x in ownedTiles)
          if (!x.isStarter) x.letter,
      };

  /// Letters this player owns a shop tile of at [star] or higher.
  Set<String> lettersAtStar(int star) => {
        for (final x in ownedTiles)
          if (!x.isStarter && x.star >= star) x.letter,
      };

  factory PlayerState.fromJson(Map<String, dynamic> j) => PlayerState(
        name: j['name'] as String,
        hp: j['hp'] as int,
        coins: j['coins'] as int,
        // A save from before the bench was removed: its bench tiles go on
        // top of the bag.
        bag: [...tilesFromJson(j['bench'] ?? const []), ...tilesFromJson(j['bag'])],
        discard: tilesFromJson(j['discard']),
        hand: tilesFromJson(j['hand']),
        boughtThisTurn: Set<int>.from((j['boughtThisTurn'] ?? const []) as List),
        bagRefilled: (j['bagRefilled'] ?? false) as bool,
        itemTray: List<String>.from(j['itemTray'] as List),
        itemsBoughtThisTurn: List<String>.from(
            (j['itemsBoughtThisTurn'] ?? const []) as List),
        wordsPlayed: List<String>.from(j['wordsPlayed'] as List),
        shop: [
          for (final e in j['shop'] as List)
            e == null ? null : Tile.fromJson(Map<String, dynamic>.from(e as Map)),
        ],
        shopLocked: j['shopLocked'] as bool,
        shopItem: j['shopItem'] as String?,
        freeRerolls: j['freeRerolls'] as int,
        extraDraw: (j['extraDraw'] ?? 0) as int,
        swaps: (j['swaps'] ?? 0) as int,
        starterRemovals: (j['starterRemovals'] ?? 0) as int,
        submission: j['submission'] == null
            ? null
            : Submission.fromJson(
                Map<String, dynamic>.from(j['submission'] as Map)),
        botLevel: j['botLevel'] as int?,
        botSeed: (j['botSeed'] ?? 0) as int,
        favouredLetters: j['favoured'] == null
            ? null
            : Set<String>.from(j['favoured'] as List),
      );
}
