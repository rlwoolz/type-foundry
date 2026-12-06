import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The default picture for each item, drawn in one colour on the item tile.
///
/// This is artwork, like the shapes inside an icon font: the proportions
/// below are part of the drawing, not layout sizes. A theme can replace any
/// item's picture with an image (`images.items.<id>` in theme.json).
sealed class ItemGlyph {
  const ItemGlyph();
}

/// A Material icon, drawn at [scale] of the icon box.
class IconGlyph extends ItemGlyph {
  const IconGlyph(this.icon, {this.scale = 1.0});

  final IconData icon;
  final double scale;
}

/// A character in the game's own font, bold, at [scale] of the icon box
/// (a sign the icon font does not have, such as &).
class TextGlyph extends ItemGlyph {
  const TextGlyph(this.text, {this.scale = 1.0});

  final String text;
  final double scale;
}

/// A shape drawn in code, for pictures the icon font does not have.
class PaintedGlyph extends ItemGlyph {
  const PaintedGlyph(this.paint);

  final void Function(Canvas canvas, Size size, Color color) paint;
}

/// Picture per item id.
const Map<String, ItemGlyph> itemGlyphs = {
  'double_strike': IconGlyph(Icons.bolt),
  'lucky': PaintedGlyph(paintHorseshoe),
  'serif': IconGlyph(Icons.code),
  'arrow': IconGlyph(Icons.arrow_forward),
  'elementary': PaintedGlyph(paintApple),
  'long_tail': IconGlyph(Icons.straighten),
  'capital': IconGlyph(Icons.format_size),
  'full_stop': IconGlyph(Icons.circle, scale: 0.45),
  'twin': TextGlyph('&', scale: 0.9),
  'pair': IconGlyph(Icons.control_point_duplicate),
  'ditto': IconGlyph(Icons.format_quote),
  'bridge': PaintedGlyph(paintRivet),
  'short_hand': IconGlyph(Icons.short_text),
  'mirror': TextGlyph('æ', scale: 0.9),
  'mirror_best': IconGlyph(Icons.flip),
  'mirror_copy': IconGlyph(Icons.flip),
  'bookmark': IconGlyph(Icons.bookmark),
  'umlaut': IconGlyph(Icons.more_horiz),
  'consonance': IconGlyph(Icons.graphic_eq),
  'full_stop_coins': IconGlyph(Icons.circle, scale: 0.45),
  'gilded': IconGlyph(Icons.monetization_on),
  'spinner': IconGlyph(Icons.autorenew),
  'chameleon': IconGlyph(Icons.palette),
  'anchor': IconGlyph(Icons.anchor),
  'blotter': IconGlyph(Icons.swap_horiz),
  'magnet': PaintedGlyph(paintMagnet),
};

/// For an item with no picture of its own.
const ItemGlyph fallbackGlyph = IconGlyph(Icons.auto_awesome);

ItemGlyph glyphFor(String itemId) => itemGlyphs[itemId] ?? fallbackGlyph;

/// A horseshoe, open end up (so the luck stays in): the iron narrows
/// towards its two ends and has three nail holes on each side.
void paintHorseshoe(Canvas canvas, Size size, Color color) {
  final s = size.shortestSide;
  final left = (size.width - s) / 2, top = (size.height - s) / 2;
  double x(double f) => left + s * f;
  double y(double f) => top + s * f;

  final shoe = Path()
    ..moveTo(x(0.31), y(0.15))
    ..cubicTo(x(0.06), y(0.42), x(0.19), y(0.84), x(0.50), y(0.84))
    ..cubicTo(x(0.81), y(0.84), x(0.94), y(0.42), x(0.69), y(0.15));
  // The holes are cut out of the iron, so they show the tile under it.
  canvas.saveLayer(Offset.zero & size, Paint());
  canvas.drawPath(
      shoe,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.17
        ..isAntiAlias = true);
  final hole = Paint()
    ..blendMode = BlendMode.clear
    ..isAntiAlias = true;
  for (final metric in shoe.computeMetrics()) {
    for (final at in [0.15, 0.27, 0.39, 0.61, 0.73, 0.85]) {
      final where = metric.getTangentForOffset(metric.length * at);
      if (where != null) canvas.drawCircle(where.position, s * 0.036, hole);
    }
  }
  canvas.restore();
}

