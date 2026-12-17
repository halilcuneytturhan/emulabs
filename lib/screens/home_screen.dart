import 'package:material_ui/material_ui.dart';

import '../wool/wool_style.dart';
import 'character_select_screen.dart';
import 'common.dart';

class MiniGameInfo {
  const MiniGameInfo(this.title, this.subtitle, this.icon, this.color, {this.ready = false});

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool ready;
}

const kMiniGames = [
  MiniGameInfo('Yün Düellosu', 'Mızrağını kap, rakibini yere ser!', Icons.sports_kabaddi,
      Color(0xFFE85D8A),
      ready: true),
  MiniGameInfo('Yumak Futbolu', 'Dev yün yumağını kaleye sok', Icons.sports_soccer,
      Color(0xFF5DBB63)),
  MiniGameInfo('Örgü Yarışı', 'Engelli parkurda ilk sen ol', Icons.flag, Color(0xFF4DA3FF)),
  MiniGameInfo('Halıdan Düşme', 'Daralan halıda son kalan kazanır', Icons.layers,
      Color(0xFFFFB13B)),
];

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth > c.maxHeight;
            final header = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const OutlinedTitle('EMO', size: 44, color: kAccent),
                const OutlinedTitle('Mini Oyunlar', size: 30),
                const SizedBox(height: 8),
                SizedBox(
                  height: wide ? 180 : 140,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final i in const [0, 3, 1])
                        SizedBox(
                          width: wide ? 120 : 95,
                          child: CharacterView(look: kCharacters[i], facing: i == 1 ? -1 : 1),
                        ),
                    ],
                  ),
                ),
              ],
            );
            final list = ListView(
              padding: const EdgeInsets.all(16),
              children: [for (final g in kMiniGames) _GameCard(info: g)],
            );
            if (wide) {
              return Row(children: [Expanded(child: Center(child: header)), Expanded(child: list)]);
            }
            return Column(children: [const SizedBox(height: 12), header, Expanded(child: list)]);
          },
        ),
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({required this.info});

  final MiniGameInfo info;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: kCard,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: info.ready
              ? () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CharacterSelectScreen()),
                  )
              : () => ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text('${info.title} yakında geliyor!'))),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: info.color, width: 3),
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: info.color,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(info.icon, color: Colors.white, size: 32),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        info.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(info.subtitle, style: const TextStyle(color: Colors.white70)),
                    ],
                  ),
                ),
                if (info.ready)
                  const Icon(Icons.play_circle_fill, color: kAccent, size: 40)
                else
                  const Chip(label: Text('Yakında')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
