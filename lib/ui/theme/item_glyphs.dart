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

/// A Material icon and its mirror image side by side, each at [scale] of
/// the icon box (a left and a right hand). Above half the box the two
/// boxes overlap in the middle, where an icon has empty space of its own.
class MirroredPairGlyph extends ItemGlyph {
  const MirroredPairGlyph(this.icon, {this.scale = 0.5});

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
  'lucky': PaintedGlyph(paintClover),
  'serif': IconGlyph(Icons.code),
  'arrow': IconGlyph(Icons.arrow_forward),
  'long_tail': IconGlyph(Icons.straighten),
  'capital': IconGlyph(Icons.format_size),
  'full_stop': IconGlyph(Icons.circle, scale: 0.45),
  'twin': TextGlyph('&', scale: 0.9),
  'pair': IconGlyph(Icons.control_point_duplicate),
  'ditto': IconGlyph(Icons.format_quote),
  'bridge': IconGlyph(Icons.join_inner),
  'short_hand': IconGlyph(Icons.short_text),
  'mirror': MirroredPairGlyph(Icons.back_hand, scale: 0.6),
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

/// A four-leaf clover: four heart-shaped leaves and a curved stem.
void paintClover(Canvas canvas, Size size, Color color) {
  final s = size.shortestSide;
  final paint = Paint()
    ..color = color
    ..isAntiAlias = true;
  final centre = Offset(size.width / 2, size.height * 0.46);

  // Stem first, so the leaves cover its top end.
  final stem = Path()
    ..moveTo(centre.dx, centre.dy)
    ..quadraticBezierTo(centre.dx, centre.dy + s * 0.3,
        centre.dx + s * 0.16, centre.dy + s * 0.44);
  canvas.drawPath(
      stem,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.07
        ..strokeCap = StrokeCap.round);

  // One leaf points up from the centre; the others are turned copies.
  // Leaves are narrow enough to leave a gap between neighbours.
  final lobe = s * 0.078;
  final reach = s * 0.24;
  for (var i = 0; i < 4; i++) {
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.rotate(math.pi / 4 + i * math.pi / 2);
    canvas.drawCircle(Offset(-lobe, -reach), lobe * 1.05, paint);
    canvas.drawCircle(Offset(lobe, -reach), lobe * 1.05, paint);
    canvas.drawPath(
        Path()
          ..moveTo(0, -s * 0.02)
          ..lineTo(-lobe * 2, -reach + lobe * 0.3)
          ..lineTo(lobe * 2, -reach + lobe * 0.3)
          ..close(),
        paint);
    canvas.restore();
  }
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
