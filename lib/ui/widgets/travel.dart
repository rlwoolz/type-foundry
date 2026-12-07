import 'package:material_ui/material_ui.dart';

import '../theme/game_theme.dart';
import 'motion.dart';

/// Tiles that travel: a tile that leaves one row and turns up in another
/// (hand to word, shop to bag) is seen to fly there.
///
/// The game never waits for it. The tile is in its new place at once and
/// can be tapped there at once; what flies is a picture of it, drawn on
/// top of the screen, that takes no taps. So tapping or typing as fast as
/// you like works exactly as it does without the flight (theme duration
/// `travel`; 0 switches it off).
///
/// A [TravelScope] around a screen remembers where each tile was last seen.
/// Each tile is wrapped in a [Travel] that names its row.

/// Remembers where the tiles of one screen are and draws the ones in
/// flight. It lays out its child exactly as if it were not there.
class TravelScope extends StatefulWidget {
  const TravelScope({super.key, required this.child});

  final Widget child;

  /// The scope around [context], if any.
  static TravelScopeState? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_TravelMarker>()?.state;

  @override
  State<TravelScope> createState() => TravelScopeState();
}

class _Spot {
  const _Spot(this.zone, this.rect);

  final String zone;

  /// Where on the screen.
  final Rect rect;
}

class _Flight {
  _Flight({
    required this.id,
    required this.from,
    required this.to,
    required this.origin,
    required this.ghost,
    required this.controller,
    required this.onLanded,
  });

  final Object id;
  final Rect from;

  /// Where it lands; this moves if the tile's place does.
  Rect to;

  /// The scope's own place on the screen when the flight began.
  final Offset origin;
  final Widget Function(double size) ghost;
  final AnimationController controller;
  final VoidCallback onLanded;

  /// Where the picture is now: quick off the mark, slowing as it lands.
  Rect get now =>
      Rect.lerp(from, to, Curves.easeOutCubic.transform(controller.value))!;
}

class TravelScopeState extends State<TravelScope>
    with TickerProviderStateMixin {
  final _spots = <Object, _Spot>{};
  final _flights = <_Flight>[];

  /// Controllers of flights that are over, kept until it is safe to
  /// dispose of them.
  final _spent = <AnimationController>[];

  /// The row [id] was last seen in, or null if it has not been seen.
  String? zoneOf(Object id) => _spots[id]?.zone;

  /// Notes where [id] is. A picture on its way there follows.
  void record(Object id, String zone, Rect rect) {
    _spots[id] = _Spot(zone, rect);
    for (final f in _flights) {
      if (f.id == id) f.to = rect;
    }
  }

  /// [id] has turned up at [to] in [zone]: flies a picture of it there
  /// from where it was last seen, then calls [onLanded].
  void fly(Object id, String zone, Rect to, Widget Function(double size) ghost,
      VoidCallback onLanded) {
    final from = _spots[id]?.rect;
    _spots[id] = _Spot(zone, to);
    _clearSpent();
    final run = context.gameTheme.duration('travel');
    final box = context.findRenderObject();
    if (from == null || run == Duration.zero || box is! RenderBox) {
      onLanded();
      return;
    }
    final c = AnimationController(vsync: this, duration: run);
    final flight = _Flight(
      id: id,
      from: from,
      to: to,
      origin: box.localToGlobal(Offset.zero),
      ghost: ghost,
      controller: c,
      onLanded: onLanded,
    );
    c.addStatusListener((status) {
      if (status != AnimationStatus.completed) return;
      if (!_flights.remove(flight)) return;
      _spent.add(c);
      flight.onLanded();
      if (mounted) setState(() {});
    });
    setState(() => _flights.add(flight));
    c.forward();
  }

  /// The tile [id] left its place while its picture was still flying
  /// there: the picture stops, and the tile's next flight starts from
  /// where the picture was.
  void departed(Object id) {
    var any = false;
    for (final f in [..._flights]) {
      if (f.id != id) continue;
      _spots[id] = _Spot(_spots[id]?.zone ?? '', f.now);
      f.controller.stop();
      _flights.remove(f);
      _spent.add(f.controller);
      any = true;
    }
    // Called while widgets are being removed, when nothing may be rebuilt:
    // take the picture off the screen right after this frame.
    if (any) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
  }

  void _clearSpent() {
    for (final c in _spent) {
      c.dispose();
    }
    _spent.clear();
  }

  @override
  void dispose() {
    for (final f in _flights) {
      f.controller.dispose();
    }
    _clearSpent();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      // The child gets the room it would have had without the scope.
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        _TravelMarker(state: this, child: widget.child),
        for (final f in _flights)
          AnimatedBuilder(
            key: ObjectKey(f),
            animation: f.controller,
            builder: (context, _) {
              final r = f.now.shift(-f.origin);
              return Positioned(
                left: r.left,
                top: r.top,
                child: IgnorePointer(child: f.ghost(r.width)),
              );
            },
          ),
      ],
    );
  }
}

