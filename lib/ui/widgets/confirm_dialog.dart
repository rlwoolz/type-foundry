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
  final layout = GameLayout.of(context);
  final theme = context.gameTheme;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: theme.panel,
      title: TutorialTarget(
        id: TutorialIds.dialogTitle,
        child: Text(title, style: layout.textStyle('headingText', theme.text)),
      ),
      content: TutorialTarget(
        id: TutorialIds.dialogBody,
        child:
            Text(body, style: layout.textStyle('bodyText', theme.textMuted)),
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
    ),
  );
  return ok == true;
}
