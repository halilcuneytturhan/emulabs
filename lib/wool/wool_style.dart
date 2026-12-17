import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' show HSLColor;

/// Yün / örgü görünümü için ortak çizim yardımcıları.
///
/// Bütün karakter çizimleri "yerel birim" ile yapılır: orijin kalça noktasıdır,
/// -y yönü kafaya doğrudur. Gövde yaklaşık 2.7 birim boyundadır.

enum Species { tavsan, ayi, kedi, tilki, kurbaga }

enum Hat { yok, sapka, bere, tac }

class CharacterLook {
  const CharacterLook({
    required this.name,
    required this.species,
    required this.color,
    this.hat = Hat.yok,
    this.hatColor = const Color(0xFF2B2B33),
  });

  final String name;
  final Species species;
  final Color color;
  final Hat hat;
  final Color hatColor;
}

/// Mağazadaki karakterlerden esinlenen başlangıç kadrosu.
const List<CharacterLook> kCharacters = [
  CharacterLook(
    name: 'Pamuk',
    species: Species.tavsan,
    color: Color(0xFFF4EFEA),
    hat: Hat.sapka,
    hatColor: Color(0xFF2B2B33),
  ),
  CharacterLook(
    name: 'Bal',
    species: Species.ayi,
    color: Color(0xFFD99A5B),
    hat: Hat.tac,
  ),
  CharacterLook(
    name: 'Duman',
    species: Species.kedi,
    color: Color(0xFFA9AEB8),
    hat: Hat.bere,
    hatColor: Color(0xFF2F7A55),
  ),
  CharacterLook(
    name: 'Ateş',
    species: Species.tilki,
    color: Color(0xFFF07A3A),
    hat: Hat.sapka,
    hatColor: Color(0xFF2B2B33),
  ),
  CharacterLook(
    name: 'Fıstık',
    species: Species.kurbaga,
    color: Color(0xFF6CCB6A),
    hat: Hat.sapka,
    hatColor: Color(0xFFD23B3B),
  ),
  CharacterLook(
    name: 'Pembiş',
    species: Species.tavsan,
    color: Color(0xFFF4A6C8),
    hat: Hat.tac,
  ),
  CharacterLook(
    name: 'Bulut',
    species: Species.ayi,
    color: Color(0xFF8EC7F2),
    hat: Hat.sapka,
    hatColor: Color(0xFFD23B3B),
  ),
  CharacterLook(
    name: 'Kiraz',
    species: Species.kedi,
    color: Color(0xFFE5484D),
    hat: Hat.bere,
    hatColor: Color(0xFF2F7A55),
  ),
];

Color shade(Color c, double amount) {
  final hsl = HSLColor.fromColor(c);
  return hsl
      .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
      .toColor();
}

/// Örgü dokusu: sıra sıra "V" ilmekleri. Bir kez üretilip önbelleğe alınır.
class KnitTexture {
  KnitTexture(Rect area, {double cellW = 0.2, double cellH = 0.16}) {
    var row = 0;
    for (var y = area.top; y < area.bottom; y += cellH) {
      final shift = row.isEven ? 0.0 : cellW / 2;
      for (var x = area.left - shift; x < area.right; x += cellW) {
        final cx = x + cellW / 2;
        final top = y;
        final bottom = y + cellH;
        light
          ..moveTo(cx - cellW * 0.42, top)
          ..lineTo(cx, bottom);
        dark
          ..moveTo(cx + cellW * 0.42, top)
          ..lineTo(cx, bottom);
      }
      row++;
    }
  }

  final Path light = Path();
  final Path dark = Path();

  void paint(Canvas canvas, Color base, {double width = 0.045}) {
    canvas.drawPath(
      light,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..color = shade(base, 0.12).withValues(alpha: 0.7),
    );
    canvas.drawPath(
      dark,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..color = shade(base, -0.12).withValues(alpha: 0.6),
    );
  }
}

