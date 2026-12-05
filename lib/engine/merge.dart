import 'player_state.dart';
import 'tile.dart';
import 'tuning.dart';

/// Match 3: when a player owns [Tuning.fuseCount] identical shop tiles
/// (same letter, same star) anywhere — hand, bag, discard or bench — they
/// fuse into one tile of the next star (3 Leads → Silver, 2 Silvers → Gold
/// by default). Fuses chain.
///
/// Placement: in hand if any copy was in hand; else on top of the bag if any
/// copy was in the bag or discard (so it is drawn this turn); else on the
/// bench (only when every copy was on the bench).
///
/// Items on the copies move to the fused tile in order; any beyond its slots
/// go back to the item tray, and so does a repeat of an item it already
/// holds (with [Tuning.oneOfEachItemPerTile]).
///
/// Returns the fused tiles created, in order (empty if no fuse).
List<Tile> fuseAll(
  PlayerState p,
  Tuning t,
  String letter,
  int Function() nextId,
) {
  final created = <Tile>[];
  for (var star = 0; star < t.maxStar; star++) {
    bool match(Tile x) => !x.isStarter && x.letter == letter && x.star == star;

    // In-play copies first, so the fused tile lands where it is most useful.
    final zones = [p.hand, p.bag, p.discard, p.bench];
    final need = t.fuseCount(star);
    final taken = <Tile>[];
    var anyHand = false, anyInPlay = false;
    for (final zone in zones) {
      for (final x in zone.where(match)) {
        if (taken.length == need) break;
        taken.add(x);
        if (identical(zone, p.hand)) anyHand = true;
        if (identical(zone, p.bag) || identical(zone, p.discard)) {
          anyInPlay = true;
        }
      }
    }
    if (taken.length < need) break;

    for (final zone in zones) {
      zone.removeWhere((x) => taken.any((y) => identical(x, y)));
    }

    final slots = t.stars[star + 1].itemSlots;
    final kept = <String>[];
    for (final id in [for (final x in taken) ...x.items]) {
      final fits = kept.length < slots &&
          !(t.oneOfEachItemPerTile && kept.contains(id));
      (fits ? kept : p.itemTray).add(id);
    }
    final fused = Tile(
      id: nextId(),
      letter: letter,
      kind: TileKind.shop,
      rarity: taken.first.rarity,
      star: star + 1,
      items: kept,
    );

    if (anyHand) {
      p.hand.add(fused);
    } else if (anyInPlay) {
      p.bag.insert(0, fused);
    } else {
      p.bench.add(fused);
    }
    created.add(fused);
  }
  return created;
}

/// Number of first-star copies of [letter] the player owns anywhere.
int ownedFirstStarCopies(PlayerState p, String letter) => [
      ...p.hand,
      ...p.bag,
      ...p.discard,
      ...p.bench,
    ].where((x) => !x.isStarter && x.letter == letter && x.star == 0).length;
