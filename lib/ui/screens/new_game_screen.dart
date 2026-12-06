import 'dart:math' show Random;

import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:material_ui/material_ui.dart';

import '../game_assets.dart';
import '../game_controller.dart';
import '../save_store.dart';
import '../settings.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/table_background.dart';
import 'game_screen.dart';

/// Choose how many play (two or three) and how many of them the computer
/// plays (none, or all but one, at a chosen difficulty), enter the people's
/// names, then start. Everything is remembered from last time.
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

  /// "Bot " and a random name that is none of the [people]'s.
  static String computerName(List<String> people) =>
      computerNames(people, 1).single;

  /// [count] such names, all different.
  static List<String> computerNames(List<String> people, int count) {
    String key(String s) => s.trim().toLowerCase();
    final taken = {for (final p in people) key(p)};
    final options = [
      for (final n in Strings.aiNames)
        if (!taken.contains(key(n)) && !taken.contains(key(Strings.aiName(n))))
          n,
    ]..shuffle(Random());
    return [for (final n in options.take(count)) Strings.aiName(n)];
  }

  @override
  State<NewGameScreen> createState() => _NewGameScreenState();
}

class _NewGameScreenState extends State<NewGameScreen> {
  final _fields = [
    for (final n in Strings.defaultNames) TextEditingController(text: n),
  ];

  /// The fewest players a game has.
  static const _fewest = 2;

  /// How many play, the computer's players included.
  int _players = _fewest;

  /// How many of them the computer plays: at least one is a person.
  int _computers = 0;
  late int _level = widget.assets.bots.defaultLevel;

  int get _levels => widget.assets.bots.levels.length;

  /// The most players: what the rules allow and the name boxes there are.
  int get _most {
    final rules = widget.assets.tuning.maxPlayers;
    return rules < _fields.length ? rules : _fields.length;
  }

  /// How many people play: everyone but the computer's players.
  int get _people => _players - _computers;

  /// The most players the computer can play.
  int get _mostComputers => _levels > 0 ? _players - 1 : 0;

  void _set({int? players, int? computers}) => setState(() {
        _players = players ?? _players;
        final c = computers ?? _computers;
        _computers = c > _mostComputers ? _mostComputers : c;
      });

  @override
  void initState() {
    super.initState();
    widget.store.loadNames().then((names) {
      if (!mounted || names == null) return;
      for (var i = 0; i < _fields.length && i < names.length; i++) {
        _fields[i].text = _fit(names[i]);
      }
    });
    // The level first, then how many play, then how many of them the
    // computer plays (a save from before two computer players says only
    // whether it played).
    () async {
      final (vs, level) = await widget.store.loadOpponent();
      final players = await widget.store.loadPlayers();
      final computers = await widget.store.loadComputers();
      if (!mounted) return;
      if (level != null && level >= 1 && level <= _levels) _level = level;
      _set(
        players: players != null && players >= _fewest && players <= _most
            ? players
            : null,
        computers: computers ?? ((vs ?? false) ? 1 : 0),
      );
    }();
  }

  @override
  void dispose() {
    for (final f in _fields) {
      f.dispose();
    }
    super.dispose();
  }

  /// The most characters a name can have (0 = no limit).
  int get _maxName => widget.assets.maxNameLength;

  /// [name] cut to the longest a name can be (a name saved before there
  /// was a limit).
  String _fit(String name) =>
      _maxName > 0 ? name.characters.take(_maxName).toString() : name;

  Future<void> _start() async {
    final names = [
      for (var i = 0; i < _fields.length; i++)
        _fields[i].text.trim().isEmpty
            ? Strings.defaultNames[i]
            : _fit(_fields[i].text.trim()),
    ];
    await widget.store.saveNames(names);
    await widget.store.saveOpponent(vsComputer: _computers > 0, level: _level);
    await widget.store.savePlayers(_players);
    await widget.store.saveComputers(_computers);
    if (!mounted) return;
    final people = names.take(_people).toList();
    final controller = GameController.newGame(
      assets: widget.assets,
      store: widget.store,
      names: [
        ...people,
        ...NewGameScreen.computerNames(people, _computers),
      ],
      botLevels: [
        for (final _ in people) null,
        for (var i = 0; i < _computers; i++) _level,
      ],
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
    final muted = layout.textStyle('smallText', theme.textMuted);

    Widget nameField(int i) => SizedBox(
          width: fieldWidth,
          child: TextField(
            key: ValueKey('name-$i'),
            controller: _fields[i],
            textCapitalization: TextCapitalization.words,
            // A name stops at the limit, so it fits every place that
            // shows it (the top bar, the showdown, the draft's lines).
            inputFormatters: [
              if (_maxName > 0) LengthLimitingTextInputFormatter(_maxName),
            ],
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

    // A name box under its label ("Your name" for one person alone).
    Widget named(int i) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                _people == 1
                    ? Strings.yourName
                    : '${Strings.playerLabel} ${i + 1}',
                style: muted),
            nameField(i),
          ],
        );

    GameButtonKind kind(bool on) =>
        on ? GameButtonKind.primary : GameButtonKind.secondary;

    // A choice: its name, then one button for each answer.
    Widget choice(String name, List<Widget> buttons) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(name, style: muted),
            SizedBox(width: layout.px('padding')),
            ButtonRow(children: buttons),
          ],
        );

    return Scaffold(
      backgroundColor: theme.table,
      body: TableBackground(child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(Strings.newGameHeading,
                  style: layout.textStyle('headingText', theme.text,
                      weight: FontWeight.bold)),
              gap,
              // How many play, and how many of them the computer plays.
              // The two choices stand side by side where there is room.
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: layout.px('shopColumnGap'),
                runSpacing: layout.px('padding'),
                children: [
                  if (_most > _fewest)
                    choice(Strings.playersLabel, [
                      for (var n = _fewest; n <= _most; n++)
                        GameButton(
                          key: ValueKey('players-$n'),
                          label: '$n',
                          width: layout.px('levelButton'),
                          kind: kind(n == _players),
                          onPressed: () => _set(players: n),
                        ),
                    ]),
                  if (_levels > 0)
                    choice(Strings.computerPlayersLabel, [
                      for (var n = 0; n <= _mostComputers; n++)
                        GameButton(
                          key: ValueKey('computers-$n'),
                          label: '$n',
                          width: layout.px('levelButton'),
                          kind: kind(n == _computers),
                          onPressed: () => _set(computers: n),
                        ),
                    ]),
                ],
              ),
              sectionGap,
              // One name box for each person, side by side where there is
              // room.
              Wrap(
                alignment: WrapAlignment.center,
                spacing: layout.px('padding'),
                runSpacing: layout.px('padding'),
                children: [for (var i = 0; i < _people; i++) named(i)],
              ),
              sectionGap,
              if (_computers > 0) ...[
                choice(Strings.difficulty, [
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
              ],
              if (widget.hasSavedGame) ...[
                Text(Strings.replaceSavedGame, style: muted),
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
      )),
    );
  }
}