final KnitTexture _bodyKnit = KnitTexture(const Rect.fromLTRB(-1.6, -3.4, 1.6, 1.2));
final KnitTexture _smallKnit =
    KnitTexture(const Rect.fromLTRB(-1.6, -3.4, 1.6, 1.2), cellW: 0.13, cellH: 0.1);

/// Bir şekli yün gibi boyar: dolgu, örgü dokusu ve tüylü kenar.
void paintWoolShape(Canvas canvas, Path path, Color base, {bool fine = false}) {
  canvas.drawPath(path, Paint()..color = base);
  canvas.save();
  canvas.clipPath(path);
  (fine ? _smallKnit : _bodyKnit).paint(canvas, base, width: fine ? 0.03 : 0.045);
  canvas.restore();
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.09
      ..strokeJoin = StrokeJoin.round
      ..color = shade(base, -0.28),
  );
}

/// Yün ipliğinden kol/bacak: kalın yuvarlak çizgi + iplik bükümü.
void paintYarnLimb(Canvas canvas, Offset a, Offset b, Color base, double width) {
  canvas.drawLine(
    a,
    b,
    Paint()
      ..strokeWidth = width + 0.1
      ..strokeCap = StrokeCap.round
      ..color = shade(base, -0.28),
  );
  canvas.drawLine(
    a,
    b,
    Paint()
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..color = base,
  );
  final d = b - a;
  final len = d.distance;
  if (len < 0.05) return;
  final dir = d / len;
  final n = Offset(-dir.dy, dir.dx);
  final twist = Paint()
    ..strokeWidth = 0.035
    ..strokeCap = StrokeCap.round
    ..color = shade(base, -0.14).withValues(alpha: 0.8);
  for (var t = 0.12; t < len - 0.05; t += 0.16) {
    final c = a + dir * t;
    canvas.drawLine(
      c - n * (width * 0.4) - dir * 0.04,
      c + n * (width * 0.4) + dir * 0.04,
      twist,
    );
  }
}

void paintShoe(Canvas canvas, Offset foot, double facing) {
  final rect = Rect.fromCenter(
    center: foot + Offset(facing * 0.1, 0.02),
    width: 0.62,
    height: 0.34,
  );
  final path = Path()..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(0.16)));
  paintWoolShape(canvas, path, const Color(0xFFF7F7F2), fine: true);
  canvas.drawLine(
    Offset(rect.left + 0.06, rect.bottom - 0.07),
    Offset(rect.right - 0.06, rect.bottom - 0.07),
    Paint()
      ..strokeWidth = 0.06
      ..color = const Color(0xFFD23B3B),
  );
}

Path _bodyPath() => Path()
  ..addRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTRB(-1.0, -1.95, 1.0, 0.75),
      const Radius.circular(0.98),
    ),
  );

final Path _body = _bodyPath();

/// Karakterin gövdesini (kafa+gövde tek parça), kulaklarını, şapkasını ve
/// yüzünü yerel koordinatlarda çizer.
void paintPlush(
  Canvas canvas,
  CharacterLook look, {
  double facing = 1,
  bool knockedOut = false,
  double hurt = 0,
}) {
  final base = look.color;
  final inner = shade(base, 0.14);
  _paintEars(canvas, look.species, base, inner);

  paintWoolShape(canvas, _body, base);

  // Karın
  final belly = Path()
    ..addOval(Rect.fromCenter(center: const Offset(0, 0.0), width: 1.2, height: 1.0));
  paintWoolShape(canvas, belly, shade(base, 0.1), fine: true);

  // Dikiş izi (pelüş detayı)
  final stitch = Paint()
    ..strokeWidth = 0.05
    ..strokeCap = StrokeCap.round
    ..color = shade(base, -0.35);
  final sx = -facing * 0.62;
  canvas.drawLine(Offset(sx - 0.1, -0.35), Offset(sx + 0.1, -0.15), stitch);
  canvas.drawLine(Offset(sx + 0.1, -0.35), Offset(sx - 0.1, -0.15), stitch);
  canvas.drawLine(Offset(sx - 0.08, 0.0), Offset(sx + 0.12, 0.2), stitch);
  canvas.drawLine(Offset(sx + 0.12, 0.0), Offset(sx - 0.08, 0.2), stitch);

  _paintFace(canvas, facing, knockedOut);
  _paintHat(canvas, look, facing);

  if (hurt > 0) {
    canvas.drawPath(
      _body,
      Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: hurt.clamp(0, 1) * 0.6),
    );
  }
}

