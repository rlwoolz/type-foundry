import 'player_state.dart';
import 'tile.dart';
import 'tuning.dart';

/// An item that forging sent back to the item tray: [repeat] when the
/// forged tile already held the same item, else it had no slot left.
typedef ReturnedItem = ({String id, bool repeat});

/// Forging: when a player owns [Tuning.fuseCount] identical shop tiles
/// (same letter, same star) anywhere (hand, bag or discard), they fuse into
/// one tile of the next star (3 Leads → Silver, 2 Silvers → Gold by
/// default). Fuses chain. (The game calls this "forge"; the code says fuse.)
///
/// Placement: in hand if any copy was in hand; else on top of the bag, so
/// it is drawn this turn.
///
/// Every item on the copies moves to the fused tile, the one attached
/// first in the first slot. If the fused tile has too few slots, the items
/// attached last go back to the item tray; so does a repeat of an item it
/// already holds (with [Tuning.oneOfEachItemPerTile]). With 3 Leads to a
/// Silver and 2 Silvers to a Gold, only a Gold can be short of a slot: a
/// Silver with 2 items and a new Silver whose Leads held 2 more. Items
/// with no attach time (see [Tile.itemTimes]) keep the copies' order.
///
/// A fused tile counts as bought this turn (see
/// [PlayerState.boughtThisTurn]) only if every copy it was made from was.
///
/// Returns the fused tiles created, in order (empty if no fuse). The items
/// sent back to the tray are added to [returned], if given.
List<Tile> fuseAll(
  PlayerState p,
  Tuning t,
  String letter,
  int Function() nextId, {
  List<ReturnedItem>? returned,
}) {
  final created = <Tile>[];
  for (var star = 0; star < t.maxStar; star++) {
    bool match(Tile x) => !x.isStarter && x.letter == letter && x.star == star;

    final zones = [p.hand, p.bag, p.discard];
    final need = t.fuseCount(star);
    final taken = <Tile>[];
    var anyHand = false;
    for (final zone in zones) {
      for (final x in zone.where(match)) {
        if (taken.length == need) break;
        taken.add(x);
        if (identical(zone, p.hand)) anyHand = true;
      }
    }
    if (taken.length < need) break;

    for (final zone in zones) {
      zone.removeWhere((x) => taken.any((y) => identical(x, y)));
    }

    final slots = t.stars[star + 1].itemSlots;
    // The copies' items, the one attached first at the front (items
    // attached at the same time stay in the copies' order).
    final held = [
      for (final x in taken)
        for (var i = 0; i < x.items.length; i++)
          (id: x.items[i], time: x.itemTime(i)),
    ];
    final byAge = [for (var i = 0; i < held.length; i++) i]..sort((a, b) {
        final c = held[a].time.compareTo(held[b].time);
        return c != 0 ? c : a.compareTo(b);
      });
    final fused = Tile(
      id: nextId(),
      letter: letter,
      kind: TileKind.shop,
      rarity: taken.first.rarity,
      star: star + 1,
    );
    for (final i in byAge) {
      final item = held[i];
      final repeat =
          t.oneOfEachItemPerTile && fused.items.contains(item.id);
      if (!repeat && fused.items.length < slots) {
        fused.attach(item.id, item.time);
      } else {
        p.itemTray.add(item.id);
        returned?.add((id: item.id, repeat: repeat));
      }
    }

    final allNew = taken.every((x) => p.boughtThisTurn.contains(x.id));
    p.boughtThisTurn.removeAll([for (final x in taken) x.id]);
    if (allNew) p.boughtThisTurn.add(fused.id);

    if (anyHand) {
      p.hand.add(fused);
    } else {
      p.bag.insert(0, fused);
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
    ].where((x) => !x.isStarter && x.letter == letter && x.star == 0).length;
