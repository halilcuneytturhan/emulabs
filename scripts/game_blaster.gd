extends MiniGame
## PONPON SAVAŞI: 4 kişi herkes birbirine karşı. Ponpon tabancasıyla ateş et,
## 2 isabette rakip yün gibi patlar ve 2 sn sonra yeniden doğar.
## 8 patlatmaya ilk ulaşan ya da süre sonunda önde olan kazanır.

const HALF := 17.0
const GOAL := 8

var fighters: Array[Fighter] = []
var kills := {}     ## look.name -> int
var _ai := {}
var _spawns := [Vector3(-13, 0, -13), Vector3(13, 0, 13), Vector3(13, 0, -13), Vector3(-13, 0, 13)]


func _init() -> void:
	title = "Ponpon Savaşı"
	hint = "ATEŞ ile ponpon fırlat! 2 isabette patlar. 8 patlatan kazanır."
	time_limit = 90.0


func _build_world() -> void:
	# Oyuncak odası halısı
	var ground := StaticBody3D.new()
	ground.collision_layer = Fighter.LAYER_WORLD
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(HALF * 2 + 2, 1, HALF * 2 + 2)
	cs.shape = bs
	cs.position.y = -0.5
	ground.add_child(cs)
	add_child(ground)
	for x in 6:
		for z in 6:
			var c := Color(1.0, 0.75, 0.35) if (x + z) % 2 == 0 else Color(0.95, 0.5, 0.4)
			var size := (HALF * 2 + 2) / 6.0
			Plush.add_mesh(ground, Plush.box(Vector3(size, 1, size)), Plush.wool(c, 3.0, 0.2, 0.35),
				Vector3(-HALF - 1 + size * (x + 0.5), -0.5, -HALF - 1 + size * (z + 0.5)))
	# Duvarlar
	var wall := Plush.wool(Color(0.55, 0.75, 1.0), 5.0, 0.3)
	for s in [-1.0, 1.0]:
		_block(Vector3(0, 1.5, s * (HALF + 1.5)), Vector3(HALF * 2 + 5, 3, 1), wall)
		_block(Vector3(s * (HALF + 1.5), 1.5, 0), Vector3(1, 3, HALF * 2 + 5), wall)
	fence_rect(HALF + 0.75, HALF + 0.75)
	# Siperler: oyuncak küpler, kitaplar, dev yumaklar
	var pal := [Color(1, 0.55, 0.6), Color(0.6, 0.85, 0.6), Color(1, 0.85, 0.35), Color(0.7, 0.6, 1.0)]
	var covers := [
		[Vector3(0, 1.0, 0), Vector3(3, 2, 3)],
		[Vector3(-7, 0.9, -3), Vector3(1.4, 1.8, 5)], [Vector3(7, 0.9, 3), Vector3(1.4, 1.8, 5)],
		[Vector3(-3, 0.9, 8), Vector3(5, 1.8, 1.4)], [Vector3(3, 0.9, -8), Vector3(5, 1.8, 1.4)],
		[Vector3(-11, 0.8, 6), Vector3(2, 1.6, 2)], [Vector3(11, 0.8, -6), Vector3(2, 1.6, 2)],
		[Vector3(-6, 0.8, -11), Vector3(2, 1.6, 2)], [Vector3(6, 0.8, 11), Vector3(2, 1.6, 2)],
	]
	for i in covers.size():
		fence(covers[i][0], covers[i][1] + Vector3(0.4, 0, 0.4))   # kol ve silah sipere girmesin
		_block(covers[i][0], covers[i][1], Plush.wool(pal[i % pal.size()], 6.0, 0.4))
	# Köşelerde dönen dev oyuncak tepeler
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var top := Node3D.new()
			add_child(top)
			top.position = Vector3(sx * (HALF + 6), 0, sz * (HALF + 6))
			Plush.add_mesh(top, Plush.cone(2.5, 4.0), Plush.wool(pal[int(sx + sz + 2) % 4], 5.0), Vector3(0, 2.6, 0), Vector3(PI, 0, 0))
			Plush.add_mesh(top, Plush.cylinder(0.3, 2.0), Plush.wool(Color(1.0, 0.85, 0.5), 8.0), Vector3(0, 5.2, 0))
			top.set_meta("spin", 2.0)
	clouds(16, 60.0, 14.0)


func _block(pos: Vector3, size: Vector3, mat: Material) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = Fighter.LAYER_WORLD
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	Plush.add_mesh(b, Plush.box(size), mat)
	add_child(b)
	b.position = pos