void _paintEars(Canvas canvas, Species s, Color base, Color inner) {
  const pink = Color(0xFFF7A9BF);
  for (final side in const [-1.0, 1.0]) {
    switch (s) {
      case Species.tavsan:
        canvas.save();
        canvas.translate(side * 0.42, -2.35);
        canvas.rotate(side * 0.12);
        paintWoolShape(
          canvas,
          Path()..addOval(Rect.fromCenter(center: Offset.zero, width: 0.48, height: 1.35)),
          base,
          fine: true,
        );
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, 0.05), width: 0.22, height: 0.95),
          Paint()..color = pink,
        );
        canvas.restore();
      case Species.ayi:
        final c = Offset(side * 0.72, -1.72);
        paintWoolShape(canvas, Path()..addOval(Rect.fromCircle(center: c, radius: 0.34)), base,
            fine: true);
        canvas.drawCircle(c, 0.17, Paint()..color = inner);
      case Species.kedi:
      case Species.tilki:
        final big = s == Species.tilki ? 1.15 : 1.0;
        final ear = Path()
          ..moveTo(side * 0.95, -1.35)
          ..lineTo(side * 0.8, -1.95 - 0.45 * big)
          ..lineTo(side * 0.18, -1.85)
          ..close();
        paintWoolShape(canvas, ear, base, fine: true);
        final innerEar = Path()
          ..moveTo(side * 0.82, -1.5)
          ..lineTo(side * 0.74, -1.95 - 0.25 * big)
          ..lineTo(side * 0.38, -1.8)
          ..close();
        canvas.drawPath(innerEar, Paint()..color = s == Species.tilki ? const Color(0xFF3A2A2A) : pink);
      case Species.kurbaga:
        final c = Offset(side * 0.5, -1.82);
        paintWoolShape(canvas, Path()..addOval(Rect.fromCircle(center: c, radius: 0.4)), base,
            fine: true);
    }
  }
}

void _paintFace(Canvas canvas, double facing, bool ko) {
  final fx = facing * 0.16;
  const eyeY = -1.05;
  final outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.05
    ..color = const Color(0xFF1E1A24);
  for (final side in const [-1.0, 1.0]) {
    final c = Offset(fx + side * 0.33, eyeY);
    if (ko) {
      final p = Paint()
        ..strokeWidth = 0.08
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF1E1A24);
      canvas.drawLine(c + const Offset(-0.13, -0.13), c + const Offset(0.13, 0.13), p);
      canvas.drawLine(c + const Offset(0.13, -0.13), c + const Offset(-0.13, 0.13), p);
    } else {
      // Düğme gözler
      canvas.drawCircle(c, 0.2, Paint()..color = const Color(0xFFFFFFFF));
      canvas.drawCircle(c, 0.2, outline);
      final pupil = c + Offset(facing * 0.05, 0.02);
      canvas.drawCircle(pupil, 0.12, Paint()..color = const Color(0xFF1E1A24));
      canvas.drawCircle(pupil + const Offset(-0.04, -0.05), 0.045,
          Paint()..color = const Color(0xFFFFFFFF));
    }
    canvas.drawOval(
      Rect.fromCenter(center: Offset(fx + side * 0.62, eyeY + 0.3), width: 0.3, height: 0.16),
      Paint()..color = const Color(0xFFFF7FA0).withValues(alpha: 0.55),
    );
  }
  // "ω" ağız
  final mouth = Path()
    ..moveTo(fx - 0.16, -0.78)
    ..quadraticBezierTo(fx - 0.08, -0.66, fx, -0.76)
    ..quadraticBezierTo(fx + 0.08, -0.66, fx + 0.16, -0.78);
  canvas.drawPath(
    mouth,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.05
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF1E1A24),
  );
}

