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
	await _rush()
	await _walls()
	await _reach()
	await _shots()
	await _feet()
	await _seen()
	await _loopholes()
	await _duel_cam()
	await _look()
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
	check(g.hiders.size() == 3 and g.crew.size() == 4 and not g.hiders.has(g.seeker) and g.crew.has(g.seeker), "saklambaç: avcı oyunculardan biri olmalı")
	check(g._props.size() >= 18, "saklambaç: yeterli eşya yok (%d)" % g._props.size())
	var f: Fighter = g.hiders[1]
	g._hide_as(f, "ball")
	check(g._disguise.has(f) and not f.visible, "saklambaç: saklanan görünmez olmalı")
	g._catch(f)
	check(g._caught.has(f) and f.popped and f.visible, "saklambaç: yakalanan patlamalı")
	g.queue_free()
	for role in [0, 1]:   # 0: avcı benim, 1: saklananım
		var h: MiniGame = load("res://scripts/game_hide.gd").new()
		h.player_look = Plush.player_look(0)
		h.rival_look = Plush.LOOKS[1]
		h.hunter = role
		root.add_child(h)
		h.set_physics_process(false)
		h.phase = MiniGame.Phase.PLAY
		var mate: Fighter = h.hiders[-1]
		h._hide_as(mate, "ball")
		var tags: Array = h._disguise[mate].find_children("*", "Label3D", true, false)
		check(tags.size() == (0 if role == 0 else 1), "saklambaç: yeri yalnız saklananlar görmeli")
		h._tick(0.01)
		check((h.hud._blind != null and h.hud._blind.visible) == (role == 0), "saklambaç: sayarken yalnız avcının gözü kapanmalı")
		if role == 0:
			h.seeker.torso.global_position = h._disguise[mate].position + Vector3(1.2, 1.0, 0)
			h._on_action()
			check(h._caught.is_empty(), "saklambaç: sayım bitmeden yakalandı")
			h._t = h.COUNT_SECS
			var far := func(p) -> float: return h.hiders.map(func(o): return p.pos.distance_to(h._disguise[o].position if h._disguise.has(o) else o.center())).min()
			var lone: Dictionary = h._props[0]   # yakınında oyuncu olmayan eşya
			for p in h._props:
				if far.call(p) > far.call(lone):
					lone = p
			h.seeker.torso.global_position = lone.pos + Vector3(0.9, 1.0, 0)
			h.seeker.face_dir = Vector3.LEFT
			h._on_action()
			check(h._caught.is_empty() and h._grab_cd > 1.0, "saklambaç: gerçek eşya bekletmeli")
			for f2 in h.hiders.duplicate():
				h._grab_cd = 0.0
				var at: Vector3 = h._disguise[f2].position if h._disguise.has(f2) else f2.center()
				h.seeker.torso.global_position = Vector3(at.x + 0.6, 1.0, at.z)   # elinin tam altında: yanına düşen eşya seçilmesin
				h._on_action()
			check(h._caught.size() == 3 and h.phase == MiniGame.Phase.OVER and h.medal == 0, "saklambaç: herkesi bulan avcı kazanmalı (%d)" % h._caught.size())
		h.queue_free()


## Yarışta biri bitirince süre 10 saniyeye iner ve adı yazar.
func _rush() -> void:
	for id in ["race", "course"]:
		var g := _make("res://scripts/game_%s.gd" % id, false)
		await _frames(5)
		g.phase = MiniGame.Phase.PLAY
		if id == "race":
			g.karts[1].progress = g.LAPS * g._total + 1.0
		else:
			g.fighters[1].torso.global_position = Vector3(0, 1.0, g.finish_z - 1.0)
		await _frames(30)
		check(g.phase == MiniGame.Phase.PLAY and g.time_left < 10.0 and g.time_left > 9.0, "%s: süre 10 saniyeye inmedi (%.1f)" % [id, g.time_left])
		check(g.hud._rush.visible and g.hud._rush.text == "10", id + ": geri sayım görünmüyor")
		check(g.hud.find_children("*", "PanelContainer", true, false).filter(func(p): return p.has_meta("finish")).size() == 1, id + ": bitiren adı yazılmadı")
		await _frames(60 * 10)
		check(g.phase == MiniGame.Phase.OVER and not g.hud._rush.visible, id + ": sayım bitince yarış bitmedi")
		g.queue_free()


