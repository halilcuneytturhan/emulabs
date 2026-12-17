import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show KeyEventResult;

import '../../wool/wool_style.dart';
import 'fighter.dart';

enum DuelPhase { intro, fight, roundOver, matchOver }

@immutable
class DuelHud {
  const DuelHud({
    this.playerHp = Fighter.maxHp,
    this.enemyHp = Fighter.maxHp,
    this.playerWins = 0,
    this.enemyWins = 0,
    this.banner,
    this.matchOver = false,
    this.playerWon = false,
  });

  final int playerHp;
  final int enemyHp;
  final int playerWins;
  final int enemyWins;
  final String? banner;
  final bool matchOver;
  final bool playerWon;
}

/// "Yün Düellosu": 3'te 2 alan kazanır. Rakibi mızrakla 3 kez vuran raundu alır.
class DuelGame extends FlameGame with KeyboardEvents {
  DuelGame({required this.playerLook, required this.enemyLook, int? seed})
      : _rng = math.Random(seed);

  final CharacterLook playerLook;
  final CharacterLook enemyLook;
  final math.Random _rng;

  static const int winsNeeded = 2;
  static const double h = 1 / 120;

  final ValueNotifier<DuelHud> hud = ValueNotifier(const DuelHud());

  late Fighter player;
  late Fighter enemy;
  final List<_Fluff> _fluff = [];

  DuelPhase phase = DuelPhase.intro;
  double _phaseTime = 0;
  double _acc = 0;
  int round = 1;
  int playerWins = 0;
  int enemyWins = 0;

  // Dokunmatik / klavye girdisi
  bool leftHeld = false;
  bool rightHeld = false;

  // Yapay zekâ durumu
  double _aiThink = 0;
  double _aiMove = 0;
  double _aiAttackDelay = 0.8;

