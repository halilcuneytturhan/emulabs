import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart' show Vector2;

import '../../wool/wool_style.dart';

/// Basit Verlet noktası: hız = pos - old.
class VPoint {
  VPoint(Vector2 p, this.radius)
      : pos = p.clone(),
        old = p.clone();

  final Vector2 pos;
  final Vector2 old;
  final double radius;

  Vector2 get stepVel => pos - old;

  /// [v] metre/saniye, [h] adım süresi.
  void addVel(Vector2 v, double h) => old.sub(v * h);
}

class Stick {
  Stick(this.a, this.b, this.length,
      {this.stiffness = 1, this.minOnly = false, this.onlyB = false});

  final VPoint a;
  final VPoint b;
  final double length;
  final double stiffness;
  final bool minOnly;

  /// Sadece [b] hareket eder (el gövdeyi itmesin).
  final bool onlyB;

  void solve() {
    final d = b.pos - a.pos;
    final dist = d.length;
    if (dist < 1e-6) return;
    if (minOnly && dist >= length) return;
    final diff = (dist - length) / dist * 0.5 * stiffness;
    final off = d * diff;
    if (onlyB) {
      b.pos.sub(off * 2);
      return;
    }
    a.pos.add(off);
    b.pos.sub(off);
  }
}

const double kGravity = 30;
const double kArenaHalfWidth = 14;

/// Yün dövüşçü: kalça, kafa, iki ayak ve bir el. Ayakta dururken "kaslar"
/// onu dik tutar; nakavt olunca kaslar bırakır ve bez bebek gibi düşer.
class Fighter {
  Fighter(this.look, double x, this.facing) {
    hip = VPoint(Vector2(x, -1.4), 0.85);
    head = VPoint(Vector2(x, -2.4), 0.85);
    footL = VPoint(Vector2(x - 0.4, -0.25), 0.25);
    footR = VPoint(Vector2(x + 0.4, -0.25), 0.25);
    hand = VPoint(Vector2(x + facing * 0.9, -1.9), 0.2);
    points = [hip, head, footL, footR, hand];
    sticks = [
      Stick(hip, head, 1.0),
      Stick(hip, footL, 1.22, stiffness: 0.8),
      Stick(hip, footR, 1.22, stiffness: 0.8),
      Stick(footL, footR, 0.5, minOnly: true),
      Stick(head, hand, 0.95, stiffness: 0.7, onlyB: true),
      Stick(hip, hand, 1.05, stiffness: 0.7, onlyB: true),
    ];
  }

  final CharacterLook look;
  double facing;

  late final VPoint hip, head, footL, footR, hand;
  late final List<VPoint> points;
  late final List<Stick> sticks;

  static const int maxHp = 3;
  int hp = maxHp;
  bool get alive => hp > 0;

  // Girdiler
  double moveInput = 0;
  bool jumpRequested = false;

  // Mızrak
  double spearAngle = -0.8;
  double attackTime = -1; // <0: saldırmıyor
  bool hitLanded = false;
  double attackCooldown = 0;

  double walkPhase = 0;
  double hurtFlash = 0;

  static const double windup = 0.08;
  static const double thrustEnd = 0.24;
  static const double attackLength = 0.45;

  bool get isThrusting => attackTime >= windup && attackTime <= thrustEnd;

  bool get grounded => footL.pos.y > -0.32 || footR.pos.y > -0.32;

  void requestAttack() {
    if (!alive || attackTime >= 0 || attackCooldown > 0) return;
    attackTime = 0;
    hitLanded = false;
  }

  Vector2 get spearDir => Vector2(facing * math.cos(spearAngle), math.sin(spearAngle));
  Vector2 get spearTip => hand.pos + spearDir * 2.7;
  Vector2 get spearButt => hand.pos - spearDir * 0.9;