## Zıplayarak da koşsa kimse sahanın dışına çıkamaz, duvarın içine giremez.
func _walls() -> void:
	var lim := {"football": Vector2(25.3, 13.0), "blaster": Vector2(18.0, 18.0), "mystery": Vector2(18.0, 14.0),
		"shield": Vector2(15.2, 15.2), "hide": Vector2(15.0, 15.0), "yarnwar": Vector2(12.7, 7.7),
		"memory": Vector2(11.0, 11.0), "rope": Vector2(7.0, 1.7)}
	var probe := CapsuleShape3D.new()
	probe.radius = 0.4
	probe.height = 1.3
	for id in lim:
		var g := _make("res://scripts/game_%s.gd" % id, false)
		await _frames(20)
		g.set_physics_process(false)
		var f: Fighter = (g.crew if id == "hide" else g.fighters)[0]
		for o in g.get_children():
			if o is Fighter and o != f:
				o.torso.collision_layer = 0
				o.torso.freeze = true
		var home := f.center()
		var far := Vector2.ZERO
		var inside := 0
		var crossed := false
		for k in 12:
			f.torso.global_position = home
			f.torso.linear_velocity = Vector3.ZERO
			var d := Vector3(sin(k * TAU / 12), 0, cos(k * TAU / 12))
			for t in 330:
				f.move_input = d
				if t % 40 == 0:
					f.jump_requested = true
				await _frames(1)
				var c := f.center()
				far = Vector2(maxf(far.x, absf(c.x)), maxf(far.y, absf(c.z)))
				crossed = crossed or (id == "yarnwar" and c.x > 0.0)
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = probe
				q.transform = f.torso.global_transform
				q.collision_mask = Fighter.LAYER_WORLD
				if not g.get_world_3d().direct_space_state.intersect_shape(q).is_empty():
					inside += 1
		check(far.x < lim[id].x and far.y < lim[id].y, "%s: oyuncu sahadan çıktı (%s)" % [id, far])
		check(inside == 0, "%s: oyuncu duvarın içinde (%d kare)" % [id, inside])
		check(not crossed, "yumak: oyuncu ağdan geçti")
		g.queue_free()
		await _frames(2)


## Futbolda uzaktan vurulamaz, yakından vurulur.
func _reach() -> void:
	var g := _make("res://scripts/game_football.gd", false)
	await _frames(60)
	g.set_physics_process(false)
	var f: Fighter = g.fighters[0]
	for far in [true, false]:
		g.ball.linear_velocity = Vector3.ZERO
		g.ball.global_position = Vector3(f.center().x + (2.6 if far else 1.7), 0.85, f.center().z)
		check(g._kick(f) == not far, "futbol: şut mesafesi yanlış (uzak=%s)" % far)
	g.queue_free()
	await _frames(2)


## Duvara dayanıp atılan ponpon ve mızrak arkadakine değmez; açıkta değer.
func _shots() -> void:
	for style in ["pom", "spear"]:
		for wall in [true, false]:
			var w := Node3D.new()
			root.add_child(w)
			var fs: Array = []
			for z in [0.0, -3.0]:
				var f := Fighter.new().setup(Plush.LOOKS[0], Vector3(0, 0, z), Vector3.FORWARD)
				f.armed = false
				w.add_child(f)
				f.torso.freeze = true
				fs.append(f)
			if wall:
				var b := StaticBody3D.new()
				var cs := CollisionShape3D.new()
				var sh := BoxShape3D.new()
				sh.size = Vector3(6, 6, 1.4)
				cs.shape = sh
				b.add_child(cs)
				w.add_child(b)
				b.position = Vector3(0, 1, -1.4)
			await _frames(3)
			var hits := [0]
			var s := SpearShot.new().setup(fs[0], fs[0].center() + Vector3(0, 0, -1.4), Vector3(0, 0, -30), fs)
			s.style = style
			s.hit.connect(func(_a, _b, _c, _d): hits[0] += 1)
			w.add_child(s)
			await _frames(30)
			check(hits[0] == (0 if wall else 1), "%s: duvar=%s isabet=%d" % [style, wall, hits[0]])
			w.queue_free()
			await _frames(2)


