import 'package:material_ui/material_ui.dart';

import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import 'peek.dart';
import 'tile_view.dart';

/// The hand on the spelling screen: a row of tiles and empty places that
/// the player can put in another order by dragging a tile along the row.
///
/// The dragged tile follows the finger or mouse along the row, a little
/// larger; the tiles it passes move over to make room, and when it is let
/// go it settles into the place it is over. Tapping is as before: a tile
/// is dragged only once the press has moved (see [PeekTouch]).
///
/// It takes exactly the room of a [TileRow] of the same tiles.
class HandRow extends StatefulWidget {
  const HandRow({
    super.key,
    required this.order,
    required this.tileBuilder,
    required this.onMove,
    this.onLift,
    this.canDrag = true,
    this.deal = 0,
  });

  /// The tile ids of the hand's places, left to right.
  final List<int> order;

  /// The tile [id] in place [index], or null for an empty place (the tile
  /// is in the word). The tile's [TileView] takes [drag], which is null
  /// while tiles cannot be dragged.
  final Widget? Function(BuildContext context, int id, int index, TileDrag? drag)
      tileBuilder;

  /// The tile [id] was dropped on place [index].
  final void Function(int id, int index) onMove;

  /// A tile was picked up.
  final VoidCallback? onLift;

  final bool canDrag;

  /// Changes when the hand is dealt again (Shuffle): the tiles then take
  /// their new places at once instead of sliding there.
  final int deal;

  @override
  State<HandRow> createState() => _HandRowState();
}

class _HandRowState extends State<HandRow> {
  /// The tile being dragged, if any.
  int? _dragged;

  /// Where its left edge is, in the row.
  double _left = 0;

  /// How far right of its left edge it was picked up.
  double _grip = 0;

  double get _tile => GameLayout.of(context).unit;
  double get _step => _tile * (1.0 + context.gameTheme.size('tileGap'));

  /// The place the dragged tile is over.
  int get _target =>
      (_left / _step).round().clamp(0, widget.order.length - 1);

  double? _inRow(Offset onScreen) {
    final box = context.findRenderObject();
    return box is RenderBox && box.hasSize
        ? box.globalToLocal(onScreen).dx
        : null;
  }

  void _start(int id, Offset from) {
    final index = widget.order.indexOf(id);
    final x = _inRow(from);
    if (index < 0 || x == null || _dragged != null) return;
    setState(() {
      _dragged = id;
      _left = index * _step;
      _grip = x - _left;
    });
    widget.onLift?.call();
  }

  void _update(int id, Offset at) {
    final x = _inRow(at);
    if (_dragged != id || x == null) return;
    final last = (widget.order.length - 1) * _step;
    setState(() => _left = (x - _grip).clamp(0.0, last));
  }

  void _end(int id) {
    if (_dragged != id) return;
    final to = _target;
    setState(() => _dragged = null);
    widget.onMove(id, to);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.gameTheme;
    final order = widget.order;
    final tile = _tile, step = _step;
    final slide = theme.duration('handShift');

    // The tiles and empty places, by id.
    final tiles = <int, Widget?>{
      for (final (i, id) in order.indexed)
        id: widget.tileBuilder(
            context,
            id,
            i,
            widget.canDrag
                ? TileDrag(
                    onStart: (from) => _start(id, from),
                    onUpdate: (at) => _update(id, at),
                    onEnd: () => _end(id),
                  )
                : null),
    };
    // A dragged tile that is gone from the hand (typed into the word, say)
    // is not dragged any more.
    if (_dragged != null && tiles[_dragged] == null) _dragged = null;
    final dragged = _dragged;
    final from = dragged == null ? -1 : order.indexOf(dragged);
    final to = dragged == null ? -1 : _target;

    // Where each place shows: the places between the dragged tile's old
    // place and the one it is over move one place towards the old one.
    double leftOf(int i) {
      if (dragged == null || i == from) return i * step;
      if (from < to && i > from && i <= to) return (i - 1) * step;
      if (to < from && i >= to && i < from) return (i + 1) * step;
      return i * step;
    }

    Widget place(int i) {
      final id = order[i];
      final lifted = id == dragged;
      return AnimatedPositioned(
        key: ValueKey('cell-$id-${widget.deal}'),
        duration: lifted ? Duration.zero : slide,
        curve: Curves.easeOut,
        // Once a tile has settled, everything is built once more, so that
        // each tile's place on the screen is known where it now is. (After
        // this frame: a slide of no length ends while it is being built.)
        onEnd: lifted
            ? null
            : () => WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) setState(() {});
                }),
        left: lifted ? _left : leftOf(i),
        top: 0,
        width: tile,
        height: tile,
        child: AnimatedScale(
          scale: lifted ? theme.size('dragScale') : 1.0,
          duration: slide,
          child: tiles[id] ?? const TileSlot(),
        ),
      );
    }

    return SizedBox(
      width: order.isEmpty ? 0 : (order.length - 1) * step + tile,
      height: tile,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < order.length; i++)
            if (i != from) place(i),
          // The dragged tile is drawn over the others.
          if (from >= 0) place(from),
        ],
      ),
    );
  }
}
