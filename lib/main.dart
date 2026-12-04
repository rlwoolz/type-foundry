import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'ui/game_assets.dart';
import 'ui/item_book.dart';
import 'ui/save_store.dart';
import 'ui/screens/title_screen.dart';
import 'ui/strings.dart';
import 'ui/widgets/orientation_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Landscape only. Has no effect on the web; OrientationGate covers that.
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  final assets = await GameAssets.load();
  runApp(TypeFoundryApp(assets: assets, store: SaveStore()));
}

class TypeFoundryApp extends StatelessWidget {
  const TypeFoundryApp({super.key, required this.assets, required this.store});

  final GameAssets assets;
  final SaveStore store;

  @override
  Widget build(BuildContext context) {
    final theme = assets.theme;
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
      builder: (context, child) => ItemBook(
        items: assets.itemBook,
        child: OrientationGate(child: child!),
      ),
      home: TitleScreen(assets: assets, store: store),
    );
  }
}
