import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/game_layout.dart';
import '../theme/game_theme.dart';

/// Small reusable animations. Durations and amounts come from the theme
/// (`durationsMs`, `sizes`), so a theme can slow them down or turn them off
/// (a duration of 0 shows the end state at once).
///
/// Each one plays when its widget is first built. Key it by what it shows
/// (a tile id) so a new tile animates and one that stays put does not.
///
/// Each wrapper keeps the same widget structure for its whole life (an
/// identity transform once finished, never the bare child): swapping the
/// structure would rebuild the child from scratch and lose its state.

/// How a widget enters.
enum Entrance {
  /// Turns over from edge-on, like a tile being dealt.
  flip,

  /// Grows from smaller and fades in.
  pop,

  /// Fades in.
  fade,

  /// Falls from a little above, lands and settles with one small bounce.
  drop,
}

/// Plays an entrance once, when first built. [order] staggers a row: the
/// widget waits `appearStagger` × [order] before it starts.
class Appear extends StatefulWidget {
  const Appear({
    super.key,
    required this.child,
    this.entrance = Entrance.pop,
    this.order = 0,
    this.enabled = true,
    this.durationKey,
  });

  final Widget child;
  final Entrance entrance;
  final int order;

  /// False shows the child as it is (e.g. on a screen's first frame, where
  /// everything appearing at once would be noise).
  final bool enabled;

  /// Theme duration key; defaults to `deal` for [Entrance.flip], `curtain`
  /// for [Entrance.fade], `drop` for [Entrance.drop] and `appear`
  /// otherwise.
  final String? durationKey;

  @override
  State<Appear> createState() => _AppearState();
}

class _AppearState extends State<Appear> with SingleTickerProviderStateMixin {
  AnimationController? _c;
  Curve _curve = Curves.linear;

  /// Whether to animate is decided once, on the first build: a later
  /// resize or theme change must not replay (or start) the entrance.
  bool _decided = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_decided) return;
    _decided = true;
    if (!widget.enabled) return;
    final theme = context.gameTheme;
    final key = widget.durationKey ??
        switch (widget.entrance) {
          Entrance.flip => 'deal',
          Entrance.fade => 'curtain',
          Entrance.drop => 'drop',
          Entrance.pop => 'appear',
        };
    final run = theme.duration(key);
    final wait = theme.duration('appearStagger') * widget.order;
    final total = run + wait;
    // The wait is the first part of one controller, so there is no timer
    // to outlive the widget.
    final start = total == Duration.zero
        ? 0.0
        : wait.inMicroseconds / total.inMicroseconds;
    // A drop has its own shape (a fall, then a bounce): see build.
    _curve = Interval(start, 1.0,
        curve: widget.entrance == Entrance.drop
            ? Curves.linear
            : Curves.easeOut);
    _c = AnimationController(vsync: this, duration: total)..forward();
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (c == null) return widget.child;
    final theme = context.gameTheme;
    return AnimatedBuilder(
      animation: c,
      child: widget.child,
      builder: (context, child) {
        final t = _curve.transform(c.value);
        switch (widget.entrance) {
          case Entrance.flip:
            // Seen from in front, a turning tile narrows to its edge and
            // widens again: width follows the cosine of the turn.
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.diagonal3Values(
                  math.cos((1.0 - t) * math.pi / 2), 1.0, 1.0),
              child: child,
            );
          case Entrance.pop:
            final from = theme.size('appearScale');
            return Opacity(
              opacity: t,
              child: Transform.scale(scale: from + (1.0 - from) * t, child: child),
            );
          case Entrance.fade:
            return Opacity(opacity: t, child: child);
          case Entrance.drop:
            final height = GameLayout.of(context).px('dropHeight');
            final landAt = theme.size('dropLandAt');
            // Falls faster and faster until it lands, then rises once by
            // a part of the height and comes to rest.
            final up = t >= 1.0
                ? 0.0
                : t < landAt
                    ? 1.0 - (t / landAt) * (t / landAt)
                    : theme.size('dropBounce') *
                        math.sin(math.pi * (t - landAt) / (1.0 - landAt));
            return Opacity(
              opacity: (t / landAt).clamp(0.0, 1.0),
              child: Transform.translate(
                  offset: Offset(0, -height * up), child: child),
            );
        }
      },
    );
  }
}

/// How [Bump] moves.
enum BumpStyle {
  /// Swells and settles.
  swell,

  /// Shakes side to side.
  shake,
}

