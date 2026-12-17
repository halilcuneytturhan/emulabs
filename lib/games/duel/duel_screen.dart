import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../screens/common.dart';
import '../../wool/wool_style.dart';
import 'duel_game.dart';
import 'fighter.dart';

class DuelScreen extends StatefulWidget {
  const DuelScreen({super.key, required this.playerLook, required this.enemyLook});

  final CharacterLook playerLook;
  final CharacterLook enemyLook;

  @override
  State<DuelScreen> createState() => _DuelScreenState();
}

class _DuelScreenState extends State<DuelScreen> {
  late final DuelGame game =
      DuelGame(playerLook: widget.playerLook, enemyLook: widget.enemyLook);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          GameWidget(game: game, autofocus: true),
          SafeArea(
            child: ValueListenableBuilder<DuelHud>(
              valueListenable: game.hud,
              builder: (context, hud, _) => Stack(
                children: [
                  _TopBar(hud: hud, game: game),
                  if (hud.banner != null)
                    Center(child: OutlinedTitle(hud.banner!, size: 56, color: kAccent)),
                  if (hud.matchOver)
                    Align(
                      alignment: const Alignment(0, 0.8),
                      child: Wrap(
                        spacing: 16,
                        children: [
                          ChunkyButton(
                            label: 'Tekrar',
                            icon: Icons.replay,
                            onPressed: game.restartMatch,
                          ),
                          ChunkyButton(
                            label: 'Menü',
                            icon: Icons.home,
                            color: Colors.white,
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                    )
                  else
                    _Controls(game: game),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.hud, required this.game});

  final DuelHud hud;
  final DuelGame game;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: Colors.black38),
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close, color: Colors.white),
          ),
          const SizedBox(width: 8),
          Expanded(child: _PlayerPanel(look: game.playerLook, hp: hud.playerHp, label: 'Sen')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              children: [
                OutlinedTitle('${hud.playerWins} - ${hud.enemyWins}', size: 30),
                const OutlinedTitle("3'te 2", size: 16, color: kAccent),
              ],
            ),
          ),
          Expanded(
            child: _PlayerPanel(
              look: game.enemyLook,
              hp: hud.enemyHp,
              label: game.enemyLook.name,
              alignEnd: true,
            ),
          ),
          const SizedBox(width: 56),
        ],
      ),
    );
  }
}

class _PlayerPanel extends StatelessWidget {
  const _PlayerPanel({
    required this.look,
    required this.hp,
    required this.label,
    this.alignEnd = false,
  });

  final CharacterLook look;
  final int hp;
  final String label;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        OutlinedTitle(label, size: 18),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < Fighter.maxHp; i++)
              Icon(
                Icons.favorite,
                size: 24,
                color: i < hp ? look.color : Colors.black26,
                shadows: const [Shadow(color: Colors.black54, blurRadius: 2)],
              ),
          ],
        ),
      ],
    );
  }
}

/// Dokunmatik kontroller: sol/sağ (basılı tut), zıpla, saldır.
class _Controls extends StatelessWidget {
  const _Controls({required this.game});

  final DuelGame game;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Row(
          children: [
            _HoldButton(icon: Icons.arrow_back_rounded, onChanged: game.setLeft),
            const SizedBox(width: 14),
            _HoldButton(icon: Icons.arrow_forward_rounded, onChanged: game.setRight),
            const Spacer(),
            _TapButton(icon: Icons.arrow_upward_rounded, onTap: game.jump),
            const SizedBox(width: 14),
            _TapButton(
              icon: Icons.sports_kabaddi,
              onTap: game.attack,
              color: const Color(0xFFE85D8A),
              size: 88,
            ),
          ],
        ),
      ),
    );
  }
}

class _HoldButton extends StatefulWidget {
  const _HoldButton({required this.icon, required this.onChanged});

  final IconData icon;
  final ValueChanged<bool> onChanged;

  @override
  State<_HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<_HoldButton> {
  bool down = false;

  void _set(bool v) {
    if (down == v) return;
    setState(() => down = v);
    widget.onChanged(v);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: _Round(icon: widget.icon, pressed: down),
    );
  }
}

class _TapButton extends StatefulWidget {
  const _TapButton({required this.icon, required this.onTap, this.color, this.size = 72});

  final IconData icon;
  final VoidCallback onTap;
  final Color? color;
  final double size;

  @override
  State<_TapButton> createState() => _TapButtonState();
}

class _TapButtonState extends State<_TapButton> {
  bool down = false;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) {
        setState(() => down = true);
        widget.onTap();
      },
      onPointerUp: (_) => setState(() => down = false),
      onPointerCancel: (_) => setState(() => down = false),
      child: _Round(icon: widget.icon, pressed: down, color: widget.color, size: widget.size),
    );
  }
}

class _Round extends StatelessWidget {
  const _Round({required this.icon, required this.pressed, this.color, this.size = 72});

  final IconData icon;
  final bool pressed;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: pressed ? 0.9 : 1,
      duration: const Duration(milliseconds: 80),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: (color ?? Colors.white).withValues(alpha: 0.85),
          border: Border.all(color: const Color(0xFF1B1630), width: 3),
        ),
        child: Icon(icon, size: size * 0.5, color: const Color(0xFF1B1630)),
      ),
    );
  }
}
