import 'package:material_ui/material_ui.dart';

/// Everything about how the game looks, loaded from
/// `assets/themes/<name>/theme.json`. Widgets read colours, sizes and
/// durations from here; they never hard-code them.
///
/// Sizes are multiples of the layout unit (one tile width), see GameLayout.
@immutable
class GameTheme extends ThemeExtension<GameTheme> {
  const GameTheme({
    required this.id,
    required this.name,
    required this.basePath,
    required this.colors,
    required this.rarityColors,
    required this.starBorders,
    required this.starBorderWidths,
    required this.starFaces,
    required this.starPips,
    required this.fontFamily,
    this.displayFontFamily,
    this.displayText = const {},
    required this.tilesAcross,
    required this.rowsDown,
    required this.sizes,
    required this.durationsMs,
    required this.images,
    required this.sounds,
  });

  /// Folder name, e.g. `plain`; what Settings stores.
  final String id;

  /// Display name, from theme.json.
  final String name;

  /// Asset folder of this theme, e.g. `assets/themes/plain/`.
  final String basePath;

  final Map<String, Color> colors;
  final Map<String, Color> rarityColors;
  final List<Color> starBorders;

  /// Tile border width per star, in tile sizes (falls back to `tileBorder`).
  final List<double> starBorderWidths;

  /// Tile face per star, as the colours of a top-left to bottom-right
  /// gradient (one colour = flat). Null for a star whose tiles keep their
  /// rarity colour.
  final List<List<Color>?> starFaces;

  /// Colour of the star pips per star (falls back to the star's border).
  final List<Color> starPips;
  /// The font of running text, buttons and labels: a family declared in
  /// pubspec.yaml (null: the device's own font).
  final String? fontFamily;

  /// A second font for the text sizes named in [displayText] (tile letters,
  /// titles); null: the same font as everything else.
  final String? displayFontFamily;

  /// The theme size keys whose text is drawn in [displayFontFamily].
  final Set<String> displayText;

  /// The font for text of the theme size [sizeKey].
  String? fontFor(String sizeKey) => displayText.contains(sizeKey)
      ? (displayFontFamily ?? fontFamily)
      : fontFamily;

  /// Tells a font that holds every weight in one file (a variable font)
  /// which weight to draw. A font with one file for each weight ignores
  /// it.
  static List<FontVariation> weightAxis(FontWeight? weight) =>
      [FontVariation.weight((weight ?? FontWeight.normal).value.toDouble())];
  final double tilesAcross;
  final double rowsDown;
  final Map<String, double> sizes;
  final Map<String, int> durationsMs;
  final Map<String, dynamic> images;
  final Map<String, dynamic> sounds;

  // ------------------------------------------------------------- accessors

  Color color(String key) {
    final c = colors[key];
    if (c == null) throw ArgumentError('theme.json: missing colour "$key"');
    return c;
  }

  Color get table => color('table');
  Color get panel => color('panel');
  Color get text => color('text');
  Color get textMuted => color('textMuted');
  Color get highlight => color('highlight');
  Color get danger => color('danger');
  Color get hp => color('hp');
  Color get button => color('button');
  Color get buttonText => color('buttonText');
  Color get tileText => color('tileText');
  Color get starterTile => color('starterTile');

  /// Fill colour for a shop tile of [rarityId], or the starter colour if null.
  Color tileFill(String? rarityId) =>
      rarityId == null ? starterTile : (rarityColors[rarityId] ?? starterTile);

  /// Border colour for a star index (0 = first star).
  Color starBorder(int star) =>
      starBorders[star.clamp(0, starBorders.length - 1)];

  /// The face of a bought tile at a star index (Silver and Gold look like
  /// metal), or null if tiles of that star show their rarity colour.
  List<Color>? starFace(int star) =>
      star >= 0 && star < starFaces.length ? starFaces[star] : null;

  /// Colour of the star pips for a star index.
  Color starPip(int star) => starPips.isEmpty
      ? starBorder(star)
      : starPips[star.clamp(0, starPips.length - 1)];

  /// Border width for a star index, as a fraction of the tile size.
  double starBorderWidth(int star) => starBorderWidths.isEmpty
      ? size('tileBorder')
      : starBorderWidths[star.clamp(0, starBorderWidths.length - 1)];

  /// [c] made lighter (an [amount] above 0 mixes in white) or darker (below
  /// 0, black): how the theme derives the lit top of a face, its shaded
  /// bottom and its lower edge from one colour.
  static Color shade(Color c, double amount) => amount >= 0
      ? Color.lerp(c, const Color(0xFFFFFFFF), amount)!
      : Color.lerp(c, const Color(0xFF000000), -amount)!;

