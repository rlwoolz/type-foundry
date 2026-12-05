import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/motion.dart';
import 'tutorial.dart';
import 'tutorial_director.dart';
import 'tutorial_layer.dart';

/// The current tutorial step on screen: everything dimmed except the parts
/// it points at, which the player can tap (unless the step waits for its
/// own button), and a box with the step's text and buttons.
class TutorialOverlay extends StatefulWidget {
  const TutorialOverlay({
    super.key,
    required this.director,
    required this.layer,
  });

  final TutorialDirector director;
  final TutorialLayerState layer;

  @override
  State<TutorialOverlay> createState() => _TutorialOverlayState();
}

class _TutorialOverlayState extends State<TutorialOverlay> {
  /// The lit-up parts of the screen, in the layer's coordinates.
  List<Rect> _holes = const [];

  /// Where the open dialog is, if one is. It dims the screen itself, so the
  /// overlay only rings the parts of it the step points at, every part of
  /// it can be used, and the text box keeps off it.
  Rect? _dialog;

  @override
  void initState() {
    super.initState();
    widget.director.addListener(_changed);
    // Targets move (screens fade in, tiles pop in, dialogs open): follow
    // them.
    widget.layer.followFrames(_follow);
  }

  @override
  void didUpdateWidget(TutorialOverlay old) {
    super.didUpdateWidget(old);
    if (old.director != widget.director) {
      old.director.removeListener(_changed);
      widget.director.addListener(_changed);
    }
    if (old.layer != widget.layer) {
      old.layer.followFrames(null);
      widget.layer.followFrames(_follow);
    }
  }

  @override
  void dispose() {
    widget.layer.followFrames(null);
    widget.director.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    final (holes, dialog) = _measure();
    setState(() {
      _holes = holes;
      _dialog = dialog;
    });
  }

  void _follow() {
    if (!mounted) return;
    final (holes, dialog) = _measure();
    if (listEquals(holes, _holes) && dialog == _dialog) return;
    setState(() {
      _holes = holes;
      _dialog = dialog;
    });
  }

  /// Where the step's targets are, and the open dialog if they are in one.
  (List<Rect>, Rect?) _measure() {
    final step = widget.director.step;
    if (step == null || step.hidden) return (const [], null);
    final found = <String, Rect>{
      for (final id in step.targets)
        if (widget.layer.rectOf(id) case final Rect r) id: r,
    };
    // An open dialog is all the player can use.
    final dialog = found.keys
        .where((id) => id.startsWith(TutorialIds.dialogPrefix))
        .toList();
    if (dialog.isEmpty) return ([for (final r in found.values) r], null);
    final holes = [for (final id in dialog) found[id]!];
    final area = [
      ...holes,
      for (final id in [TutorialIds.dialogTitle, TutorialIds.dialogBody])
        ?widget.layer.rectOf(id),
    ].reduce((a, b) => a.expandToInclude(b));
    return (holes, area);
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.director.step;
    // Nothing to show: the game runs on (a hidden step, or the parts the
    // step points at are not on screen yet).
    if (step == null ||
        step.hidden ||
        (step.targets.isNotEmpty && _holes.isEmpty)) {
      return const SizedBox.shrink();
    }
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final pad = layout.px('tutorialHolePad');
    final radius = layout.px('tutorialRadius');
    final holes = [for (final h in _holes) h.inflate(pad)];

    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _ScrimPainter(
              holes: holes,
              radius: radius,
              scrim: theme.color('tutorialScrim'),
              ring: theme.color('tutorialRing'),
              ringWidth: layout.px('tutorialRing'),
              shade: _dialog == null,
              passThrough: !step.waitsForButton,
            ),
          ),
        ),
        Positioned.fill(
          child: CustomSingleChildLayout(
            delegate: _BubbleLayout(
              holes: holes,
              avoid: _dialog?.inflate(pad),
              gap: layout.px('tutorialGap'),
              margin: layout.px('tutorialMargin'),
            ),
            child: Appear(
              key: ValueKey('tutorial-${step.id}'),
              entrance: Entrance.fade,
              child: _Bubble(director: widget.director, step: step),
            ),
          ),
        ),
      ],
    );
  }
}

/// The step's text and its buttons.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.director, required this.step});

  final TutorialDirector director;
  final TutorialStep step;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final buttons = step.until == TutorialUntil.end
        ? [
            GameButton(
              label: Strings.titleScreen,
              kind: GameButtonKind.secondary,
              onPressed: director.leave,
            ),
            GameButton(
              label: Strings.keepPlaying,
              onPressed: () => director.keepPlaying(),
            ),
          ]
        : [
            GameButton(
              label: Strings.endTutorial,
              kind: GameButtonKind.secondary,
              onPressed: director.leave,
            ),
            if (step.until == TutorialUntil.next)
              GameButton(label: Strings.tutorialNext, onPressed: director.next),
          ];
    return Material(
      type: MaterialType.transparency,
      child: Container(
        width: layout.px('tutorialBubbleWidth'),
        padding: EdgeInsets.all(layout.px('padding')),
        decoration: BoxDecoration(
          color: theme.panel,
          borderRadius: BorderRadius.circular(layout.px('panelRadius')),
          border: Border.all(
            color: theme.color('tutorialRing'),
            width: layout.px('tutorialRing'),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            SizedBox(
              width: double.infinity,
              child: Text(
                director.text,
                style: layout.textStyle('bodyText', theme.text),
              ),
            ),
            SizedBox(height: layout.px('padding')),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: layout.px('tileGap'),
              runSpacing: layout.px('tileGap'),
              children: buttons,
            ),
          ],
        ),
      ),
    );
  }
}

