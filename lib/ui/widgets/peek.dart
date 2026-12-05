import 'dart:async';

import 'package:flutter/gestures.dart' show PointerDeviceKind;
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
class PeekTouch extends StatefulWidget {
  const PeekTouch({
    super.key,
    required this.child,
    this.onTap,
    this.peek,
    this.below = false,
  });

  final Widget child;
  final VoidCallback? onTap;

  /// Builds the card, or null if there is nothing to show.
  final WidgetBuilder? peek;

  /// Shows the card below the widget (else beside it, else above it),
  /// instead of above it. For the Items row, whose card would otherwise
  /// cover the tiles an item is attached to.
  final bool below;

  @override
  State<PeekTouch> createState() => _PeekTouchState();
}

class _PeekTouchState extends State<PeekTouch> {
  final _portal = OverlayPortalController();
  Timer? _hold;
  bool _holdPeeking = false;

  @override
  void dispose() {
    _hold?.cancel();
    super.dispose();
  }

  void _down(PointerDownEvent e) {
    if (widget.peek == null || e.kind == PointerDeviceKind.mouse) {
      widget.onTap?.call();
      return;
    }
    _hold?.cancel();
    _hold = Timer(context.gameTheme.duration('peekHold'), () {
      if (!mounted) return;
      _holdPeeking = true;
      _portal.show();
    });
  }

  void _up(PointerUpEvent e) {
    final waiting = _hold?.isActive ?? false;
    _endHold();
    if (waiting && e.kind != PointerDeviceKind.mouse) widget.onTap?.call();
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
      onPointerUp: _up,
      onPointerCancel: (_) => _endHold(),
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
      onEnter: (_) => _portal.show(),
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
