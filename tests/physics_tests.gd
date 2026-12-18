extends SceneTree
## Yeni mini oyunların FİZİK doğrulaması (ekran gerekmez, headless çalışır).
## Çalıştır: godot --headless --script res://tests/physics_tests.gd

var _count := 0
var _fails := 0


func check(cond: bool, msg: String) -> void:
	_count += 1
	if not cond:
		_fails += 1
		print("FAIL: ", msg)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _make(path: String, auto := true) -> MiniGame:
	var g: MiniGame = load(path).new()
	g.player_look = Plush.player_look(0)
	g.rival_look = Plush.LOOKS[1]
	g.autopilot = auto
	root.add_child(g)
	return g


func _init() -> void:
	Profile.owned_looks = []
	await _bowling()
	await _stack()
	await _rope()
	await _yarnwar()
	await _memory()
	await _hide()
	print("FİZİK: %d kontrol, %d hata" % [_count, _fails])
	quit(1 if _fails > 0 else 0)


func _bowling() -> void:
	var g := _make("res://scripts/game_bowling.gd")
	g.phase = MiniGame.Phase.PLAY
	await _frames(5)
	# Tam güç, ortadan: lobutların çoğunu devirmeli
	g._aim = 0.0
	g._power = 1.0
	g._begin_turn()
	g._aim = 0.0
	g._power = 1.0
	g._launch()
	var n := 0
	while g.state == "roll" and n < 900:
		await _frames(1)
		n += 1
	check(g.state == "result", "boling: atış sonuçlanmadı")
	check(g.scores[g._cur()] >= 6, "boling: tam güç merkez atış en az 6 lobut devirmeli (%d)" % g.scores[g._cur()])
	g.queue_free()
	# Oluğa giden top: 0 lobut
	var g2 := _make("res://scripts/game_bowling.gd")
	g2.phase = MiniGame.Phase.PLAY
	await _frames(5)
	g2._begin_turn()
	g2._aim = 3.9
	g2._power = 0.8
	g2._launch()
	n = 0
	while g2.state == "roll" and n < 900:
		await _frames(1)
		n += 1
	check(g2.scores[g2._cur()] <= 1, "boling: oluğa giden top lobut devirmemeli (%d)" % g2.scores[g2._cur()])
	g2.queue_free()


func _stack() -> void:
	var g := _make("res://scripts/game_stack.gd", false)
	g.phase = MiniGame.Phase.PLAY
	await _frames(70)
	var t = g.towers[0]
	check(t.crane.visible, "pasta: blok belirmedi (wait=%.2f dropped=%d phase=%d)" % [t.wait, t.dropped, g.phase])
	# Vinç tam kulenin üstündeyken bırak
	g._t = -t.phase
	g._tick(0.0)
	t.crane.global_position.x = t.x
	g._drop(t)
	await _frames(150)
	g._measure(t)
	check(t.blocks.size() == 1, "pasta: blok oluşmadı")
	check(absf(t.blocks[0].global_position.x - t.x) < 0.5, "pasta: blok pedestalda durmalı")
	check(t.height > 0.4 and t.height < 0.7, "pasta: tek blok yüksekliği ~0.5 olmalı (%.2f)" % t.height)
	check(t.blocks[0].linear_velocity.length() < 0.3, "pasta: blok yerleşmeli")
	# Pedestalın çok dışına düşen blok sayılmamalı
	var b := RigidBody3D.new()
	g.add_child(b)
	b.global_position = Vector3(t.x + 6.0, 3.0, 0)
	t.blocks.append(b)
	g._measure(t)
	check(t.height < 0.7, "pasta: dışarı düşen blok yüksekliğe sayılmamalı")
	g.queue_free()


func _rope() -> void:
	var g := _make("res://scripts/game_rope.gd")
	await _frames(90)   # INTRO fazı: ip dönmez, karakterler yerleşir
	var f: Fighter = g.fighters[1]
	check(f.grounded, "ip: karakter yerde durmalı")
	# Havada olan kurtulur, yerdeki takılır
	g.fighters[2].torso.global_position.y += 2.5
	await _frames(3)
	g._ground_pass()
	check(not g._out.has(g.fighters[2]), "ip: havadaki karakter takılmamalı")
	check(g._out.has(f), "ip: yerdeki karakter takılmalı")
	g.queue_free()


func _yarnwar() -> void:
	var g := _make("res://scripts/game_yarnwar.gd")
	g.phase = MiniGame.Phase.PLAY
	g.set_physics_process(false)   # botlar karışmasın; yumakları elle ilerlet
	await _frames(40)
	var me: Fighter = g.fighters[0]
	var foe: Fighter = g.fighters[2]
	var foe2: Fighter = g.fighters[3]
	# Rakipler sabit dursun
	for f in [foe, foe2]:
		f.torso.freeze = true
	g._cd[me] = 0.0
	var before: int = g.hp[foe] + g.hp[foe2]
	g.spread_scale = 0.0   # balistik doğruluk: sapmasız
	g._throw(me)
	check(g._balls.size() == 1, "yumak: yumak fırlatılmadı")
	var n := 0
	while g._balls.size() > 0 and n < 200:
		await _frames(1)
		g._update_balls(1.0 / 60.0)
		n += 1
	var after: int = g.hp[foe] + g.hp[foe2]
	check(after == before - 1, "yumak: yay çizen yumak sabit hedefe isabet etmeli (%d -> %d)" % [before, after])
	g.queue_free()


func _memory() -> void:
	var g := _make("res://scripts/game_memory.gd")
	g.phase = MiniGame.Phase.PLAY
	await _frames(5)
	g._seq = [0, 2, 1]
	var f: Fighter = g.fighters[1]
	g._press(f, 0)
	check(g._progress[f] == 1, "hafıza: doğru düğme ilerletmeli")
	g._press(f, 3)
	check(g._out.has(f), "hafıza: yanlış düğme elemeli")
	check(g._next_pad() != g._seq[-1], "hafıza: art arda aynı düğme gelmemeli")
	g.queue_free()


func _hide() -> void:
	var g := _make("res://scripts/game_hide.gd")
	g.phase = MiniGame.Phase.PLAY
	await _frames(60)
	check(g._props.size() >= 18, "saklambaç: yeterli eşya yok (%d)" % g._props.size())
	var f: Fighter = g.hiders[1]
	g._hide_as(f, "ball")
	check(g._disguise.has(f) and not f.visible, "saklambaç: saklanan görünmez olmalı")
	g._catch(f)
	check(g._caught.has(f) and f.popped and f.visible, "saklambaç: yakalanan patlamalı")
	g.queue_free()
