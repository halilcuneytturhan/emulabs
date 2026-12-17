import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../games/duel/duel_screen.dart';
import '../wool/wool_style.dart';
import 'common.dart';

class CharacterSelectScreen extends StatefulWidget {
  const CharacterSelectScreen({super.key});

  @override
  State<CharacterSelectScreen> createState() => _CharacterSelectScreenState();
}

class _CharacterSelectScreenState extends State<CharacterSelectScreen> {
  int selected = 0;

  void _play() {
    final others = [for (var i = 0; i < kCharacters.length; i++) if (i != selected) i];
    final enemy = kCharacters[others[math.Random().nextInt(others.length)]];
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => DuelScreen(playerLook: kCharacters[selected], enemyLook: enemy),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        foregroundColor: Colors.white,
        title: const Text('Karakterini Seç', style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 150,
                  childAspectRatio: 0.8,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                ),
                itemCount: kCharacters.length,
                itemBuilder: (context, i) {
                  final on = i == selected;
                  return GestureDetector(
                    onTap: () => setState(() => selected = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      decoration: BoxDecoration(
                        color: kCard,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: on ? kAccent : Colors.transparent, width: 3),
                      ),
                      child: Column(
                        children: [
                          Expanded(child: CharacterView(look: kCharacters[i])),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              kCharacters[i].name,
                              style: TextStyle(
                                color: on ? kAccent : Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: ChunkyButton(label: 'OYNA', icon: Icons.play_arrow, onPressed: _play),
            ),
          ],
        ),
      ),
    );
  }
}