## Bacağın ayakkabı dahil en alçak noktası.
## Oyuncu her oyunda kendi okunu görür; futbolda duvar ve kale onu kameradan saklamaz.
func _seen() -> void:
	for n in ["blaster", "bowling", "course", "football", "hide", "memory", "mystery", "race", "rope", "shield", "sweeper", "tiles", "tower", "yarnwar"]:
		var m := _make("res://scripts/game_%s.gd" % n)
		await _frames(3)
		if n == "bowling":
			m._begin_turn()
		check(m.find_children("Ok", "Sprite3D", true, false).size() == 1, n + ": oyuncunun oku yok")
		if n == "hide":   # kart 3-2-1 boyunca durur, oyun başlayınca gider
			await _frames(200)
			check(m.phase == MiniGame.Phase.INTRO and m.hud._goal.visible, "nasıl kazanılır kartı sayım bitmeden gitti")
			await _frames(70)
			check(m.phase == MiniGame.Phase.PLAY and not m.hud._goal.visible, "nasıl kazanılır kartı oyun başlayınca gitmedi")
		m.free()
		await _frames(1)
	var g := _make("res://scripts/game_football.gd", false)
	await _frames(2)
	g.set_physics_process(false)
	var f: Fighter = g.fighters[0]
	f.torso.freeze = true
	for at in [Vector3(0, 1.2, 12.4), Vector3(19, 1.2, 12.4), Vector3(-19, 1.2, -12), Vector3(24, 1.2, 5.5), Vector3(-24, 1.2, 5.5), Vector3(24, 1.2, 0)]:
		f.torso.global_position = at
		g.ball.freeze = true
		g.ball.global_position = at + Vector3(0, 0, -1)
		g._update_camera(1.0, true)
		var eye: Vector3 = g.cam.global_position
		for mi in g.find_children("*", "MeshInstance3D", true, false):
			if f.is_ancestor_of(mi) or not (mi.mesh is BoxMesh) or mi.mesh.size.y < 0.15:
				continue
			var mat: Material = mi.material_override if mi.material_override else mi.mesh.surface_get_material(0)
			if mat is BaseMaterial3D and mat.transparency != 0:
				continue
			check(mi.global_transform.affine_inverse() * eye != Vector3.ZERO and not mi.get_aabb().intersects_segment(mi.to_local(eye), mi.to_local(at)), "futbol: %s noktasında oyuncu duvarın arkasında kalıyor" % at)
	g.free()


func _sole(leg: Node3D) -> float:
	var y := INF
	for m in leg.find_children("*", "MeshInstance3D", true, false):
		if m.mesh is BoxMesh:
			for i in 8:
				y = minf(y, (m.global_transform * m.mesh.get_aabb().get_endpoint(i)).y)
	return y


