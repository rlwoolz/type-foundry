import 'dart:async';

import 'package:flutter/gestures.dart'
    show GestureBinding, PointerDeviceKind;
import 'package:material_ui/material_ui.dart';

import '../theme/game_layout.dart';
import '../theme/game_theme.dart';

/// Taps, plus a card that explains the thing under the finger or mouse.
///
/// - Mouse: a click acts at once; hovering shows the card.
/// - Touch, nothing to explain: acts on touch-down (instant; fast taps are
///   never dropped).
/// - Touch, with a card: a short tap acts on release; pressing and holding
///   shows the card until the finger lifts, and does not tap.
///
/// The card goes in the app's top overlay, above the tutorial's dimming.
///
/// With [drag], the thing can also be dragged. A tap then acts when the
/// finger or mouse button lifts (it may still become a drag until then), or
/// sooner: as soon as another finger touches the screen, so that taps with
/// two fingers keep their order. A press that moves more than the theme's
/// `dragSlop` is a drag, not a tap.
class PeekTouch extends StatefulWidget {
  const PeekTouch({
    super.key,
    required this.child,
    this.onTap,
    this.peek,
    this.drag,
    this.below = false,
  });

  final Widget child;
  final VoidCallback? onTap;

  /// What a drag does, or null if the thing cannot be dragged.
  final TileDrag? drag;

  /// Builds the card, or null if there is nothing to show.
  final WidgetBuilder? peek;

  /// Shows the card below the widget (else beside it, else above it),
  /// instead of above it. For the Items row, whose card would otherwise
  /// cover the tiles an item is attached to.
  final bool below;

  @override
  State<PeekTouch> createState() => _PeekTouchState();
}

/// What dragging a tile does. Positions are places on the screen.
class TileDrag {
  const TileDrag({
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
  });

  /// The press at [from] has turned into a drag.
  final void Function(Offset from) onStart;

  /// The finger or mouse is now at [at].
  final void Function(Offset at) onUpdate;

  /// The drag is over: the tile was dropped, or the press was cancelled.
  final VoidCallback onEnd;
}

class _PeekTouchState extends State<PeekTouch> {
  final _portal = OverlayPortalController();
  Timer? _hold;
  bool _holdPeeking = false;

  /// The press that may be a tap or become a drag (with [PeekTouch.drag]):
  /// its pointer and where it went down.
  int? _pointer;
  Offset _from = Offset.zero;
  bool _dragging = false;

  /// Its tap has not acted yet.
  bool _tapOwed = false;

  /// The one press on the screen whose tap has not acted yet.
  static _PeekTouchState? _owing;

  @override
  void dispose() {
    _hold?.cancel();
    _forget();
    super.dispose();
  }

  void _down(PointerDownEvent e) {
    // A press that waits for its finger to lift is a tap now: another
    // finger is down.
    if (_owing != this) _owing?._tapNow();
    final mouse = e.kind == PointerDeviceKind.mouse;
    if (widget.drag != null) {
      if (_pointer != null) return;
      _pointer = e.pointer;
      _from = e.position;
      _dragging = false;
      _tapOwed = true;
      _owing = this;
      GestureBinding.instance.pointerRouter.addGlobalRoute(_anyPointer);
    } else if (widget.peek == null || mouse) {
      widget.onTap?.call();
      return;
    }
    if (widget.peek == null || mouse) return;
    _hold?.cancel();
    _hold = Timer(context.gameTheme.duration('peekHold'), () {
      if (!mounted) return;
      // Held: the card shows, and this is no tap any more.
      _holdPeeking = true;
      _forget();
      _portal.show();
    });
  }

  void _move(PointerMoveEvent e) {
    final drag = widget.drag;
    if (drag == null || e.pointer != _pointer || _holdPeeking) return;
    if (!_dragging) {
      // A tap that already acted (another finger came down) stays a tap.
      if (!_tapOwed) return;
      final slop = GameLayout.of(context).px('dragSlop');
      if ((e.position - _from).distance <= slop) return;
      _dragging = true;
      _forget();
      _hold?.cancel();
      _hold = null;
      // No card while the tile is dragged (a mouse was showing it).
      if (_portal.isShowing) _portal.hide();
      drag.onStart(_from);
    }
    drag.onUpdate(e.position);
  }

