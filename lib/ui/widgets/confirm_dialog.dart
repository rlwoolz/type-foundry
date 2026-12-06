import 'package:material_ui/material_ui.dart';

import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../tutorial/tutorial_layer.dart';
import 'game_button.dart';

/// Asks before an action that cannot be undone. Returns true if the player
/// tapped [confirmLabel], false for Cancel or tapping outside.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final layout = GameLayout.of(ctx);
      final theme = ctx.gameTheme;
      return GameDialog(
        title: TutorialTarget(
          id: TutorialIds.dialogTitle,
          child: GameDialog.titleText(ctx, title),
        ),
        content: TutorialTarget(
          id: TutorialIds.dialogBody,
          child: Text(body,
              style: layout.textStyle('dialogText', theme.textMuted)),
        ),
        actions: [
          TutorialTarget(
            id: TutorialIds.dialogCancel,
            child: GameButton(
              label: Strings.cancel,
              kind: GameButtonKind.secondary,
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
          ),
          TutorialTarget(
            id: TutorialIds.dialogConfirm,
            child: GameButton(
              label: confirmLabel,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
          ),
        ],
      );
    },
  );
  return ok == true;
}

/// The game's dialog: a small panel with a title, its content and buttons
/// on the right, sized like the tutorial's text box. Also used, inside a
/// screen's own Stack, for panels over a dimmed screen (`StarterPicker`,
/// `TilesPanel`).
class GameDialog extends StatelessWidget {
  const GameDialog({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
    this.width,
  });

  final Widget title;
  final Widget content;
  final List<Widget> actions;

  /// The panel's pixel width, padding included; defaults to the theme's
  /// `dialogWidth`. Wider only for rows of tiles.
  final double? width;

  /// A dialog title in the theme's style.
  static Widget titleText(BuildContext context, String text) => Text(
        text,
        style: GameLayout.of(context).textStyle(
            'dialogTitleText', context.gameTheme.text,
            weight: FontWeight.bold),
      );

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final pad = layout.px('padding');
    final gap = layout.px('tileGap');
    return Dialog(
      backgroundColor: theme.panel,
      // A shadow lifts the dialog off the dimmed screen.
      elevation: layout.px('dialogElevation'),
      shadowColor: theme.color('dialogShadow'),
      insetPadding: EdgeInsets.all(pad),
      constraints: const BoxConstraints(),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(layout.px('panelRadius'))),
      child: SizedBox(
        width: width ?? layout.px('dialogWidth'),
        child: Padding(
          padding: EdgeInsets.all(pad),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              title,
              SizedBox(height: gap),
              // Scrolls if the screen is too short for it.
              Flexible(child: SingleChildScrollView(child: content)),
              SizedBox(height: pad),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: gap,
                runSpacing: gap,
                children: actions,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