void _paintHat(Canvas canvas, CharacterLook look, double facing) {
  switch (look.hat) {
    case Hat.yok:
      return;
    case Hat.sapka:
      final dome = Path()
        ..moveTo(-0.92, -1.48)
        ..cubicTo(-0.9, -2.3, 0.9, -2.3, 0.92, -1.48)
        ..close();
      paintWoolShape(canvas, dome, look.hatColor, fine: true);
      final brim = Path()
        ..addRRect(RRect.fromRectAndRadius(
          Rect.fromLTRB(facing > 0 ? -0.5 : -1.4, -1.6, facing > 0 ? 1.4 : 0.5, -1.42),
          const Radius.circular(0.09),
        ));
      paintWoolShape(canvas, brim, shade(look.hatColor, -0.05), fine: true);
      _star(canvas, const Offset(0, -1.85), 0.14, const Color(0xFFFFD34D));
    case Hat.bere:
      final dome = Path()
        ..moveTo(-0.95, -1.5)
        ..cubicTo(-0.95, -2.45, 0.95, -2.45, 0.95, -1.5)
        ..close();
      paintWoolShape(canvas, dome, look.hatColor);
      final band = Path()
        ..addRRect(RRect.fromRectAndRadius(
          const Rect.fromLTRB(-1.0, -1.66, 1.0, -1.38),
          const Radius.circular(0.12),
        ));
      paintWoolShape(canvas, band, shade(look.hatColor, -0.06), fine: true);
      paintWoolShape(
        canvas,
        Path()..addOval(Rect.fromCircle(center: const Offset(0, -2.28), radius: 0.2)),
        const Color(0xFFF4F1EA),
        fine: true,
      );
    case Hat.tac:
      final crown = Path()
        ..moveTo(-0.62, -1.7)
        ..lineTo(-0.7, -2.2)
        ..lineTo(-0.35, -1.95)
        ..lineTo(0, -2.3)
        ..lineTo(0.35, -1.95)
        ..lineTo(0.7, -2.2)
        ..lineTo(0.62, -1.7)
        ..close();
      paintWoolShape(canvas, crown, const Color(0xFFF2C230), fine: true);
      for (final g in const [
        (Offset(-0.35, -1.82), Color(0xFFE5484D)),
        (Offset(0, -1.86), Color(0xFF3B82F6)),
        (Offset(0.35, -1.82), Color(0xFF22C55E)),
      ]) {
        canvas.drawCircle(g.$1, 0.07, Paint()..color = g.$2);
      }
  }
}

void _star(Canvas canvas, Offset c, double r, Color color) {
  final p = Path();
  for (var i = 0; i < 10; i++) {
    final a = -math.pi / 2 + i * math.pi / 5;
    final rr = i.isEven ? r : r * 0.45;
    final pt = c + Offset(math.cos(a) * rr, math.sin(a) * rr);
    i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
  }
  p.close();
  canvas.drawPath(p, Paint()..color = color);
}

/// Menü ve seçim ekranları için duran poz.
void paintStandingCharacter(Canvas canvas, CharacterLook look, {double facing = 1}) {
  for (final side in const [-1.0, 1.0]) {
    paintYarnLimb(canvas, Offset(side * 0.42, 0.5), Offset(side * 0.48, 1.25), look.color, 0.36);
    paintShoe(canvas, Offset(side * 0.48, 1.3), facing);
  }
  for (final side in const [-1.0, 1.0]) {
    paintYarnLimb(canvas, Offset(side * 0.8, -0.5), Offset(side * 1.25, 0.15), look.color, 0.3);
  }
  paintPlush(canvas, look, facing: facing);
}