  void _up(PointerUpEvent e) {
    if (widget.drag != null) {
      if (e.pointer != _pointer) return;
      _pointer = null;
      final wasDragging = _dragging;
      _dragging = false;
      _endHold();
      if (wasDragging) {
        widget.drag?.onEnd();
      } else {
        _tapNow();
      }
      return;
    }
    final waiting = _hold?.isActive ?? false;
    _endHold();
    if (waiting && e.kind != PointerDeviceKind.mouse) widget.onTap?.call();
  }

  void _cancel(PointerCancelEvent e) {
    if (e.pointer == _pointer) {
      _pointer = null;
      _forget();
      if (_dragging) {
        _dragging = false;
        widget.drag?.onEnd();
      }
    }
    _endHold();
  }

  /// The press is a tap: acts now, once.
  void _tapNow() {
    if (!_tapOwed) return;
    _forget();
    _hold?.cancel();
    _hold = null;
    if (mounted) widget.onTap?.call();
  }

  /// No tap is owed any more.
  void _forget() {
    if (!_tapOwed) return;
    _tapOwed = false;
    if (_owing == this) _owing = null;
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_anyPointer);
  }

  /// Every pointer event on the screen, while a tap is owed: a second
  /// finger anywhere (on a button, say) makes this press a tap at once.
  void _anyPointer(PointerEvent e) {
    if (e is PointerDownEvent && e.pointer != _pointer) _tapNow();
  }

  void _endHold() {
    _hold?.cancel();
    _hold = null;
    if (_holdPeeking) {
      _holdPeeking = false;
      _portal.hide();
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget w = Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _down,
      onPointerMove: widget.drag == null ? null : _move,
      onPointerUp: _up,
      onPointerCancel: _cancel,
      child: widget.child,
    );
    final peek = widget.peek;
    if (peek == null) return w;
    w = OverlayPortal(
      overlayLocation: OverlayChildLocation.rootOverlay,
      controller: _portal,
      overlayChildBuilder: (overlayContext) => _placePeek(peek),
      child: w,
    );
    return MouseRegion(
      onEnter: (_) {
        if (!_dragging) _portal.show();
      },
      onExit: (_) => _portal.hide(),
      child: w,
    );
  }

  /// The card above the widget (below it if there is no room), or the
  /// other way round with [PeekTouch.below], kept on screen.
  Widget _placePeek(WidgetBuilder peek) {
    final layout = GameLayout.of(context);
    final box = context.findRenderObject() as RenderBox?;
    final overlay = Overlay.of(context, rootOverlay: true)
        .context
        .findRenderObject() as RenderBox?;
    if (box == null || overlay == null || !box.hasSize) {
      return const SizedBox.shrink();
    }
    final target =
        box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomSingleChildLayout(
          delegate: _PeekLayout(
            target: target,
            gap: layout.px('peekGap'),
            margin: layout.px('peekMargin'),
            below: widget.below,
          ),
          child: peek(context),
        ),
      ),
    );
  }
}

class _PeekLayout extends SingleChildLayoutDelegate {
  _PeekLayout({
    required this.target,
    required this.gap,
    required this.margin,
    required this.below,
  });

  final Rect target;
  final double gap;
  final double margin;
  final bool below;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen().deflate(EdgeInsets.all(margin));

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final x = (target.center.dx - childSize.width / 2)
        .clamp(margin, size.width - childSize.width - margin);
    final lowest = size.height - childSize.height - margin;
    final above = target.top - gap - childSize.height;
    final under = target.bottom + gap;
    final fitsAbove = above >= margin;
    final fitsUnder = under <= lowest;
    if (!below) {
      return Offset(x, (fitsAbove ? above : under).clamp(margin, lowest));
    }
    // Below; else beside, level with the widget's top; else above.
    if (fitsUnder) return Offset(x, under);
    final side = target.top.clamp(margin, lowest);
    final right = target.right + gap;
    if (right + childSize.width <= size.width - margin) {
      return Offset(right, side);
    }
    final left = target.left - gap - childSize.width;
    if (left >= margin) return Offset(left, side);
    return Offset(x, (fitsAbove ? above : under).clamp(margin, lowest));
  }

  @override
  bool shouldRelayout(_PeekLayout old) =>
      old.target != target ||
      old.gap != gap ||
      old.margin != margin ||
      old.below != below;
}