## Karakter inince yaylanır ama ayağı zemine (ya da üstüne bastığı süse) girmez.
func _feet() -> void:
	var w := Node3D.new()
	root.add_child(w)
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(200, 1, 20)
	cs.shape = bs
	ground.add_child(cs)
	ground.position.y = -0.5
	w.add_child(ground)
	var all := []
	var shoes := [""] + Shop.of_slot("shoes").map(func(x): return x.id)
	for i in shoes.size():
		var look: Dictionary = Plush.LOOKS[i % Plush.LOOKS.size()].duplicate()
		look["outfit"] = {"shoes": shoes[i]}
		var at := Vector3(-30 + i * 5.0, 0, 0)
		var pad := Plush.add_mesh(w, Plush.cylinder(1.6, 0.2), Plush.wool(Color.WHITE), at + Vector3(0, 0.1, 0))
		Fighter.step_on(pad)
		var f := Fighter.new().setup(look, at, Vector3.BACK)
		f.armed = false
		w.add_child(f)
		all.append(f)
	var deep := -INF
	var dip := INF
	var top := 0.0
	await _frames(3)   # zemin fizik alanına ilk karede giriyor
	for n in 300:
		await _frames(1)
		for f: Fighter in all:
			if n == 60 or n == 150:
				f.jump_requested = true
			f.move_input = Vector3(0, 0, 1) if n > 200 else Vector3.ZERO
			var flat := Vector2(f.center().x - f.spawn.x, f.center().z).length()
			for leg in f.limbs.filter(func(b): return b.get_meta("is_leg")):
				var on_pad := flat < 0.8
				deep = maxf(deep, (0.2 if on_pad else 0.0) - _sole(leg))
			if n > 60:
				dip = minf(dip, f.center().y)
				top = maxf(top, f.center().y)
	check(deep <= 0.02, "ayak zemine giriyor: %.2f" % deep)
	check(top > Fighter.STAND_HEIGHT + 0.6, "zıplama kısaldı: %.2f" % top)
	check(dip < Fighter.STAND_HEIGHT - 0.12, "inişte yaylanma kayboldu: %.2f" % dip)
	check(dip > 0.9, "gövde inişte yere vuruyor: %.2f" % dip)
	w.queue_free()
	# Fiziksiz gösterim karakteri ve kürsüdeki dans
	var d = load("res://scripts/winner.gd").new()
	for champ in [true, false]:
		var p: Dictionary = d._make_plush(Plush.LOOKS[0], Vector3(0, 2, 0), false)
		var worst := -INF
		for n in 400:
			if champ:
				d._dance(p, n * 0.02)
			else:
				d._clap(p, n * 0.02)
			for leg: Node3D in p.legs:
				for m in leg.get_children():
					if m.mesh is BoxMesh:
						for i in 8:
							worst = maxf(worst, 2.08 - (p.root.transform * (leg.transform * (m.transform * m.mesh.get_aabb().get_endpoint(i)))).y)
		check(worst <= 0.0, "kürsüde ayak gömülüyor: %.2f" % worst)
	d.free()


