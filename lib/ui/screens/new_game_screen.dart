import 'dart:math' show Random;

import 'package:material_ui/material_ui.dart';

import '../game_assets.dart';
import '../game_controller.dart';
import '../save_store.dart';
import '../settings.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../widgets/game_button.dart';
import 'game_screen.dart';

/// Choose the opponent (another person on this device, or the computer at a
/// chosen difficulty), enter names, then start. Everything is remembered
/// from last time.
class NewGameScreen extends StatefulWidget {
  const NewGameScreen({
    super.key,
    required this.assets,
    required this.store,
    required this.hasSavedGame,
  });

  final GameAssets assets;
  final SaveStore store;
  final bool hasSavedGame;

  /// "AI " and a random name that is not the person's.
  static String computerName(String person) {
    String key(String s) => s.trim().toLowerCase();
    final options = [
      for (final n in Strings.aiNames)
        if (key(n) != key(person) && key(Strings.aiName(n)) != key(person)) n,
    ];
    return Strings.aiName(options[Random().nextInt(options.length)]);
  }

  @override
  State<NewGameScreen> createState() => _NewGameScreenState();
}

class _NewGameScreenState extends State<NewGameScreen> {
  final _fields = [
    for (final n in Strings.defaultNames) TextEditingController(text: n),
  ];
  bool _vsComputer = false;
  late int _level = widget.assets.bots.defaultLevel;

  int get _levels => widget.assets.bots.levels.length;

  @override
  void initState() {
    super.initState();
    widget.store.loadNames().then((names) {
      if (!mounted || names == null) return;
      for (var i = 0; i < _fields.length && i < names.length; i++) {
        _fields[i].text = names[i];
      }
    });
    widget.store.loadOpponent().then((saved) {
      final (vs, level) = saved;
      if (!mounted) return;
      setState(() {
        _vsComputer = (vs ?? false) && _levels > 0;
        if (level != null && level >= 1 && level <= _levels) _level = level;
      });
    });
  }

  @override
  void dispose() {
    for (final f in _fields) {
      f.dispose();
    }
    super.dispose();
  }

  Future<void> _start() async {
    final names = [
      for (var i = 0; i < _fields.length; i++)
        _fields[i].text.trim().isEmpty
            ? Strings.defaultNames[i]
            : _fields[i].text.trim(),
    ];
    await widget.store.saveNames(names);
    await widget.store.saveOpponent(vsComputer: _vsComputer, level: _level);
    if (!mounted) return;
    final controller = GameController.newGame(
      assets: widget.assets,
      store: widget.store,
      names: _vsComputer
          ? [names.first, NewGameScreen.computerName(names.first)]
          : names,
      botLevels: _vsComputer ? [null, _level] : const [],
      sounds: AppScope.soundsOf(context),
    );
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => GameScreen(controller: controller)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final gap = SizedBox(height: layout.px('padding'));
    final sectionGap = SizedBox(height: layout.px('sectionGap'));
    final fieldWidth = layout.px('textFieldWidth');

    Widget label(String text) => SizedBox(
          width: fieldWidth,
          child: Text(text,
              style: layout.textStyle('smallText', theme.textMuted)),
        );

    Widget nameField(int i) => SizedBox(
          width: fieldWidth,
          child: TextField(
            key: ValueKey('name-$i'),
            controller: _fields[i],
            textCapitalization: TextCapitalization.words,
            style: layout.textStyle('bodyText', theme.text),
            cursorColor: theme.highlight,
            decoration: InputDecoration(
              filled: true,
              fillColor: theme.panel,
              // The box is sized in tile units like everything else (the
              // toolkit's own padding is in fixed pixels: too tight on a
              // large screen, too roomy on a phone).
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                  horizontal: layout.px('textFieldPadX'),
                  vertical: layout.px('textFieldPadY')),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(layout.px('buttonRadius')),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        );

    GameButtonKind kind(bool on) =>
        on ? GameButtonKind.primary : GameButtonKind.secondary;

    return Scaffold(
      backgroundColor: theme.table,
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(Strings.newGameHeading,
                  style: layout.textStyle('headingText', theme.text,
                      weight: FontWeight.bold)),
              gap,
              if (_levels > 0) ...[
                ButtonRow(children: [
                  GameButton(
                    key: const ValueKey('opponent-person'),
                    label: Strings.twoPlayers,
                    kind: kind(!_vsComputer),
                    onPressed: () => setState(() => _vsComputer = false),
                  ),
                  GameButton(
                    key: const ValueKey('opponent-computer'),
                    label: Strings.vsComputer,
                    kind: kind(_vsComputer),
                    onPressed: () => setState(() => _vsComputer = true),
                  ),
                ]),
                sectionGap,
              ],
              if (_vsComputer) ...[
                label(Strings.yourName),
                nameField(0),
                sectionGap,
                Text(Strings.difficulty,
                    style: layout.textStyle('smallText', theme.textMuted)),
                gap,
                ButtonRow(children: [
                  for (var l = 1; l <= _levels; l++)
                    GameButton(
                      key: ValueKey('level-$l'),
                      label: '$l',
                      width: layout.px('levelButton'),
                      kind: kind(l == _level),
                      onPressed: () => setState(() => _level = l),
                    ),
                ]),
                gap,
                // No wider than the game's text column, so a long note
                // wraps instead of running from edge to edge.
                ConstrainedBox(
                  constraints:
                      BoxConstraints(maxWidth: layout.px('contentWidth')),
                  child: Text(Strings.botLevel(_level),
                      textAlign: TextAlign.center,
                      style: layout.textStyle('bodyText', theme.text)),
                ),
                gap,
              ] else
                for (var i = 0; i < _fields.length; i++) ...[
                  label('${Strings.playerLabel} ${i + 1}'),
                  nameField(i),
                  gap,
                ],
              if (widget.hasSavedGame) ...[
                Text(Strings.replaceSavedGame,
                    style: layout.textStyle('smallText', theme.textMuted)),
                gap,
              ],
              ButtonRow(children: [
                GameButton(
                  label: Strings.back,
                  onPressed: () => Navigator.of(context).pop(),
                  kind: GameButtonKind.secondary,
                ),
                GameButton(label: Strings.start, onPressed: _start),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