/// Plays a short swell (or shake) each time [trigger] changes, e.g. a score
/// that just went up or a tile that just lit.
class Bump extends StatefulWidget {
  const Bump({
    super.key,
    required this.trigger,
    required this.child,
    this.style = BumpStyle.swell,
    this.strength = 1.0,
  });

  final Object? trigger;
  final Widget child;
  final BumpStyle style;

  /// Multiplies the theme's amount (`bumpScale`, `shakeAmount`): a bigger
  /// event moves more.
  final double strength;

  @override
  State<Bump> createState() => _BumpState();
}

class _BumpState extends State<Bump> with SingleTickerProviderStateMixin {
  AnimationController? _c;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _c ??= AnimationController(
        vsync: this, duration: context.gameTheme.duration('bump'));
  }

  @override
  void didUpdateWidget(Bump old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) _c?.forward(from: 0);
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
    return AnimatedBuilder(
      animation: _c!,
      child: widget.child,
      builder: (context, child) {
        final t = _c!.value;
        // 0 at rest (start and end).
        final wave = t >= 1.0 ? 0.0 : math.sin(math.pi * t);
        return switch (widget.style) {
          BumpStyle.swell => Transform.scale(
              scale: 1.0 + theme.size('bumpScale') * widget.strength * wave,
              child: child),
          BumpStyle.shake => Transform.translate(
              offset: Offset(
                  layout.px('shakeAmount') *
                      widget.strength *
                      wave *
                      math.sin(math.pi * 2 * theme.size('shakeWaves') * t),
                  0),
              child: child),
        };
      },
    );
  }
}

/// A glow that flares out and fades behind its child, with a swell: a forged tile.
/// Plays once, when first built.
class Burst extends StatefulWidget {
  const Burst({super.key, required this.child, this.radius});

  final Widget child;

  /// Corner radius of the glow, in pixels (the child's shape).
  final double? radius;

  @override
  State<Burst> createState() => _BurstState();
}

class _BurstState extends State<Burst> with SingleTickerProviderStateMixin {
  AnimationController? _c;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _c ??= AnimationController(
        vsync: this, duration: context.gameTheme.duration('fuse'))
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
    return AnimatedBuilder(
      animation: _c!,
      child: widget.child,
      builder: (context, child) {
        final t = _c!.value;
        final done = t >= 1.0;
        final glow = layout.px('fuseGlow');
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius ?? 0.0),
            boxShadow: done
                ? null
                : [
                    BoxShadow(
                      color: theme.highlight.withValues(alpha: 1.0 - t),
                      blurRadius: glow * t,
                      spreadRadius: glow * t / 2,
                    ),
                  ],
          ),
          child: Transform.scale(
            scale: done
                ? 1.0
                : 1.0 + theme.size('fuseScale') * math.sin(math.pi * t),
            child: child,
          ),
        );
      },
    );
  }
}

/// A label that rises and fades away once, when first built: "+5" over a
/// tile that just scored.
class FloatUp extends StatefulWidget {
  const FloatUp({super.key, required this.child});

  final Widget child;

  @override
  State<FloatUp> createState() => _FloatUpState();
}

class _FloatUpState extends State<FloatUp> with SingleTickerProviderStateMixin {
  AnimationController? _c;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _c ??= AnimationController(
        vsync: this, duration: context.gameTheme.duration('floatUp'))
      ..forward();
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rise = GameLayout.of(context).px('floatRise');
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c!,
        child: widget.child,
        builder: (context, child) {
          final t = Curves.easeOut.transform(_c!.value);
          return Opacity(
            opacity: 1.0 - _c!.value,
            child: Transform.translate(offset: Offset(0, -rise * t), child: child),
          );
        },
      ),
    );
  }
}

/// Builds with `started` false on its first frame and true afterwards, so a
/// screen can skip entrance animations for what is already there when it
/// opens and play them for what arrives later.
class AfterFirstFrame extends StatefulWidget {
  const AfterFirstFrame({super.key, required this.builder});

  final Widget Function(BuildContext context, bool started) builder;

  @override
  State<AfterFirstFrame> createState() => _AfterFirstFrameState();
}

class _AfterFirstFrameState extends State<AfterFirstFrame> {
  bool _started = false;

  @override
  void initState() {
    super.initState();
    // Later builds see true; no rebuild is needed for that.
    WidgetsBinding.instance.addPostFrameCallback((_) => _started = true);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _started);
}