## Oynanıştaki açıklar: kuralı boşa çıkaran yerler ve hak edilmeden gelen madalyalar.
func _loopholes() -> void:
	# Karolar: olduğu yerde zıplayan karoda sonsuza dek kalamaz
	var t := _make("res://scripts/game_tiles.gd", false)
	await _frames(3)
	t.phase = MiniGame.Phase.PLAY
	for i in range(1, 4):
		t._out.append(t.fighters[i])
	var f: Fighter = t.fighters[0]
	var n := 0
	while f.center().y > 6.0 and n < 600:
		f.jump_requested = true
		await _frames(1)
		n += 1
	check(n < 600, "karolar: zıplayıp duran oyuncunun karosu düşmüyor")
	t.queue_free()
	# Şiş: ortadaki makaranın üstüne çıkılamaz
	var s := _make("res://scripts/game_sweeper.gd", false)
	await _frames(3)
	s.phase = MiniGame.Phase.PLAY
	s.set_physics_process(false)
	f = s.fighters[0]
	f.torso.global_position = Vector3(0, 1.4, 3.0)
	f.torso.linear_velocity = Vector3(0, 7.5, -3.5)
	f.move_input = Vector3(0, 0, -0.6)
	await _frames(90)
	check(f.center().y < 2.0, "şiş: makaranın üstünde şişin değmediği yer var (%s)" % f.center())
	s.queue_free()
	# Hafıza: zıplayarak inmek basıştır; üstünde beklenen düğme kendiliğinden basılmaz
	var m := _make("res://scripts/game_memory.gd", false)
	await _frames(3)
	m.phase = MiniGame.Phase.PLAY
	m.set_physics_process(false)
	f = m.fighters[0]
	m._seq = [0, 2, 1]
	m._round = 1
	m._limit = 99.0
	f.torso.global_position = m._pads[1].global_position + Vector3.UP * 1.5
	await _frames(40)
	m._mode = "show"
	m._mt = 99.0
	m._tick(0.0)
	check(m._mode == "input", "hafıza: sıra oyuncuya geçmedi")
	m._input_tick(0.0)
	check(not m._out.has(f), "hafıza: üstünde durduğu düğme yüzünden elendi")
	f.torso.global_position = m._pads[0].global_position + Vector3.UP * 2.3
	f.torso.linear_velocity = Vector3.ZERO
	await _frames(1)
	m._input_tick(0.0)
	check(m._progress[f] == 0, "hafıza: havadayken düğme basılmış sayıldı")
	await _frames(60)
	m._input_tick(0.0)
	check(m._progress[f] == 1, "hafıza: zıplayıp üstüne inilen düğme sayılmadı")
	m.queue_free()
	# Yumak savaşı: yerde yuvarlanan yumak can götürmez
	var y := _make("res://scripts/game_yarnwar.gd", false)
	await _frames(3)
	y.phase = MiniGame.Phase.PLAY
	y.set_physics_process(false)
	await _frames(30)
	var foe: Fighter = y.fighters[2]
	y._fling(y.fighters[0], foe.center() + Vector3(0.4, -1.0, 0), Vector3.ZERO)
	y._update_balls(0.016)
	check(y.hp[foe] == 3, "yumak: yerdeki yumak can götürdü")
	y.queue_free()
	# Makasçı: iki yanlış suçlama bronz vermez; kurban seçiminde oyuncunun payı en fazla değildir
	var k := _make("res://scripts/game_mystery.gd", false)
	await _frames(3)
	k.guesses = 0
	check(k._medal_tier(false) == -1, "makasçı: hakkını harcayan bronz aldı")
	k.guesses = 1
	check(k._medal_tier(false) == 2, "makasçı: hayatta kalan bronz almalı")
	k.killer = k.fighters[5]
	for i in 6:
		k.fighters[i].alive = i in [0, 1, 5]
	k.fighters[0].torso.global_position = Vector3(-6, 1.3, 0)
	k.fighters[1].torso.global_position = Vector3(6, 1.3, 0)
	k.fighters[5].torso.global_position = Vector3(0, 1.3, 0)
	var mine := 0
	for i in 400:
		if k._pick_victim(k.killer) == k.fighters[0]:
			mine += 1
	check(mine > 60 and mine < 170, "makasçı: oyuncu 400 seçimin %d tanesinde kurban" % mine)
	k.queue_free()
	# Saklambaç: hiç saklanmadan yakalanan bronz almaz
	var h: MiniGame = load("res://scripts/game_hide.gd").new()
	h.player_look = Plush.player_look(0)
	h.rival_look = Plush.LOOKS[1]
	h.hunter = 1
	root.add_child(h)
	await _frames(3)
	h.phase = MiniGame.Phase.PLAY
	h._safe_for = 2.0
	check(h._medal_tier(false) == -1, "saklambaç: saklanmayan bronz aldı")
	h._hide_as(h.crew[0], "ball")
	check(h._medal_tier(false) == 2, "saklambaç: saklanan bronz almalı")
	h.queue_free()
	# Kule: rakiplerin gerisinde yerde duran gümüş almaz
	var w := _make("res://scripts/game_tower.gd", false)
	await _frames(3)
	for i in range(1, 4):
		w.fighters[i].torso.global_position = Vector3(0, 8.0 + i, 0)
	check(w._medal_tier(false) == -1, "kule: sonuncu gümüş aldı")
	w.queue_free()
	# Boling: çok yavaş atış lobutları silip süpüremez
	var b := _make("res://scripts/game_bowling.gd")
	b.phase = MiniGame.Phase.PLAY
	await _frames(5)
	b._begin_turn()
	b._aim = 0.0
	b._power = 0.0
	b._launch()
	n = 0
	while b.state == "roll" and n < 900:
		await _frames(1)
		n += 1
	check(b.scores[b._cur()] <= 5, "boling: en yavaş atış %d puan aldı" % b.scores[b._cur()])
	b.queue_free()


