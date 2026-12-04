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
    List<Tile>? bench,
    List<String>? itemTray,
    List<String>? wordsPlayed,
    this.submission,
  })  : bag = bag ?? [],
        discard = discard ?? [],
        hand = hand ?? [],
        bench = bench ?? [],
        itemTray = itemTray ?? [],
        wordsPlayed = wordsPlayed ?? [];

  String name;
  int hp;
  int coins;

  /// Draw pile; index 0 is the top (drawn next).
  final List<Tile> bag;
  final List<Tile> discard;
  final List<Tile> hand;
  final List<Tile> bench;
  final List<String> itemTray;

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
        'bench': tilesToJson(bench),
        'itemTray': itemTray,
        'wordsPlayed': wordsPlayed,
        'submission': submission?.toJson(),
      };

  factory PlayerState.fromJson(Map<String, dynamic> j) => PlayerState(
        name: j['name'] as String,
        hp: j['hp'] as int,
        coins: j['coins'] as int,
        bag: tilesFromJson(j['bag']),
        discard: tilesFromJson(j['discard']),
        hand: tilesFromJson(j['hand']),
        bench: tilesFromJson(j['bench']),
        itemTray: List<String>.from(j['itemTray'] as List),
        wordsPlayed: List<String>.from(j['wordsPlayed'] as List),
        submission: j['submission'] == null
            ? null
            : Submission.fromJson(
                Map<String, dynamic>.from(j['submission'] as Map)),
      );
}