  /// A face lit from above: [c] from its `<key>Top` shade down to its
  /// `<key>Bottom` shade (theme sizes).
  LinearGradient face(Color c, String key) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [shade(c, size('${key}Top')), shade(c, size('${key}Bottom'))],
      );

  /// A size in layout units (multiply by GameLayout.unit for pixels).
  double size(String key) {
    final s = sizes[key];
    if (s == null) throw ArgumentError('theme.json: missing size "$key"');
    return s;
  }

  Duration duration(String key) =>
      Duration(milliseconds: durationsMs[key] ?? 0);

  /// The key a value that grows with a level (1, 2, 3, …) is stored under
  /// in [map]: `<key><level>`, or that of the highest level below it the
  /// theme gives; level 1 is [key] itself.
  static String _levelKey(Map<String, Object> map, String key, int level) {
    for (var l = level; l > 1; l--) {
      if (map.containsKey('$key$l')) return '$key$l';
    }
    return key;
  }

  /// [size] for a [level] (see [_levelKey]): `bigWinForce`, `bigWinForce2`…
  double levelSize(String key, int level) => size(_levelKey(sizes, key, level));

  /// [duration] for a [level] (see [_levelKey]).
  Duration levelDuration(String key, int level) =>
      duration(_levelKey(durationsMs, key, level));

  /// Full asset path for an optional image, or null if the theme has none.
  String? imagePath(String key, {int? index}) {
    dynamic v = images[key];
    if (index != null && v is List) {
      v = index < v.length ? v[index] : null;
    }
    return v is String ? '$basePath$v' : null;
  }

  /// Full asset path of the theme's picture for an item, or null to use the
  /// default drawing.
  String? itemImagePath(String itemId) {
    final items = images['items'];
    final v = items is Map ? items[itemId] : null;
    return v is String ? '$basePath$v' : null;
  }

  /// Full asset path of the theme's own sound for an effect (the key is the
  /// effect's name), or null to use the default in assets/sounds.
  String? soundPath(String key) {
    final v = sounds[key];
    return v is String ? '$basePath$v' : null;
  }

  // ---------------------------------------------------------------- loading

  factory GameTheme.fromJson(Map<String, dynamic> j, {required String basePath}) {
    Map<String, dynamic> m(dynamic v) =>
        v == null ? <String, dynamic>{} : Map<String, dynamic>.from(v as Map);

    final rawColors = m(j['colors']);
    final colors = <String, Color>{};
    rawColors.forEach((k, v) {
      if (v is String) colors[k] = parseHexColor(v);
    });
    final layout = m(j['layout']);

    return GameTheme(
      id: basePath.split('/').lastWhere((s) => s.isNotEmpty),
      name: (j['name'] ?? 'Unnamed') as String,
      basePath: basePath,
      colors: colors,
      rarityColors: m(rawColors['rarity'])
          .map((k, v) => MapEntry(k, parseHexColor(v as String))),
      starBorders: ((rawColors['starBorder'] ?? const []) as List)
          .map((e) => parseHexColor(e as String))
          .toList(),
      starBorderWidths: ((j['starBorderWidths'] ?? const []) as List)
          .map((e) => (e as num).toDouble())
          .toList(),
      starFaces: [
        for (final face in (rawColors['starFace'] ?? const []) as List)
          face == null
              ? null
              : [for (final c in face as List) parseHexColor(c as String)],
      ],
      starPips: ((rawColors['starPip'] ?? const []) as List)
          .map((e) => parseHexColor(e as String))
          .toList(),
      fontFamily: j['fontFamily'] as String?,
      displayFontFamily: j['displayFontFamily'] as String?,
      displayText: {
        for (final k in (j['displayText'] ?? const []) as List) k as String
      },
      tilesAcross: (layout['tilesAcross'] as num).toDouble(),
      rowsDown: (layout['rowsDown'] as num).toDouble(),
      sizes: m(j['sizes']).map((k, v) => MapEntry(k, (v as num).toDouble())),
      durationsMs: m(j['durationsMs']).map((k, v) => MapEntry(k, (v as num).toInt())),
      images: m(j['images']),
      sounds: m(j['sounds']),
    );
  }

  /// Accepts "#RRGGBB" or "#AARRGGBB".
  static Color parseHexColor(String hex) {
    var h = hex.replaceFirst('#', '');
    if (h.length == 6) h = 'FF$h';
    if (h.length != 8) throw FormatException('Bad colour "$hex"');
    return Color(int.parse(h, radix: 16));
  }

  // ------------------------------------------------------- ThemeExtension

  @override
  GameTheme copyWith() => this;

  @override
  GameTheme lerp(GameTheme? other, double t) =>
      (other == null || t < 0.5) ? this : other;
}

extension GameThemeContext on BuildContext {
  GameTheme get gameTheme => Theme.of(this).extension<GameTheme>()!;
}
