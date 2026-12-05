import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine/tile.dart';
import '../../engine/tuning.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import 'tile_view.dart';

/// A forged tile, shown big in the middle of the screen so nobody misses it:
/// the tile turns over from its old star to its new one (once per step of a
/// chain: Lead → Silver → Gold) and glows. Then it stays, with its name and
/// what it changed, until the player taps anywhere: so there is time to
/// read it. A tap while the tile is still turning shows the end at once;
/// a tap after that calls [onDone].
///
/// Times come from the theme (`upgradeFade`, `upgradeTurn`, `upgradeHold`);
/// all 0 shows the end at once.
class UpgradeReveal extends StatefulWidget {
  const UpgradeReveal({
    super.key,
    required this.tiles,
    required this.tuning,
    required this.onDone,
    this.note,
  });

  /// The tiles forged, in order (a chain: a Silver, then a Gold).
  final List<Tile> tiles;
  final Tuning tuning;
  final VoidCallback onDone;

  /// An extra line under the last tile's name.
  final String? note;

  @override
  State<UpgradeReveal> createState() => _UpgradeRevealState();
}

class _UpgradeRevealState extends State<UpgradeReveal>
    with SingleTickerProviderStateMixin {
  AnimationController? _c;
  int _fade = 0, _turn = 0, _hold = 0, _total = 0;
  bool _done = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c != null) return;
    final theme = context.gameTheme;
    _fade = theme.duration('upgradeFade').inMilliseconds;
    _turn = theme.duration('upgradeTurn').inMilliseconds;
    _hold = theme.duration('upgradeHold').inMilliseconds;
    _total = _fade + widget.tiles.length * (_turn + _hold);
    _c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _total),
    );
    if (_total > 0) _c!.forward();
  }

  /// A tap: shows the end if the tile is still turning, else closes.
  void _tap() {
    if (_c!.isAnimating) {
      _c!.value = 1.0;
      return;
    }
    if (_done || !mounted) return;
    _done = true;
    widget.onDone();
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
    final t = widget.tuning;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _tap,
      child: AnimatedBuilder(
        animation: _c!,
        builder: (context, _) {
          final ms = _c!.value * _total;
          // Fade in, then each step (turn over, glow); it then stays.
          final opacity = _fade == 0 ? 1.0 : (ms / _fade).clamp(0.0, 1.0);
          final perStep = _turn + _hold;
          final into = (ms - _fade).clamp(0.0, perStep * widget.tiles.length);
          final step = perStep == 0
              ? widget.tiles.length - 1
              : math.min(widget.tiles.length - 1, into ~/ perStep);
          final local = into - step * perStep;
          // 0 → 1 as the tile turns over; then the glow runs 0 → 1.
          final turned = _turn == 0 ? 1.0 : (local / _turn).clamp(0.0, 1.0);
          final glow = _hold == 0
              ? 1.0
              : ((local - _turn) / _hold).clamp(0.0, 1.0);
          final tile = widget.tiles[step];
          // Past edge-on, the new face shows.
          final showNew = math.cos(math.pi * turned) <= 0;
          final star = showNew ? tile.star : tile.star - 1;
          // The note belongs to the end of a chain (the Gold, not the
          // Silver on the way).
          final showNote = showNew && step == widget.tiles.length - 1;
          final size = layout.px('upgradeTile');
          final glowPx = layout.px('upgradeGlow');
          final face = TileView(
            key: const ValueKey('upgrade-tile'),
            letter: tile.letter,
            value:
                t.rarities[tile.rarity].baseValue *
                t.stars[star].valueMultiplier,
            rarityId: t.rarities[tile.rarity].id,
            star: star,
            showSlots: false,
            size: size,
          );
          final swell = showNew && glow < 1.0
              ? 1.0 + theme.size('fuseScale') * math.sin(math.pi * glow)
              : 1.0;
          return Opacity(
            opacity: opacity,
            child: ColoredBox(
              color: theme.color('scrim'),
              child: Padding(
                padding: EdgeInsets.all(layout.px('padding')),
                child: Center(
                  // Smaller on a short screen, so all of it shows.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          Strings.upgradeHeading,
                          style: layout.textStyle(
                            'headingText',
                            theme.highlight,
                            weight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: layout.px('sectionGap')),
                        SizedBox(
                          width: size * (1 + 2 * theme.size('fuseScale')),
                          height: size * (1 + 2 * theme.size('fuseScale')),
                          child: Center(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                  theme.size('tileRadius') * size,
                                ),
                                boxShadow: showNew && glow < 1.0
                                    ? [
                                        BoxShadow(
                                          color: theme.highlight.withValues(
                                            alpha: 1.0 - glow,
                                          ),
                                          blurRadius: glowPx * glow,
                                          spreadRadius: glowPx * glow / 2,
                                        ),
                                      ]
                                    : null,
                              ),
                              // Seen from in front, a turning tile narrows to its
                              // edge and widens again.
                              child: Transform(
                                alignment: Alignment.center,
                                transform: Matrix4.diagonal3Values(
                                  swell * math.cos(math.pi * turned).abs(),
                                  swell,
                                  1.0,
                                ),
                                child: face,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: layout.px('sectionGap')),
                        Opacity(
                          opacity: showNew ? 1.0 : 0.0,
                          child: Text(
                            Strings.tileName(tile.letter, tile.star),
                            key: const ValueKey('upgrade-name'),
                            style: layout.textStyle(
                              'headingText',
                              theme.text,
                              weight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (widget.note != null)
                          Opacity(
                            opacity: showNote ? 1.0 : 0.0,
                            child: Text(
                              widget.note!,
                              key: const ValueKey('upgrade-note'),
                              style: layout.textStyle(
                                'bodyText',
                                theme.highlight,
                                weight: FontWeight.bold,
                              ),
                            ),
                          ),
                        SizedBox(height: layout.px('padding')),
                        Text(
                          Strings.tapToContinue,
                          key: const ValueKey('upgrade-continue'),
                          style: layout.textStyle('smallText', theme.textMuted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
