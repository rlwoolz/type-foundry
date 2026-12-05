import 'package:flutter/services.dart';

/// Keyboard helpers for the screens that take keys (spelling, showdown).
/// Touch never needs them: they only add a second way in.

/// True while Ctrl, Alt or Cmd is held: such keys are left to the browser
/// (reload, copy and the like).
bool modifierHeld() {
  final keys = HardwareKeyboard.instance;
  return keys.isControlPressed || keys.isAltPressed || keys.isMetaPressed;
}

/// True if [event] is a press of Enter on its own (not a held repeat), so
/// one press does one thing.
bool isEnterPress(KeyEvent event) =>
    event is KeyDownEvent &&
    (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) &&
    !modifierHeld();
