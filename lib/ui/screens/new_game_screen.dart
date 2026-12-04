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

/// Enter both players' names (remembered from last time), then start.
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

  @override
  State<NewGameScreen> createState() => _NewGameScreenState();
}

class _NewGameScreenState extends State<NewGameScreen> {
  final _fields = [
    for (final n in Strings.defaultNames) TextEditingController(text: n),
  ];

  @override
  void initState() {
    super.initState();
    widget.store.loadNames().then((names) {
      if (!mounted || names == null) return;
      for (var i = 0; i < _fields.length && i < names.length; i++) {
        _fields[i].text = names[i];
      }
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
    if (!mounted) return;
    final controller = GameController.newGame(
      assets: widget.assets,
      store: widget.store,
      names: names,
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
              for (var i = 0; i < _fields.length; i++) ...[
                SizedBox(
                  width: layout.px('textFieldWidth'),
                  child: Text('${Strings.playerLabel} ${i + 1}',
                      style: layout.textStyle('smallText', theme.textMuted)),
                ),
                SizedBox(
                  width: layout.px('textFieldWidth'),
                  child: TextField(
                    controller: _fields[i],
                    textCapitalization: TextCapitalization.words,
                    style: layout.textStyle('bodyText', theme.text),
                    cursorColor: theme.highlight,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: theme.panel,
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(layout.px('buttonRadius')),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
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