class _TravelMarker extends InheritedWidget {
  const _TravelMarker({required this.state, required super.child});

  final TravelScopeState state;

  @override
  bool updateShouldNotify(_TravelMarker old) => old.state != state;
}

/// A tile in the row [zone]. If the tile [id] was last seen in another row
/// of the same [TravelScope], a picture of it ([ghost], at the size it is
/// given) flies from there to here, and [child] shows when it lands; until
/// then [child] is in place, unseen, and takes taps, and [place] (an empty
/// place, if the row has them) shows there. Otherwise [child] enters as an
/// [Appear] would ([appear], [entrance], [order]).
///
/// Without a scope around it, it is an [Appear] and nothing more.
class Travel extends StatefulWidget {
  const Travel({
    super.key,
    required this.id,
    required this.zone,
    required this.ghost,
    required this.child,
    this.place,
    this.enabled = true,
    this.appear = true,
    this.entrance = Entrance.pop,
    this.order = 0,
  });

  final Object id;
  final String zone;
  final Widget Function(double size) ghost;
  final Widget child;
  final Widget? place;

  /// False where nothing should fly in (a screen's first frame).
  final bool enabled;

  /// Whether a tile that does not fly in plays an entrance.
  final bool appear;
  final Entrance entrance;
  final int order;

  @override
  State<Travel> createState() => _TravelState();
}

class _TravelState extends State<Travel> {
  TravelScopeState? _scope;
  bool _decided = false;

  /// Whether this tile came from another row.
  bool _travels = false;

  /// Its picture has been sent on its way.
  bool _sent = false;

  /// Unseen until the picture lands.
  bool _hidden = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scope = TravelScope.maybeOf(context);
    if (_decided) return;
    _decided = true;
    final from = _scope?.zoneOf(widget.id);
    _travels = widget.enabled &&
        from != null &&
        from != widget.zone &&
        context.gameTheme.duration('travel') > Duration.zero;
    _hidden = _travels;
  }

  /// Once laid out: notes where the tile is, and on arrival sends its
  /// picture flying here.
  void _placed() {
    if (!mounted) return;
    final scope = _scope;
    final box = context.findRenderObject();
    if (scope == null || box is! RenderBox || !box.hasSize) return;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    if (_travels && !_sent) {
      _sent = true;
      scope.fly(widget.id, widget.zone, rect, widget.ghost, () {
        if (mounted) setState(() => _hidden = false);
      });
    } else {
      scope.record(widget.id, widget.zone, rect);
    }
  }

  @override
  void dispose() {
    if (_hidden) _scope?.departed(widget.id);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_scope != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _placed());
    }
    final place = widget.place;
    final tile = Opacity(opacity: _hidden ? 0.0 : 1.0, child: widget.child);
    return Appear(
      enabled: widget.appear && !_travels,
      entrance: widget.entrance,
      order: widget.order,
      child: place == null
          ? tile
          : Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                    child: _hidden ? place : const SizedBox.shrink()),
                tile,
              ],
            ),
    );
  }
}