  @override
  Color backgroundColor() => const Color(0xFFBFE6F5);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..position = Vector2(0, -6)
      ..anchor = Anchor.center;
    _fitCamera(size);
    world.add(_ArenaRenderer(this));
    _resetRound();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (isLoaded) _fitCamera(size);
  }

  /// Arenanın tamamı (30x17 m) her ekran oranında görünsün.
  void _fitCamera(Vector2 size) {
    if (size.x <= 0 || size.y <= 0) return;
    camera.viewfinder.zoom = math.min(size.x / 31, size.y / 17);
  }

  void _resetRound() {
    player = Fighter(playerLook, -5, 1);
    enemy = Fighter(enemyLook, 5, -1);
    _fluff.clear();
    phase = DuelPhase.intro;
    _phaseTime = 0;
    _aiAttackDelay = 0.8;
    _publish(banner: 'RAUNT $round');
  }

  void restartMatch() {
    round = 1;
    playerWins = 0;
    enemyWins = 0;
    _resetRound();
  }

  void _publish({String? banner}) {
    hud.value = DuelHud(
      playerHp: player.hp,
      enemyHp: enemy.hp,
      playerWins: playerWins,
      enemyWins: enemyWins,
      banner: banner,
      matchOver: phase == DuelPhase.matchOver,
      playerWon: playerWins >= winsNeeded,
    );
  }

  // ------------------------------------------------------------ Girdiler

  void setLeft(bool v) => leftHeld = v;
  void setRight(bool v) => rightHeld = v;

  void jump() {
    if (phase == DuelPhase.fight) player.jumpRequested = true;
  }

  void attack() {
    if (phase == DuelPhase.fight) player.requestAttack();
  }

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    leftHeld = keysPressed.contains(LogicalKeyboardKey.arrowLeft) || keysPressed.contains(LogicalKeyboardKey.keyA);
    rightHeld =
        keysPressed.contains(LogicalKeyboardKey.arrowRight) || keysPressed.contains(LogicalKeyboardKey.keyD);
    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.arrowUp ||
          event.logicalKey == LogicalKeyboardKey.keyW) {
        jump();
      }
      if (event.logicalKey == LogicalKeyboardKey.space ||
          event.logicalKey == LogicalKeyboardKey.keyJ) {
        attack();
      }
    }
    return KeyEventResult.handled;
  }

  // ------------------------------------------------------------ Döngü

  @override
  void update(double dt) {
    super.update(dt);
    dt = math.min(dt, 1 / 20);
    _phaseTime += dt;

    switch (phase) {
      case DuelPhase.intro:
        if (_phaseTime > 1.3 && hud.value.banner != 'SAVAŞ!') _publish(banner: 'SAVAŞ!');
        if (_phaseTime > 1.9) {
          phase = DuelPhase.fight;
          _publish();
        }
      case DuelPhase.fight:
        player.moveInput = (rightHeld ? 1.0 : 0.0) - (leftHeld ? 1.0 : 0.0);
        _updateAi(dt);
      case DuelPhase.roundOver:
        player.moveInput = 0;
        if (enemy.alive) enemy.moveInput = 0;
        if (_phaseTime > 2.4) {
          if (playerWins >= winsNeeded || enemyWins >= winsNeeded) {
            phase = DuelPhase.matchOver;
            _publish(banner: playerWins >= winsNeeded ? 'KAZANDIN!' : 'KAYBETTİN');
          } else {
            round++;
            _resetRound();
          }
        }
      case DuelPhase.matchOver:
        break;
    }

    player.updateFrame(dt, enemy);
    enemy.updateFrame(dt, player);

    _acc += dt;
    while (_acc >= h) {
      stepPhysics([player, enemy], h);
      _acc -= h;
    }

    if (phase == DuelPhase.fight) _checkHits();
    _updateFluff(dt);
  }

  void _updateAi(double dt) {
    final me = enemy;
    final dx = player.hip.pos.x - me.hip.pos.x;
    final dist = dx.abs();
    _aiThink -= dt;
    if (_aiThink <= 0) {
      _aiThink = 0.15 + _rng.nextDouble() * 0.25;
      if (dist > 3.6) {
        _aiMove = dx.sign;
      } else if (dist < 2.3) {
        _aiMove = -dx.sign;
      } else {
        _aiMove = _rng.nextDouble() < 0.3 ? (_rng.nextBool() ? 1 : -1) : 0;
      }
      if (_rng.nextDouble() < 0.06) me.jumpRequested = true;
      // Oyuncu saldırıyorsa bazen geri kaç
      if (player.attackTime >= 0 && dist < 3.8 && _rng.nextDouble() < 0.35) {
        _aiMove = -dx.sign;
      }
    }
    me.moveInput = _aiMove;
    _aiAttackDelay -= dt;
    if (dist < 3.9 && _aiAttackDelay <= 0) {
      me.requestAttack();
      _aiAttackDelay = 0.55 + _rng.nextDouble() * 0.9;
    }
  }

  void _checkHits() {
    // Mızraklar çarpışırsa: savuşturma
    if (player.isThrusting &&
        enemy.isThrusting &&
        !player.hitLanded &&
        !enemy.hitLanded &&
        player.spearTip.distanceTo(enemy.spearTip) < 0.9) {
      player.hitLanded = true;
      enemy.hitLanded = true;
      player.knock(Vector2(-player.facing * 6, -3), h);
      enemy.knock(Vector2(-enemy.facing * 6, -3), h);
      final mid = (player.spearTip + enemy.spearTip)..scale(0.5);
      _burst(mid, const Color(0xFFFFF3B0), 10);
      return;
    }
    for (final (a, b) in [(player, enemy), (enemy, player)]) {
      if (!a.alive || !b.alive || !a.isThrusting || a.hitLanded) continue;
      final tip = a.spearTip;
      final hitHead = tip.distanceTo(b.head.pos) < b.head.radius + 0.15;
      final hitBody = tip.distanceTo(b.hip.pos) < b.hip.radius + 0.15;
      if (!hitHead && !hitBody) continue;
      a.hitLanded = true;
      b.hp -= hitHead ? 2 : 1;
      if (b.hp < 0) b.hp = 0;
      b.hurtFlash = 1;
      _burst(tip, b.look.color, 14);
      _burst(tip, const Color(0xFFF7F3EA), 8);
      if (b.alive) {
        b.knock(Vector2(a.facing * 7, -5), h);
      } else {
        b.moveInput = 0;
        b.knock(Vector2(a.facing * 13, -11), h, spin: a.facing * 10);
        _burst(b.hip.pos, b.look.color, 24);
        if (identical(a, player)) {
          playerWins++;
        } else {
          enemyWins++;
        }
        phase = DuelPhase.roundOver;
        _phaseTime = 0;
        _publish(banner: 'NAKAVT!');
        return;
      }
      _publish();
    }
  }

  // ------------------------------------------------------------ Yün parçacıkları

  void _burst(Vector2 at, Color color, int count) {
    for (var i = 0; i < count; i++) {
      final a = _rng.nextDouble() * math.pi * 2;
      final s = 2 + _rng.nextDouble() * 6;
      _fluff.add(_Fluff(
        at.clone(),
        Vector2(math.cos(a) * s, math.sin(a) * s - 3),
        color,
        0.08 + _rng.nextDouble() * 0.12,
        0.8 + _rng.nextDouble() * 0.8,
      ));
    }
  }

  void _updateFluff(double dt) {
    for (final f in _fluff) {
      f.vel
        ..scale(math.pow(0.15, dt).toDouble())
        ..y += 4 * dt;
      f.pos.add(f.vel * dt);
      f.life -= dt;
    }
    _fluff.removeWhere((f) => f.life <= 0);
  }

  void renderScene(Canvas canvas) {
    player.render(canvas);
    enemy.render(canvas);
    for (final f in _fluff) {
      final alpha = (f.life / f.maxLife).clamp(0.0, 1.0);
      final c = Offset(f.pos.x, f.pos.y);
      final p = Paint()..color = f.color.withValues(alpha: alpha);
      canvas.drawCircle(c, f.size, p);
      canvas.drawCircle(c + Offset(f.size * 0.7, 0), f.size * 0.7, p);
      canvas.drawCircle(c - Offset(f.size * 0.5, f.size * 0.5), f.size * 0.6, p);
    }
  }

}

