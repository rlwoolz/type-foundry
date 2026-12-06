import 'package:material_ui/material_ui.dart';

import '../../engine/tile.dart';
import '../game_assets.dart';
import '../settings.dart';
import '../sound/sounds.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/scroll_area.dart';
import '../widgets/tile_view.dart';
import '../widgets/table_background.dart';

/// Pick the look (each theme shown as a little sample of itself), turn
/// sound on or off, and set the turn timer. Changes apply at once and are
/// saved on the device. The screen scrolls when it does not fit.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.assets});

  final GameAssets assets;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final settings = scope.settings;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final layout = GameLayout.of(context);
        final theme = context.gameTheme;
        final gap = SizedBox(height: layout.px('padding'));
        final sectionGap = SizedBox(height: layout.px('sectionGap'));
        TextStyle label() =>
            layout.textStyle('bodyText', theme.textMuted, weight: FontWeight.bold);

        void sound(bool on) {
          settings.soundOn = on;
          scope.sounds.play(Sfx.tilePick);
        }

        // Fills the screen so the wheel and a drag work anywhere on it;
        // short content sits in the middle.
        Widget scrolling(ScrollController controller, Widget content) =>
            LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                controller: controller,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                      minWidth: box.maxWidth, minHeight: box.maxHeight),
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                          vertical: layout.px('sectionGap')),
                      child: content,
                    ),
                  ),
                ),
              ),
            );

        return Scaffold(
          backgroundColor: theme.table,
          body: TableBackground(child: SafeArea(
            child: ScrollArea(
              builder: (context, controller) => scrolling(
                controller,
                Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(Strings.settingsHeading,
                      style: layout.textStyle('headingText', theme.text,
                          weight: FontWeight.bold)),
                  sectionGap,
                  Text(Strings.lookLabel, style: label()),
                  gap,
                  Wrap(
                    spacing: layout.px('sectionGap'),
                    runSpacing: layout.px('sectionGap'),
                    alignment: WrapAlignment.center,
                    children: [
                      for (final t in assets.themes.values)
                        _ThemeCard(
                          key: ValueKey('theme-${t.id}'),
                          preview: t,
                          assets: assets,
                          selected: settings.theme == t.id,
                          onTap: () {
                            settings.theme = t.id;
                            scope.sounds.play(Sfx.tilePick);
                          },
                        ),
                    ],
                  ),
                  sectionGap,
                  Text(Strings.soundLabel, style: label()),
                  gap,
                  ButtonRow(children: [
                    GameButton(
                      key: const ValueKey('sound-on'),
                      label: Strings.soundOn,
                      kind: settings.soundOn
                          ? GameButtonKind.primary
                          : GameButtonKind.secondary,
                      onPressed: () => sound(true),
                    ),
                    GameButton(
                      key: const ValueKey('sound-off'),
                      label: Strings.soundOff,
                      kind: settings.soundOn
                          ? GameButtonKind.secondary
                          : GameButtonKind.primary,
                      onPressed: () => sound(false),
                    ),
                  ]),
                  sectionGap,
                  Text(Strings.turnTimerLabel, style: label()),
                  gap,
                  Wrap(
                    spacing: layout.px('padding'),
                    runSpacing: layout.px('padding'),
                    alignment: WrapAlignment.center,
                    children: [
                      for (final s in assets.turnTimer.optionsSeconds)
                        GameButton(
                          key: ValueKey('timer-$s'),
                          label: Strings.turnTimerOption(s),
                          kind: settings.turnTimer == s
                              ? GameButtonKind.primary
                              : GameButtonKind.secondary,
                          onPressed: () {
                            settings.turnTimer = s;
                            scope.sounds.play(Sfx.tilePick);
                          },
                        ),
                    ],
                  ),
                  gap,
                  SizedBox(
                    width: layout.px('contentWidth'),
                    child: Text(Strings.turnTimerNote,
                        textAlign: TextAlign.center,
                        style:
                            layout.textStyle('smallText', theme.textMuted)),
                  ),
                  sectionGap,
                  Text(Strings.settingsNote,
                      style: layout.textStyle('smallText', theme.textMuted)),
                  sectionGap,
                  GameButton(
                    label: Strings.back,
                    kind: GameButtonKind.secondary,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
                ),
              ),
            ),
          )),
        );
      },
    );
  }
}

/// A theme drawn in itself: its table colour, a few tiles and its name.
class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    super.key,
    required this.preview,
    required this.assets,
    required this.selected,
    required this.onTap,
  });

  final GameTheme preview;
  final GameAssets assets;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // The frame uses the current theme, so "selected" looks the same on
    // every card.
    final current = context.gameTheme;
    final outer = GameLayout.of(context);
    final t = assets.tuning;
    var id = 0;
    Tile sample(String letter, int star) => Tile(
        id: id++,
        letter: letter,
        kind: TileKind.shop,
        rarity: t.rarityIndexOf(letter),
        star: star);
    final tiles = [
      Tile(id: id++, letter: t.starters.first, kind: TileKind.starter),
      sample(t.rarities.first.letters[0], 0),
      sample(t.rarities[t.rarities.length ~/ 2].letters[0], 1),
      sample(t.rarities.last.letters[0], 2),
    ];

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(outer.px('panelRadius')),
          border: Border.all(
            color: selected ? current.highlight : current.color('slot'),
            width: outer.px(selected ? 'themeCardBorderSelected' : 'themeCardBorder'),
          ),
        ),
        child: Theme(
          data: Theme.of(context).copyWith(extensions: [preview]),
          child: Builder(builder: (context) {
            final layout = GameLayout.of(context);
            final theme = context.gameTheme;
            final size = layout.px('themeCardTile');
            return Container(
              width: layout.px('themeCard'),
              padding: EdgeInsets.all(layout.px('padding')),
              decoration: BoxDecoration(
                color: theme.table,
                borderRadius: BorderRadius.circular(layout.px('panelRadius')),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TileRow(size: size, children: [
                    for (final x in tiles)
                      TileView.forTile(x, t, size: size, showSlots: false),
                  ]),
                  SizedBox(height: layout.px('padding')),
                  Text(preview.name,
                      style: layout.textStyle(
                          'bodyText', selected ? theme.highlight : theme.text,
                          weight: FontWeight.bold)),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}
