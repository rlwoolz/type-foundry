import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'ui/game_assets.dart';
import 'ui/item_book.dart';
import 'ui/save_store.dart';
import 'ui/screens/title_screen.dart';
import 'ui/settings.dart';
import 'ui/sound/sound_board.dart';
import 'ui/sound/sounds.dart';
import 'ui/strings.dart';
import 'ui/theme/game_theme.dart';
import 'ui/tutorial/tutorial_layer.dart';
import 'ui/widgets/orientation_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Landscape only. Has no effect on the web; OrientationGate covers that.
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  final assets = await GameAssets.load();
  final store = SaveStore();
  final settings = await Settings.load(store,
      defaultTheme: assets.theme.id,
      themes: assets.themes.keys,
      timer: assets.turnTimer);
  final sounds = SoundBoard(assets.sounds, isOn: () => settings.soundOn);
  runApp(ForgewordApp(
      assets: assets, store: store, settings: settings, sounds: sounds));
}

class ForgewordApp extends StatefulWidget {
  const ForgewordApp({
    super.key,
    required this.assets,
    required this.store,
    this.settings,
    this.sounds = Sounds.silent,
  });

  final GameAssets assets;
  final SaveStore store;

  /// Null: start from the defaults (widget tests).
  final Settings? settings;
  final Sounds sounds;

  @override
  State<ForgewordApp> createState() => _ForgewordAppState();
}

class _ForgewordAppState extends State<ForgewordApp> {
  late final Settings _settings = widget.settings ??
      Settings(
          store: widget.store,
          theme: widget.assets.theme.id,
          turnTimer: widget.assets.turnTimer.defaultSeconds);
  String? _soundsFor;

  /// Tells the title screen when it is back in view, so it can look for a
  /// saved game again.
  final _routes = RouteObserver<ModalRoute<void>>();

  GameTheme get _theme => widget.assets.themeFor(_settings.theme);

  @override
  void initState() {
    super.initState();
    _settings.addListener(_themeSounds);
    _themeSounds();
  }

  @override
  void dispose() {
    _settings.removeListener(_themeSounds);
    if (widget.settings == null) _settings.dispose();
    super.dispose();
  }

  /// A theme may bring its own sounds for some effects.
  void _themeSounds() {
    final theme = _theme;
    if (theme.id == _soundsFor) return;
    _soundsFor = theme.id;
    widget.sounds.useOverrides({
      for (final s in Sfx.values)
        if (theme.soundPath(s.name) case final String path) s: path,
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _settings,
      builder: (context, _) {
        final theme = _theme;
        return MaterialApp(
          title: Strings.gameTitle,
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            fontFamily: theme.fontFamily,
            scaffoldBackgroundColor: theme.table,
            colorScheme: ColorScheme.fromSeed(
              seedColor: theme.highlight,
              brightness: Brightness.dark,
            ),
            extensions: [theme],
          ),
          builder: (context, child) => AppScope(
            settings: _settings,
            sounds: widget.sounds,
            child: ItemBook(
              items: widget.assets.itemBook,
              tuning: widget.assets.tuning,
              // Browsers allow sound only from a tap: ready it on each tap.
              child: Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: (_) => widget.sounds.unlock(),
                // Item cards (`PeekTouch`) go in this overlay, above the
                // tutorial's dimming, so they can always be read.
                child: OrientationGate(
                    child: Overlay.wrap(child: TutorialLayer(child: child!))),
              ),
            ),
          ),
          navigatorObservers: [_routes],
          home: TitleScreen(
              assets: widget.assets, store: widget.store, routes: _routes),
        );
      },
    );
  }
}
