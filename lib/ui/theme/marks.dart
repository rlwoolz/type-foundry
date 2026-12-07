import 'package:material_ui/material_ui.dart';

/// The marks the game draws as pictures, not as text.
///
/// The fonts the game ships have no star and no check mark, and a browser
/// would fetch a symbols font from Google's font server the first time one
/// was shown as text. These pictures come from the Material Icons font,
/// which ships with the game.

/// One for each star of a tile above the first: Silver one, Gold two.
const IconData starPipIcon = Icons.star_rounded;

/// On a shop letter the player already owns.
const IconData ownedIcon = Icons.check_rounded;
