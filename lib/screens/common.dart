import 'package:material_ui/material_ui.dart';

import '../wool/wool_style.dart';

const kBg = Color(0xFF241F3A);
const kCard = Color(0xFF332C52);
const kAccent = Color(0xFFFFC94D);

/// Bir karakteri widget olarak çizer.
class CharacterView extends StatelessWidget {
  const CharacterView({super.key, required this.look, this.facing = 1});

  final CharacterLook look;
  final double facing;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _CharacterPainter(look, facing), child: const SizedBox.expand());
}

class _CharacterPainter extends CustomPainter {
  _CharacterPainter(this.look, this.facing);

  final CharacterLook look;
  final double facing;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.height / 4.4;
    canvas.save();
    canvas.translate(size.width / 2, size.height * 0.62);
    canvas.scale(scale);
    paintStandingCharacter(canvas, look, facing: facing);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CharacterPainter old) => old.look != look || old.facing != facing;
}

/// Kalın kenarlı, oyun tarzı başlık yazısı.
class OutlinedTitle extends StatelessWidget {
  const OutlinedTitle(this.text, {super.key, this.size = 36, this.color = Colors.white});

  final String text;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: size, fontWeight: FontWeight.w900, letterSpacing: 1);
    return Stack(
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: style.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = size / 6
              ..strokeJoin = StrokeJoin.round
              ..color = const Color(0xFF1B1630),
          ),
        ),
        Text(text, textAlign: TextAlign.center, style: style.copyWith(color: color)),
      ],
    );
  }
}

class ChunkyButton extends StatelessWidget {
  const ChunkyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = kAccent,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: onPressed == null ? Colors.grey : color,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onPressed,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF1B1630), width: 3),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, color: const Color(0xFF1B1630)),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1B1630),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
