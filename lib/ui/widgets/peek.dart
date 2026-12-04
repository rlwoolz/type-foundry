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
class PeekTouch extends StatefulWidget {
  const PeekTouch({super.key, required this.child, this.onTap, this.peek});

  final Widget child;
  final VoidCallback? onTap;

  /// Builds the card, or null if there is nothing to show.
  final WidgetBuilder? peek;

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

  /// The card above the widget (below it if there is no room), kept on
  /// screen.
  Widget _placePeek(WidgetBuilder peek) {
    final layout = GameLayout.of(context);
    final box = context.findRenderObject() as RenderBox?;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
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
          ),
          child: peek(context),
        ),
      ),
    );
  }
}

class _PeekLayout extends SingleChildLayoutDelegate {
  _PeekLayout({required this.target, required this.gap, required this.margin});

  final Rect target;
  final double gap;
  final double margin;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen().deflate(EdgeInsets.all(margin));

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final x = (target.center.dx - childSize.width / 2)
        .clamp(margin, size.width - childSize.width - margin);
    var y = target.top - gap - childSize.height;
    if (y < margin) y = target.bottom + gap;
    y = y.clamp(margin, size.height - childSize.height - margin);
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_PeekLayout old) =>
      old.target != target || old.gap != gap || old.margin != margin;
}
