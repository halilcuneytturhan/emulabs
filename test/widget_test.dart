import 'package:flame/components.dart' show Vector2;
import 'package:emo_minigames/games/duel/fighter.dart';
import 'package:emo_minigames/main.dart';
import 'package:emo_minigames/wool/wool_style.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Ana menü açılır', (tester) async {
    await tester.pumpWidget(const EmoMiniGamesApp());
    expect(find.text('Yün Düellosu'), findsOneWidget);
  });

  test('Dövüşçü ayakta durur, nakavt olunca yere düşer', () {
    final f = Fighter(kCharacters[0], 0, 1);
    final other = Fighter(kCharacters[1], 8, -1);
    const h = 1 / 120;
    for (var i = 0; i < 240; i++) {
      f.updateFrame(h, other);
      stepPhysics([f, other], h);
    }
    expect(f.head.pos.y, lessThan(f.hip.pos.y - 0.8), reason: 'kafa kalçanın üstünde olmalı');
    expect(f.hip.pos.y, closeTo(-1.35, 0.3));

    f.hp = 0;
    f.knock(Vector2(10, -8), h, spin: 8);
    for (var i = 0; i < 480; i++) {
      stepPhysics([f, other], h);
    }
    expect(f.head.pos.y, greaterThan(-1.3), reason: 'nakavt olunca kafa yere yakın olmalı');
  });
}