/// A rivet seen from the side: two plates that overlap, held together by
/// a rivet with a round head above and a flatter one below.
void paintRivet(Canvas canvas, Size size, Color color) {
  final s = size.shortestSide;
  final left = (size.width - s) / 2, top = (size.height - s) / 2;
  double x(double f) => left + s * f;
  double y(double f) => top + s * f;
  final fill = Paint()
    ..color = color
    ..isAntiAlias = true;
  final corner = Radius.circular(s * 0.02);

  // The upper plate reaches in from the left, the lower one from the right.
  canvas.drawRRect(
      RRect.fromLTRBR(x(0.02), y(0.37), x(0.72), y(0.49), corner), fill);
  canvas.drawRRect(
      RRect.fromLTRBR(x(0.28), y(0.59), x(0.98), y(0.71), corner), fill);
  // The shank, through both plates.
  canvas.drawRect(Rect.fromLTRB(x(0.41), y(0.48), x(0.59), y(0.60)), fill);
  // The head, a dome on the upper plate.
  canvas.drawArc(
      Rect.fromCircle(center: Offset(x(0.5), y(0.38)), radius: s * 0.26),
      math.pi, math.pi, true, fill);
  // The tail, a flatter dome under the lower plate.
  canvas.drawArc(
      Rect.fromCenter(
          center: Offset(x(0.5), y(0.70)), width: s * 0.40, height: s * 0.30),
      0, math.pi, true, fill);
}

/// An apple, as on a teacher's desk: a round body with a dip at the top
/// and the bottom, a short stem and one leaf.
void paintApple(Canvas canvas, Size size, Color color) {
  final s = size.shortestSide;
  final cx = size.width / 2;
  final top = (size.height - s) / 2;
  double y(double f) => top + s * f;
  final fill = Paint()
    ..color = color
    ..isAntiAlias = true;

  final body = Path()
    ..moveTo(cx, y(0.37))
    ..cubicTo(cx - s * 0.10, y(0.27), cx - s * 0.37, y(0.27), cx - s * 0.37,
        y(0.53))
    ..cubicTo(cx - s * 0.37, y(0.75), cx - s * 0.21, y(0.91), cx - s * 0.09,
        y(0.91))
    ..quadraticBezierTo(cx, y(0.87), cx + s * 0.09, y(0.91))
    ..cubicTo(cx + s * 0.21, y(0.91), cx + s * 0.37, y(0.75), cx + s * 0.37,
        y(0.53))
    ..cubicTo(cx + s * 0.37, y(0.27), cx + s * 0.10, y(0.27), cx, y(0.37))
    ..close();
  canvas.drawPath(body, fill);

  final stem = Path()
    ..moveTo(cx, y(0.38))
    ..quadraticBezierTo(cx - s * 0.01, y(0.24), cx - s * 0.06, y(0.14));
  canvas.drawPath(
      stem,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.06
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true);

  final leaf = Path()
    ..moveTo(cx + s * 0.04, y(0.27))
    ..quadraticBezierTo(cx + s * 0.08, y(0.10), cx + s * 0.30, y(0.10))
    ..quadraticBezierTo(cx + s * 0.26, y(0.28), cx + s * 0.04, y(0.27))
    ..close();
  canvas.drawPath(leaf, fill);
}

/// A horseshoe magnet, open end up, with its two poles marked off.
void paintMagnet(Canvas canvas, Size size, Color color) {
  final s = size.shortestSide;
  final cx = size.width / 2;
  final top = size.height * 0.17;
  final radius = s * 0.21;
  final thick = s * 0.17;
  final bendY = size.height * 0.56;
  final poleEnd = top + s * 0.13;
  final poleGap = s * 0.04;

  final body = Path()
    ..moveTo(cx - radius, poleEnd + poleGap)
    ..lineTo(cx - radius, bendY)
    ..arcToPoint(Offset(cx + radius, bendY),
        radius: Radius.circular(radius), clockwise: false)
    ..lineTo(cx + radius, poleEnd + poleGap);
  canvas.drawPath(
      body,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = thick
        ..isAntiAlias = true);

  final pole = Paint()..color = color;
  for (final x in [cx - radius, cx + radius]) {
    canvas.drawRect(
        Rect.fromLTRB(x - thick / 2, top, x + thick / 2, poleEnd), pole);
  }
}
