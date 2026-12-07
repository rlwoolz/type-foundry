import 'package:material_ui/material_ui.dart';

import '../../engine/game_state.dart';
import '../game_assets.dart';
import '../game_controller.dart';
import '../save_store.dart';
import '../settings.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/motion.dart';
import '../widgets/tile_view.dart';
import '../widgets/table_background.dart';
import 'game_screen.dart';
import 'how_to_play_screen.dart';
import 'new_game_screen.dart';
import 'settings_screen.dart';

/// Title menu: Continue (when a game is saved), New game, How to play,
/// Settings.
class TitleScreen extends StatefulWidget {
  const TitleScreen({
    super.key,
    required this.assets,
    required this.store,
    required this.routes,
  });

  final GameAssets assets;
  final SaveStore store;

  /// Says when the title is back in view (see [RouteAware.didPopNext]).
  final RouteObserver<ModalRoute<void>> routes;

  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends State<TitleScreen> with RouteAware {
  GameState? _saved;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of<void>(context);
    if (route != null) widget.routes.subscribe(this, route);
  }

  @override
  void dispose() {
    widget.routes.unsubscribe(this);
    super.dispose();
  }

  /// Back in view, from whatever screen was on top (a game started from
  /// New game replaces that screen, so only this catches its end): look
  /// for a saved game again, as it may have moved on, ended or begun.
  @override
  void didPopNext() => _refresh();

  Future<void> _refresh() async {
    final saved = await widget.store.loadGame();
    if (!mounted) return;
    setState(() {
      _saved = saved;
      _loading = false;
    });
  }

  void _open(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  void _continue() {
    final controller = GameController(
      assets: widget.assets,
      store: widget.store,
      state: _saved!,
      resumed: true,
      sounds: AppScope.soundsOf(context),
    );
    _open(GameScreen(controller: controller));
  }

  void _newGame() => _open(NewGameScreen(
        assets: widget.assets,
        store: widget.store,
        hasSavedGame: _saved != null,
      ));

  /// Starts the tutorial in place of the How to play screen, so leaving it
  /// comes back here.
  Future<void> _tutorial() async {
    final tutorial = widget.assets.tutorial;
    if (tutorial == null) return;
    final names = await widget.store.loadNames();
    if (!mounted) return;
    final saved = names == null || names.isEmpty ? '' : names.first.trim();
    final me = saved.isEmpty ? Strings.defaultNames.first : saved;
    final controller = GameController.tutorial(
      assets: widget.assets,
      store: widget.store,
      script: tutorial.script,
      names: [me, NewGameScreen.computerName([me])],
      sounds: AppScope.soundsOf(context),
    );
    await Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => GameScreen(
            controller: controller,
            tutorial: tutorial,
            hasSavedGame: _saved != null)));
  }

  void _howToPlay() => _open(HowToPlayScreen(
      tuning: widget.assets.tuning,
      items: widget.assets.items,
      onTutorial: widget.assets.tutorial == null ? null : _tutorial));

  void _settings() => _open(SettingsScreen(assets: widget.assets));

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final tuning = widget.assets.tuning;
    final tileSize = layout.px('titleTile');
    final buttonWidth = layout.px('menuButtonWidth');
    final gap = SizedBox(height: layout.px('padding'));

    // The title spelled in tiles, each with its real letter value, dropped
    // onto the table one after another. Some are starting tiles, for variety.
    final words = Strings.gameTitle.toUpperCase().split(' ');
    var dealt = 0;
    Widget titleWord(String w) => TileRow(
          size: tileSize,
          children: [
            for (final ch in w.split(''))
              Appear(
                entrance: Entrance.drop,
                order: dealt++,
                child: _titleTile(
                    ch,
                    Strings.titleStarterLetters.contains(ch)
                        ? -1
                        : tuning.rarityIndexOf(ch),
                    tileSize),
              ),
          ],
        );

    return Scaffold(
      backgroundColor: theme.table,
      body: TableBackground(child: ForgeGlow(child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                alignment: WrapAlignment.center,
                spacing: tileSize,
                runSpacing: layout.px('tileGap'),
                children: [for (final w in words) titleWord(w)],
              ),
              gap,
              Text(Strings.tagline,
                  style: layout.textStyle('bodyText', theme.textMuted)),
              SizedBox(height: layout.px('sectionGap') * 2),
              if (_loading)
                SizedBox(height: layout.px('buttonHeight'))
              else ...[
                if (_saved != null) ...[
                  GameButton(
                    label: Strings.continueGame,
                    onPressed: _continue,
                    width: buttonWidth,
                  ),
                  gap,
                ],
                GameButton(
                  label: Strings.newGame,
                  onPressed: _newGame,
                  width: buttonWidth,
                  kind: _saved != null
                      ? GameButtonKind.secondary
                      : GameButtonKind.primary,
                ),
                gap,
                GameButton(
                  label: Strings.howToPlay,
                  onPressed: _howToPlay,
                  width: buttonWidth,
                  kind: GameButtonKind.secondary,
                ),
                gap,
                GameButton(
                  label: Strings.settings,
                  onPressed: _settings,
                  width: buttonWidth,
                  kind: GameButtonKind.secondary,
                ),
              ],
            ],
          ),
        ),
      ))),
    );
  }

  /// A title tile: a starting tile if [rarity] is below 0.
  Widget _titleTile(String letter, int rarity, double size) {
    final tuning = widget.assets.tuning;
    if (rarity < 0) {
      return TileView(letter: letter, value: tuning.starterValue, size: size);
    }
    final r = tuning.rarities[rarity];
    return TileView(letter: letter, value: r.baseValue, rarityId: r.id, size: size);
  }
}