func _start() -> void:
	var looks := other_looks(4)
	for i in crowd(4):
		var f := _spawn(looks[i], _spawns[seat(i)])
		fighters.append(f)
		kills[looks[i].name] = 0
		_ai[looks[i].name] = {"think": 0.0, "move": Vector3.ZERO, "fire": 1.0}
	hud.set_action("ATEŞ", "star")
	hud.set_sides("SEN", "EN İYİ")
	hud.set_hearts_visible(true)
	_update_hud()


func _spawn(look: Dictionary, pos: Vector3) -> Fighter:
	var f := spawn_fighter(look, pos, -pos, "blaster")
	f.threw.connect(_on_fire)
	return f


func _on_jump() -> void:
	fighters[0].jump_requested = true


func _on_action() -> void:
	fighters[0].request_attack()


func _emote(e: String) -> void:
	fighters[0].show_emote(e)


func _nearest_enemy(f: Fighter) -> Fighter:
	var best: Fighter = null
	for o in fighters:
		if o != f and is_instance_valid(o) and o.alive:
			if best == null or o.center().distance_to(f.center()) < best.center().distance_to(f.center()):
				best = o
	return best


func _on_fire(f: Fighter, origin: Vector3) -> void:
	if f.puppet:
		return   # atışın kendisi "fire" haberiyle gelir
	var speed := 34.0
	var dir := f.face_dir
	var target := _nearest_enemy(f)
	if target:
		var to := target.center() - origin
		var flat := Vector3(to.x, 0, to.z)
		if flat.length() < 30.0 and flat.normalized().dot(f.face_dir) > cos(deg_to_rad(35.0)):
			var t := flat.length() / speed
			var aim := target.center() + target.velocity() * Vector3(1, 0, 1) * t * 0.7
			aim.y += 0.5 * 2.0 * t * t
			# Otomatik nişan kusursuz değil: oyuncu botlardan biraz daha isabetli
			var spread := Profile.bot(1.9, 1.1, 0.7) if (f != fighters[0] or autopilot) else 0.65
			aim += Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * spread
			dir = (aim - origin).normalized()
	_shoot(f, origin, dir * speed)
	if net:
		net.say("fire", {"r": seat(fighters.find(f)), "o": net.v_out(origin), "v": net.v_out(dir * speed)})


func _net_event(r: int, ev: String, d: Dictionary) -> void:
	if ev != "fire":
		return
	var i := net.local(int(d.get("r", -1)))
	if i < 0 or i >= fighters.size() or not fighters[i].puppet or not (int(d.r) == r or r == net.boss):
		return
	var f := fighters[i]
	f.spear_pivot.position.z = 0.25
	var at := net.v_in(d.get("o"))
	_shoot(f, at if at.distance_to(f.center()) < 6.0 else f.center(), net.v_in(d.get("v")).limit_length(34.0))


func _net_world() -> Variant:
	return _by_seat(fighters.map(func(f): return kills[f.look.name]))


func _net_apply(w: Variant) -> void:
	var list := _by_slot(w)
	for i in fighters.size():
		var k := int(list[i])
		if i == 0 and k > kills[fighters[0].look.name]:
			hud.pop_text("PATLADI!", HUD.ACCENT)
			Profile.earn_diamonds(5)
			hud.refresh_shop()
		kills[fighters[i].look.name] = k
	_update_hud()


func _net_respawned(i: int) -> void:
	fighters[i].threw.connect(_on_fire)


func _net_over() -> bool:
	return kills.values().max() >= GOAL


func _net_scores() -> Array:
	return fighters.map(func(f): return float(kills[f.look.name]))


func _shoot(f: Fighter, origin: Vector3, vel: Vector3) -> void:
	Sfx.play("throw", -16.0, 1.6)
	var shot := SpearShot.new().setup(f, origin, vel, fighters.duplicate())
	shot.style = "pom"
	shot.gravity = 2.0
	if is_boss():
		shot.hit.connect(_on_hit)   # isabeti tek telefon sayar
	add_child(shot)
	burst(origin, f.look.color.lightened(0.3), 4, 2.0)