## Mızrak kamerası baş döndürmez: sağa sola koşunca, kaçınca az döner, rakip ekranda kalır.
func _duel_cam() -> void:
	for c in [["yakında yana", 6.0, Vector2(1, 0)], ["uzakta yana", 16.0, Vector2(1, 0)], ["kaçış", 8.0, Vector2(0.5, -1)], ["sağ-sol", 14.0, Vector2.ZERO]]:
		var g = load("res://scripts/duel.gd").new()
		g.player_look = Plush.LOOKS[0]
		g.enemy_look = Plush.LOOKS[1]
		root.add_child(g)
		await _frames(3)
		g.enemy.torso.global_position = g.player.torso.global_position + Vector3(0, 0, -c[1])
		g._update_camera(0.0, true)
		g.phase = g.Phase.FIGHT
		g._ai[g.enemy].attack = 99.0
		g._ai[g.enemy].think = 99.0
		var last: float = g.cam.global_rotation.y
		var total := 0.0
		var peak := 0.0
		var lost := 0
		for i in 300:
			g.hud.stick.vector = c[2] if c[2] != Vector2.ZERO else Vector2(1 if (i / 45) % 2 == 0 else -1, 0)
			await process_frame
			var d := absf(rad_to_deg(angle_difference(last, g.cam.global_rotation.y)))
			last = g.cam.global_rotation.y
			total += d
			peak = maxf(peak, d * 60.0)
			var e: Vector3 = g.enemy.center()
			if g.cam.is_position_behind(e) or not root.get_visible_rect().has_point(g.cam.unproject_position(e)):
				lost += 1
		check(total / 5.0 < 30.0 and peak < 70.0, "mızrak %s: kamera çok dönüyor (ortalama %.0f, en çok %.0f derece/sn)" % [c[0], total / 5.0, peak])
		check(lost < 30, "mızrak %s: rakip %d kare görünmedi" % [c[0], lost])
		g.free()
		await _frames(1)
	# Minder Kralı ve Düğme Avı: aynı kamera kendi hedefini gösterir, oyun boyunca sakin
	for m in ["minder", "dugme"]:
		var g = load("res://scripts/duel.gd").new()
		g.mode = m
		g.autopilot = true
		g.player_look = Plush.LOOKS[0]
		g.enemy_look = Plush.LOOKS[1]
		root.add_child(g)
		await _frames(3)
		g._rng.seed = 5
		g.phase = g.Phase.FIGHT
		var last: float = g.cam.global_rotation.y
		var total := 0.0
		var peak := 0.0
		for i in 600:
			await process_frame
			if not g.player.alive or not g.enemy.alive:
				g.player.hp = 3
				last = g.cam.global_rotation.y
				continue
			var d := absf(rad_to_deg(angle_difference(last, g.cam.global_rotation.y)))
			last = g.cam.global_rotation.y
			total += d
			peak = maxf(peak, d * 60.0)
		check(total / 10.0 < 50.0 and peak < 160.0, "%s: kamera çok dönüyor (ortalama %.0f, en çok %.0f derece/sn)" % [m, total / 10.0, peak])
		print("  %s kamera: ortalama %.0f, en çok %.0f derece/sn" % [m, total / 10.0, peak])
		Engine.time_scale = 1.0
		g.free()
		await _frames(1)
	# Araya rampa, blok ya da ağaç girmez (dibine yapışılan blok hariç)
	var a = load("res://scripts/duel.gd").new()
	a.player_look = Plush.LOOKS[0]
	a.enemy_look = Plush.LOOKS[1]
	root.add_child(a)
	await _frames(2)
	a.set_process(false)
	a.player.torso.freeze = true
	a.enemy.torso.freeze = true
	a.enemy.torso.global_position = Vector3(0, 1.2, 0)
	var props: Array = a.get_node("Arena").find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.mesh and m.get_aabb().size.y > 0.6 and m.get_aabb().size.x < 60.0)
	var hidden := []
	for k in 216:   # iç halka, rampaların önü ve kenar
		var at: Vector3 = Vector3(sin(TAU * k / 72.0), 0, cos(TAU * k / 72.0)) * [10.0, 25.0, 38.5][k / 72]
		var hit: Dictionary = a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 12.0, at - Vector3.UP, 1))
		at = hit.position + Vector3.UP * 1.2
		a.player.torso.global_position = at
		a._update_camera(0.0, true)
		for m in props:
			if m.get_aabb().intersects_segment(m.to_local(a.cam.global_position), m.to_local(at)):
				hidden.append(k)
				break
	check(hidden.size() <= 2, "mızrak: oyuncu blok ya da rampa arkasında kalıyor %s" % str(hidden))
	a.free()


