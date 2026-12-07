import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/game_layout.dart';
import '../theme/game_theme.dart';

/// Effects for the game's big moments. Like the animations in motion.dart,
/// every amount and duration comes from the theme (a duration of 0 switches
/// an effect off), and each one plays once and ends: nothing repeats.

/// A band of light that crosses its child once, like a glint on metal.
///
/// Plays when first built if [play] is true, and each time [play] turns
/// true after that. It waits [wait], then `glintStagger` × [order], so a
/// row of tiles shines one after another. The band is drawn over the child,
/// inside corners of [radius] pixels; it changes no layout and takes no
/// taps.
class Glint extends StatefulWidget {
  const Glint({
    super.key,
    required this.child,
    required this.radius,
    this.play = true,
    this.order = 0,
    this.wait = Duration.zero,
  });

  final Widget child;
  final double radius;
  final bool play;
  final int order;
  final Duration wait;

  @override
  State<Glint> createState() => _GlintState();
}

class _GlintState extends State<Glint> with SingleTickerProviderStateMixin {
  AnimationController? _c;
  Animation<double> _sweep = kAlwaysCompleteAnimation;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c != null) return;
    final theme = context.gameTheme;
    final run = theme.duration('glint');
    final wait = widget.wait + theme.duration('glintStagger') * widget.order;
    final total = run + wait;
    final c = _c = AnimationController(vsync: this, duration: total);
    _sweep = CurvedAnimation(
      parent: c,
      curve: Interval(
          total == Duration.zero
              ? 0.0
              : wait.inMicroseconds / total.inMicroseconds,
          1.0,
          curve: Curves.easeInOut),
    );
    if (widget.play && run > Duration.zero) {
      c.forward();
    } else {
      c.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(Glint old) {
    super.didUpdateWidget(old);
    if (widget.play &&
        !old.play &&
        context.gameTheme.duration('glint') > Duration.zero) {
      _c?.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.gameTheme;
    final light = theme.color('glint');
    final clear = light.withValues(alpha: 0);
    final half = theme.size('glintWidth') / 2;
    final corners = BorderRadius.circular(widget.radius);
    return AnimatedBuilder(
      animation: _sweep,
      child: widget.child,
      builder: (context, child) {
        final t = _sweep.value;
        // The middle of the band, from just before the child's top-left
        // corner to just past its bottom-right one.
        final at = (1.0 + 2 * half) * t - half;
        final moving = t > 0 && t < 1.0;
        return DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: corners,
            gradient: moving
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [clear, light, clear],
                    stops: [
                      (at - half).clamp(0.0, 1.0),
                      at.clamp(0.0, 1.0),
                      (at + half).clamp(0.0, 1.0),
                    ],
                  )
                : null,
          ),
          child: child,
        );
      },
    );
  }
}

/// A short burst of sparks from behind its child, once, when first built:
/// the winner's name. The sparks start at the child's edge, fly outwards,
/// sink a little and fade. They change no layout and take no taps.
class Sparks extends StatefulWidget {
  const Sparks({super.key, required this.child});

  final Widget child;

  @override
  State<Sparks> createState() => _SparksState();
}

class _SparksState extends State<Sparks> with SingleTickerProviderStateMixin {
  AnimationController? _c;
  List<_Spark> _sparks = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c != null) return;
    final theme = context.gameTheme;
    final count = theme.size('sparkCount').round();
    final random = math.Random();
    _sparks = [
      for (var i = 0; i < count; i++)
        _Spark(
          // Spread evenly around the child, each a little off its place.
          angle: 2 * math.pi * (i + random.nextDouble()) / count,
          reach: (1.0 + random.nextDouble()) / 2,
          size: (1.0 + random.nextDouble()) / 2,
          second: i.isOdd,
        ),
    ];
    _c = AnimationController(vsync: this, duration: theme.duration('sparks'))
      ..forward();
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    return CustomPaint(
      painter: _SparksPainter(
        progress: _c!,
        sparks: _sparks,
        colours: [theme.highlight, theme.color('spark')],
        distance: layout.px('sparkDistance'),
        fall: layout.px('sparkFall'),
        width: layout.px('sparkSize'),
        length: layout.px('sparkLength'),
      ),
      child: widget.child,
    );
  }
}

class _Spark {
  const _Spark({
    required this.angle,
    required this.reach,
    required this.size,
    required this.second,
  });

  /// Direction, as an angle around the child.
  final double angle;

  /// How far it flies and how thick it is, as parts of the theme's amounts.
  final double reach;
  final double size;

  /// Drawn in the second colour.
  final bool second;
}

class _SparksPainter extends CustomPainter {
  _SparksPainter({
    required this.progress,
    required this.sparks,
    required this.colours,
    required this.distance,
    required this.fall,
    required this.width,
    required this.length,
  }) : super(repaint: progress);

  final Animation<double> progress;
  final List<_Spark> sparks;
  final List<Color> colours;
  final double distance;
  final double fall;
  final double width;
  final double length;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0 || t >= 1.0) return;
    final out = Curves.easeOutCubic.transform(t);
    final centre = size.center(Offset.zero);
    for (final s in sparks) {
      final direction = Offset(math.cos(s.angle), math.sin(s.angle));
      // From the edge of the child (an oval inside its box) outwards,
      // sinking as it slows.
      final start = centre +
          Offset(direction.dx * size.width / 2, direction.dy * size.height / 2);
      final head =
          start + direction * (distance * s.reach * out) + Offset(0, fall * t * t);
      final tail = head - direction * (length * s.size * (1.0 - t));
      canvas.drawLine(
        tail,
        head,
        Paint()
          ..color = colours[s.second ? 1 : 0].withValues(alpha: 1.0 - t)
          ..strokeWidth = width * s.size
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_SparksPainter old) =>
      old.sparks != sparks || old.distance != distance;
}