/// Dims everything but [holes] (unless [shade] is off) and rings them.
/// With the shade on, taps outside the holes stop here, and taps inside
/// reach the game when [passThrough] is set. With it off, every tap does.
class _ScrimPainter extends CustomPainter {
  _ScrimPainter({
    required this.holes,
    required this.radius,
    required this.scrim,
    required this.ring,
    required this.ringWidth,
    required this.shade,
    required this.passThrough,
  });

  final List<Rect> holes;
  final double radius;
  final Color scrim;
  final Color ring;
  final double ringWidth;
  final bool shade;
  final bool passThrough;

  RRect _round(Rect r) => RRect.fromRectAndRadius(r, Radius.circular(radius));

  @override
  void paint(Canvas canvas, Size size) {
    if (shade) {
      // Shade everything, then clear the holes.
      final all = Offset.zero & size;
      canvas.saveLayer(all, Paint());
      canvas.drawRect(all, Paint()..color = scrim);
      final clear = Paint()..blendMode = BlendMode.clear;
      for (final h in holes) {
        canvas.drawRRect(_round(h), clear);
      }
      canvas.restore();
    }
    final stroke = Paint()
      ..color = ring
      ..style = PaintingStyle.stroke
      ..strokeWidth = ringWidth;
    for (final h in holes) {
      canvas.drawRRect(_round(h), stroke);
    }
  }

  @override
  bool hitTest(Offset position) =>
      shade && (!passThrough || !holes.any((h) => h.contains(position)));

  @override
  bool shouldRepaint(_ScrimPainter old) =>
      !listEquals(old.holes, holes) ||
      old.scrim != scrim ||
      old.ring != ring ||
      old.shade != shade ||
      old.passThrough != passThrough;
}

/// Puts the text box next to the lit-up parts without covering them:
/// below, above, right or left of them, else in a corner or by an edge,
/// else where it covers least of them.
class _BubbleLayout extends SingleChildLayoutDelegate {
  _BubbleLayout({
    required this.holes,
    this.avoid,
    required this.gap,
    required this.margin,
  });

  final List<Rect> holes;

  /// Another area the box should keep off (an open dialog).
  final Rect? avoid;
  final double gap;
  final double margin;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size child) {
    final centre = Offset(
      (size.width - child.width) / 2,
      (size.height - child.height) / 2,
    );
    if (holes.isEmpty) return centre;
    final all = holes.reduce((a, b) => a.expandToInclude(b));
    Offset inside(Offset o) => Offset(
          o.dx.clamp(
              margin, math.max(margin, size.width - child.width - margin)),
          o.dy.clamp(
              margin, math.max(margin, size.height - child.height - margin)),
        );
    final right = size.width - child.width - margin;
    final bottom = size.height - child.height - margin;
    final middleX = (size.width - child.width) / 2;
    final middleY = (size.height - child.height) / 2;
    final candidates = [
      Offset(all.center.dx - child.width / 2, all.bottom + gap),
      Offset(all.center.dx - child.width / 2, all.top - gap - child.height),
      Offset(all.right + gap, all.center.dy - child.height / 2),
      Offset(all.left - gap - child.width, all.center.dy - child.height / 2),
      Offset(right, bottom),
      Offset(margin, bottom),
      Offset(right, margin),
      Offset(margin, margin),
      Offset(middleX, bottom),
      Offset(middleX, margin),
      Offset(right, middleY),
      Offset(margin, middleY),
    ];
    // How much of the lit-up parts (and the dialog) the box would cover.
    final keepOff = [...holes, ?avoid];
    double covered(Offset o) {
      final box = o & child;
      var area = 0.0;
      for (final h in keepOff) {
        final i = h.intersect(box);
        if (i.width > 0 && i.height > 0) area += i.width * i.height;
      }
      return area;
    }

    // The first place that covers none of them, else the one that covers
    // least.
    Offset? best;
    var least = double.infinity;
    for (final c in candidates) {
      final o = inside(c);
      final a = covered(o);
      if (a == 0) return o;
      if (a < least) {
        least = a;
        best = o;
      }
    }
    return best ?? centre;
  }

  @override
  bool shouldRelayout(_BubbleLayout old) =>
      !listEquals(old.holes, holes) ||
      old.avoid != avoid ||
      old.gap != gap ||
      old.margin != margin;
}