## Kamerayı parmakla çevirme: dikey de döner, bırakınca kalır, çift dokununca başa gelir.
func _look() -> void:
	var g := _make("res://scripts/game_tiles.gd", false)
	await _frames(3)
	g.set_physics_process(false)
	g.set_process(false)
	var pad = g.hud.look
	pad.set_process(false)
	var f: Fighter = g.fighters[0]
	f.torso.freeze = true
	f.torso.global_position = Vector3(0, 1.3, 0)   # alt kat
	g._update_camera(1.0, true)
	var c := f.center()
	var h0: float = g.cam.global_position.y
	var d0: float = g.cam.global_position.distance_to(c)
	pad.size = Vector2(1560, 720)
	pad._begin(0)
	pad._turn(Vector2(200, -900))
	pad._end()
	for i in 120:
		pad._process(1.0 / 60.0)
	g._update_camera(1.0, true)
	var eye: Vector3 = g.cam.global_position
	check(eye.y < h0 - 6.0 and eye.y > c.y, "kamera aşağı inmiyor (%.1f -> %.1f)" % [h0, eye.y])
	check(absf(eye.distance_to(c) - d0) < 0.05, "kamera çevrilince karaktere uzaklığı değişti")
	check(pad.yaw != 0.0, "kamera bırakınca kendi kendine geri döndü")
	check(not g.cam.is_position_behind(c), "kamera çevrilince karakter arkada kaldı")
	# Joystick yukarı = ekranın yukarısı
	g.hud.stick.vector = Vector2(0, 1)
	check(g.player_move().dot((c - eye) * Vector3(1, 0, 1)) > 0.0 and absf(g.player_move().dot(g.cam.global_basis.x)) < 0.01, "çevrilen kamerada joystick yönü ekrana uymuyor")
	g.hud.stick.vector = Vector2.ZERO
	# Sınıra dayanan sürükleme birikmez
	var low: float = pad.pitch
	pad._turn(Vector2(0, 40))
	g._update_camera(1.0, true)
	check(pad.pitch > low + 0.05 and g.cam.global_position.y > eye.y, "sınırdan geri dönünce kamera takılıyor")
	for i in 2:
		pad._begin(0)
		pad._end()
	for i in 120:
		pad._process(1.0 / 60.0)
	check(pad.yaw == 0.0 and pad.pitch == 0.0, "çift dokununca kamera başa dönmedi")
	# Alt kattayken bakış çizgisini kapatan üst karolar küçülür, üst kattayken hepsi tam boy
	g._update_camera(1.0, true)
	g._see_through(1.0)
	eye = g.cam.global_position
	for b in g._tiles.values():
		var top: MeshInstance3D = b.get_meta("top")
		if b.position.y > 3.0:
			check(not top.get_aabb().grow(0.3).intersects_segment(top.to_local(eye), top.to_local(c)), "üst karo alt kattaki oyuncuyu kapatıyor")
	f.torso.global_position = Vector3(0, 7.3, 0)
	g._update_camera(1.0, true)
	g._see_through(1.0)
	check(g._tiles.values().all(func(b): return b.get_meta("top").scale.x == 1.0), "üst kattayken karolar küçük kaldı")
	g.free()
	# Elenince izlenen kişinin etrafında döner, boşluğa düşenin değil
	g = _make("res://scripts/game_tiles.gd", false)
	await _frames(3)
	g.set_physics_process(false)
	g._out.append(g.fighters[0])
	g.spectating = true
	g.fighters[0].torso.global_position = Vector3(0, -300, 0)
	g.hud.look.yaw = 1.0
	g.hud.look.pitch = -0.4
	g._update_camera(1.0, true)
	check(g.cam.global_position.distance_to(g._camera_target()) < 25.0, "izlerken kamera düşenin peşine gitti")
	g.free()