class _Fluff {
  _Fluff(this.pos, this.vel, this.color, this.size, this.life) : maxLife = life;
  final Vector2 pos;
  final Vector2 vel;
  final Color color;
  final double size;
  double life;
  final double maxLife;
}

/// Arka plan (örgü halı, keçe tepeler, yumak direkler) + sahne.
class _ArenaRenderer extends Component {
  _ArenaRenderer(this.game);

  final DuelGame game;
  final KnitTexture _carpet =
      KnitTexture(const Rect.fromLTRB(-40, 0, 40, 14), cellW: 0.5, cellH: 0.38);

  @override
  void render(Canvas canvas) {
    // Gökyüzü
    canvas.drawRect(
      const Rect.fromLTRB(-60, -40, 60, 0),
      Paint()
        ..shader = Gradient.linear(
          const Offset(0, -18),
          const Offset(0, 0),
          const [Color(0xFF9ED8F0), Color(0xFFDDF4EA)],
        ),
    );
    // Uzak keçe tepeler
    for (final (x, r, c) in const [
      (-16.0, 6.0, Color(0xFF8FD18A)),
      (-6.0, 4.5, Color(0xFF7CC47A)),
      (5.0, 5.5, Color(0xFF8FD18A)),
      (15.0, 4.0, Color(0xFF7CC47A)),
    ]) {
      canvas.drawCircle(Offset(x, 1.5), r, Paint()..color = c);
    }
    // Örgü halı zemin
    const ground = Rect.fromLTRB(-60, 0, 60, 20);
    canvas.drawRect(ground, Paint()..color = const Color(0xFF5DBB63));
    _carpet.paint(canvas, const Color(0xFF5DBB63), width: 0.08);
    canvas.drawRect(
      const Rect.fromLTRB(-60, 0, 60, 0.25),
      Paint()..color = const Color(0xFF3E9A49),
    );
    // Arena sınırı: yumak direkler
    for (final x in const [-kArenaHalfWidth - 0.6, kArenaHalfWidth + 0.6]) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, -3.2),
        Paint()
          ..strokeWidth = 0.35
          ..color = const Color(0xFFB07A45),
      );
      final ball = Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 0.7));
      canvas.save();
      canvas.translate(x, -3.6);
      paintWoolShape(canvas, ball, const Color(0xFFE85D8A), fine: true);
      canvas.restore();
    }
    game.renderScene(canvas);
  }
}