  /// Kare başına (değişken dt) güncelleme: mızrak animasyonu ve zamanlayıcılar.
  void updateFrame(double dt, Fighter enemy) {
    hurtFlash = math.max(0, hurtFlash - dt * 3);
    attackCooldown = math.max(0, attackCooldown - dt);

    if (alive) {
      final dx = enemy.hip.pos.x - hip.pos.x;
      if (dx.abs() > 0.3 && attackTime < 0) facing = dx.sign;
    }

    double target;
    var speed = 18.0;
    if (!alive) {
      target = 1.3;
      speed = 4;
    } else if (attackTime >= 0) {
      final prev = attackTime;
      attackTime += dt;
      if (attackTime < windup) {
        target = -1.35;
        speed = 30;
      } else if (attackTime < thrustEnd) {
        target = 0.12;
        speed = 40;
        if (prev < windup) {
          // Atılma: öne doğru küçük bir hamle
          hip.addVel(Vector2(facing * 5, 0), 1 / 120);
          head.addVel(Vector2(facing * 5, 0), 1 / 120);
        }
      } else if (attackTime < attackLength) {
        target = -0.8;
        speed = 10;
      } else {
        attackTime = -1;
        attackCooldown = 0.12;
        target = -0.8;
      }
    } else {
      target = -0.8 + math.sin(walkPhase * 0.5) * 0.05;
    }
    spearAngle += (target - spearAngle) * math.min(1, dt * speed);
  }

  /// Sabit adımda kas kuvvetleri (sadece ayaktayken).
  void applyMuscles(double h) {
    if (!alive) return;
    final onGround = grounded;

    // Yatay hareket
    final desired = moveInput * 7 * h;
    final cur = hip.pos.x - hip.old.x;
    final nv = cur + (desired - cur) * (onGround ? 0.2 : 0.05);
    final delta = nv - cur;
    hip.old.x -= delta;
    head.old.x -= delta * 0.9;

    // Ayakta durma yaylası
    if (onGround) {
      const targetY = -1.35;
      hip.pos.y += (targetY - hip.pos.y) * 0.08;
      hip.old.y += (hip.pos.y - hip.old.y) * 0.12;
    }

    // Dik durma (yürürken hafif öne eğilme)
    final lean = moveInput * 0.18;
    final headTarget = hip.pos + Vector2(lean, -1.0);
    _nudge(head, (headTarget - head.pos) * 0.2, keepVelocity: 0.7);

    // Yürüme
    final moving = moveInput != 0 && onGround;
    if (moving) walkPhase += h * 13;
    for (final (foot, side) in [(footL, -1.0), (footR, 1.0)]) {
      final phase = walkPhase + (side > 0 ? math.pi : 0);
      final tx = hip.pos.x + side * 0.33 + (moving ? math.sin(phase) * 0.45 : 0);
      final lift = moving ? math.max(0.0, math.cos(phase)) * 0.35 : 0.0;
      if (onGround || foot.pos.y > -0.6) {
        final dy = lift > 0 ? ((-0.25 - lift) - foot.pos.y) * 0.3 : 0.0;
        _nudge(foot, Vector2((tx - foot.pos.x) * 0.25, dy));
      }
    }

    // El mızrağı tutar
    final handTarget = head.pos + Vector2(facing * 0.85, 0.4);
    _nudge(hand, (handTarget - hand.pos) * 0.3);

    if (jumpRequested) {
      jumpRequested = false;
      if (onGround) {
        for (final p in points) {
          p.addVel(Vector2(0, -13), h);
        }
      }
    }
  }

  /// Noktayı hız eklemeden kaydırır (kaslar enerji pompalamasın).
  /// [keepVelocity] 0..1: kaymanın ne kadarının hıza dönüşmeyeceği.
  void _nudge(VPoint p, Vector2 d, {double keepVelocity = 1}) {
    p.pos.add(d);
    p.old.add(d * keepVelocity);
  }

  void knock(Vector2 v, double h, {double spin = 0}) {
    for (final p in points) {
      p.addVel(v, h);
    }
    head.addVel(Vector2(spin, 0), h);
  }

  // ---------------------------------------------------------------- Çizim