func _on_hit(attacker: Fighter, victim: Fighter, point: Vector3, dir: Vector3) -> void:
	if phase != Phase.PLAY or not victim.alive:
		return
	dir.y = 0
	victim.take_hit(dir.normalized(), false)
	Sfx.play("hit", -8.0)
	burst(point, victim.look.color, 16, 5.0)
	if victim == fighters[0]:
		shake(0.3)
	if victim.alive:
		_update_hud()
		return
	# Patlama
	var at := victim.center()
	Sfx.play("pop", -3.0)
	victim.pop()
	burst(at, victim.look.color, 60, 9.0)
	burst(at, Color(0.98, 0.97, 0.94), 36, 7.0)
	shake(0.5 if attacker == fighters[0] or victim == fighters[0] else 0.15)
	kills[attacker.look.name] += 1
	if attacker == fighters[0]:
		hud.pop_text("PATLADI!", HUD.ACCENT)
		Profile.earn_diamonds(5)
		hud.refresh_shop()
	elif victim == fighters[0]:
		hud.toast(Tr.t("%s seni patlattı!") % attacker.look.name)
		attacker.show_emote("haha")
	_update_hud()
	if kills[attacker.look.name] >= GOAL:
		_finish()
		return
	var idx := fighters.find(victim)
	get_tree().create_timer(2.0).timeout.connect(func(): _respawn(idx, victim))


func _respawn(idx: int, old: Fighter) -> void:
	if phase != Phase.PLAY or not is_instance_valid(old):
		return
	var best: Vector3 = _spawns[0]
	var best_d := -1.0
	for sp in _spawns:
		var d := INF
		for o in fighters:
			if o != old and is_instance_valid(o):
				d = minf(d, o.center().distance_to(sp))
		if d > best_d:
			best_d = d
			best = sp
	var f := _spawn(old.look, best)
	fighters[idx] = f
	old.queue_free()
	burst(best + Vector3.UP, f.look.color, 16)
	_update_hud()


func _update_hud() -> void:
	var me: int = kills[fighters[0].look.name]
	var top := 0
	for f in fighters:
		if f != fighters[0]:
			top = maxi(top, kills[f.look.name])
	hud.set_score(me, top)
	hud.set_info(Tr.t("HEDEF %d PATLATMA") % GOAL)
	hud.set_hp(fighters[0].hp if fighters[0].alive else 0, Fighter.MAX_HP)


func _camera_target() -> Vector3:
	return fighters[0].center()


func _look_stays() -> bool:
	return false


func _camera_offset() -> Vector3:
	var d := fighters[0].face_dir
	return -d * 7.5 + Vector3.UP * 5.5


func _tick(delta: float) -> void:
	spin_decor(delta)
	if phase != Phase.PLAY:
		for f in fighters:
			if is_instance_valid(f):
				f.move_input = Vector3.ZERO
		return
	for i in fighters.size():
		var f := fighters[i]
		if not f.alive:
			continue
		f.enemy = _nearest_enemy(f)
		if f.puppet:
			pass   # başka telefon oynatıyor
		elif f == fighters[0] and not autopilot:
			f.move_input = player_move()
		else:
			_run_ai(f, delta)


func _run_ai(f: Fighter, delta: float) -> void:
	var st: Dictionary = _ai[f.look.name]
	var e := f.enemy
	if e == null:
		f.move_input = Vector3.ZERO
		return
	var to := e.center() - f.center()
	to.y = 0
	var dist := to.length()
	var dir := to.normalized()
	var side := dir.cross(Vector3.UP)
	st.think -= delta
	if st.think <= 0.0:
		st.think = _rng.randf_range(0.4, 1.0)
		if dist > 14.0:
			st.move = dir + side * _rng.randf_range(-0.6, 0.6)
		elif dist < 6.0:
			st.move = -dir + side * _rng.randf_range(-1, 1)
		else:
			st.move = side * (1.0 if _rng.randf() < 0.5 else -1.0)
		if _rng.randf() < 0.1:
			f.jump_requested = true
	# Duvara gitme
	var c := f.center()
	var mv: Vector3 = st.move
	if absf(c.x) > HALF - 2.0:
		mv.x = -signf(c.x)
	if absf(c.z) > HALF - 2.0:
		mv.z = -signf(c.z)
	f.move_input = mv.normalized()
	st.fire -= delta
	if dist < 24.0 and f.face_dir.dot(dir) > 0.9 and st.fire <= 0.0:
		f.request_attack()
		st.fire = _rng.randf_range(0.45, 1.1) * Profile.bot(1.7, 1.0, 0.75)


func _finish() -> void:
	var me: int = kills[fighters[0].look.name]
	var best := true
	for f in fighters:
		if f != fighters[0] and kills[f.look.name] >= me:
			best = false
	end_game(best, Tr.t("KAZANDIN! %d PATLATMA") % me if best else "KAYBETTİN")


func _time_up() -> void:
	_finish()


## Madalya koşulları (minigames.gd INTRO).
func _medal_tier(won: bool) -> int:
	var k: int = kills[fighters[0].look.name]
	return Medals.tier([k >= 8, k >= 4, k >= 1])


func _crew_value(i: int) -> String:
	return str(kills[fighters[i].look.name])
