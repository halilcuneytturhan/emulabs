import 'package:material_ui/material_ui.dart';

import 'screens/common.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const EmoMiniGamesApp());
}

class EmoMiniGamesApp extends StatelessWidget {
  const EmoMiniGamesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Emo Mini Oyunlar',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: kAccent, brightness: Brightness.dark),
        scaffoldBackgroundColor: kBg,
      ),
      home: const HomeScreen(),
    );
  }
}