  void render(Canvas canvas) {
    final up = (head.pos - hip.pos)..normalize();
    final right = Vector2(-up.y, up.x);
    Offset local(double lx, double ly) {
      final w = hip.pos + right * lx - up * ly;
      return Offset(w.x, w.y);
    }

    final color = look.color;
    // Bacaklar (gövdenin arkasında)
    for (final (foot, side) in [(footL, -1.0), (footR, 1.0)]) {
      paintYarnLimb(canvas, local(side * 0.42, 0.45), Offset(foot.pos.x, foot.pos.y), color, 0.36);
    }
    for (final foot in [footL, footR]) {
      paintShoe(canvas, Offset(foot.pos.x, foot.pos.y), facing);
    }
    // Arka kol
    paintYarnLimb(canvas, local(-facing * 0.8, -0.5), local(-facing * 1.2, 0.1), color, 0.3);

    canvas.save();
    canvas.translate(hip.pos.x, hip.pos.y);
    canvas.rotate(math.atan2(right.y, right.x));
    paintPlush(canvas, look, facing: facing, knockedOut: !alive, hurt: hurtFlash);
    canvas.restore();

    _paintSpear(canvas);
    final handO = Offset(hand.pos.x, hand.pos.y);
    paintYarnLimb(canvas, local(facing * 0.75, -0.65), handO, color, 0.3);
    canvas.drawCircle(handO, 0.2, Paint()..color = shade(color, -0.28));
    canvas.drawCircle(handO, 0.16, Paint()..color = color);
  }

  void _paintSpear(Canvas canvas) {
    final butt = Offset(spearButt.x, spearButt.y);
    final tipV = spearTip;
    final tip = Offset(tipV.x, tipV.y);
    final dir = spearDir;
    final shaftEnd = Offset(tipV.x - dir.x * 0.4, tipV.y - dir.y * 0.4);
    canvas.drawLine(
      butt,
      shaftEnd,
      Paint()
        ..strokeWidth = 0.2
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF7A4A22),
    );
    canvas.drawLine(
      butt,
      shaftEnd,
      Paint()
        ..strokeWidth = 0.13
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFD9A45B),
    );
    // İp sargısı
    final wrap = Paint()
      ..strokeWidth = 0.05
      ..color = const Color(0xFFF4F1EA);
    final n = Offset(-dir.y, dir.x) * 0.09;
    for (final t in const [0.25, 0.35, 0.45]) {
      final c = Offset.lerp(butt, shaftEnd, t)!;
      canvas.drawLine(c - n, c + n, wrap);
    }
    // Uç (keçe)
    final side = Offset(-dir.y, dir.x) * 0.2;
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(shaftEnd.dx + side.dx, shaftEnd.dy + side.dy)
      ..lineTo(shaftEnd.dx - side.dx, shaftEnd.dy - side.dy)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFB8C0CC));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.05
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF5B6270),
    );
  }
}

/// Tüm noktaları entegre eder ve kısıtları çözer.
void stepPhysics(List<Fighter> fighters, double h) {
  for (final f in fighters) {
    f.applyMuscles(h);
  }
  final g = Vector2(0, kGravity * h * h);
  for (final f in fighters) {
    for (final p in f.points) {
      final v = p.stepVel..scale(0.995);
      p.old.setFrom(p.pos);
      p.pos
        ..add(v)
        ..add(g);
    }
  }
  for (var i = 0; i < 8; i++) {
    for (final f in fighters) {
      for (final s in f.sticks) {
        s.solve();
      }
      for (final p in f.points) {
        _bounds(p);
      }
    }
    // Gövdeler birbirinin içinden geçmesin
    for (var a = 0; a < fighters.length; a++) {
      for (var b = a + 1; b < fighters.length; b++) {
        for (final pa in [fighters[a].hip, fighters[a].head]) {
          for (final pb in [fighters[b].hip, fighters[b].head]) {
            final d = pb.pos - pa.pos;
            final dist = d.length;
            final minD = pa.radius + pb.radius;
            if (dist > 1e-6 && dist < minD) {
              final off = d * ((minD - dist) / dist * 0.5);
              pa.pos.sub(off);
              pb.pos.add(off);
            }
          }
        }
      }
    }
  }
  // Zemin sürtünmesi (ayaktayken ayaklar kaslarla yönetilir)
  for (final f in fighters) {
    for (final p in f.points) {
      if (f.alive && (identical(p, f.footL) || identical(p, f.footR))) continue;
      if (p.pos.y + p.radius > -0.02) p.old.x += (p.pos.x - p.old.x) * 0.15;
    }
  }
}

void _bounds(VPoint p) {
  if (p.pos.y + p.radius > 0) p.pos.y = -p.radius;
  final lim = kArenaHalfWidth - p.radius;
  if (p.pos.x < -lim) p.pos.x = -lim;
  if (p.pos.x > lim) p.pos.x = lim;
}
