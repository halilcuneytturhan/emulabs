extends MiniGame
## YÜN PARKURU: boşluğun üstünde uzun engel parkuru. Dönen şişler, kayan
## yün blokları, sallanan dev yumaklar, boşluklar ve rampa. Düşen son
## kontrol noktasından devam eder. Bitişe ilk varan kazanır.

const KILL_Y := -10.0
const W := 12.0
const FINISH_Z := -112.0

var fighters: Array[Fighter] = []
var _checkpoint := {}   ## Fighter(look name) -> Vector3
var _ai := {}
var _bars: Array[Dictionary] = []      ## {node, center, len, speed}
var _sliders: Array[Dictionary] = []   ## {node, base, amp, speed, size}
var _pendulums: Array[Dictionary] = [] ## {node, pivot, len, speed, phase}
var _cps := [0.0, -17.0, -44.0, -70.0, -92.0]
var _gaps := [Vector2(-14.0, -17.0), Vector2(-66.0, -70.0)]   ## (başlangıç z, bitiş z)
var _finished: Array = []
var _t := 0.0
var _my_rank := 0   ## bitirince sıra (madalya)


func _init() -> void:
	title = "Yün Parkuru"
	hint = "Engelleri aş, bitiş kemerine ilk sen var!"
	time_limit = 120.0


func _build_world() -> void:
	var pal := [Color(0.62, 0.82, 1.0), Color(1.0, 0.75, 0.85), Color(0.75, 0.92, 0.7), Color(1.0, 0.88, 0.55)]
	# Zemin parçaları: [z başı, z sonu, yükseklik]
	var segs := [[6.0, -14.0, 0.0], [-17.0, -44.0, 0.0], [-44.0, -66.0, 0.0], [-70.0, -92.0, 0.0], [-92.0, -118.0, 0.0]]
	for i in segs.size():
		var s: Array = segs[i]
		var len: float = s[0] - s[1]
		_platform(Vector3(0, -0.5, (s[0] + s[1]) / 2.0), Vector3(W, 1.0, len), pal[i % pal.size()])
	# 1) Boşluk -14..-18 (zıpla)
	# 2) Dönen şişler
	_bar(Vector3(0, 0, -25), 6.0, 1.3)
	_bar(Vector3(0, 0, -37), 6.0, -1.6)
	# 3) Kayan bloklar
	for i in 3:
		_slider(Vector3(0, 1.1, -49 - i * 6.5), 3.6, 1.1 + i * 0.35, Vector3(3.2, 2.2, 2.0), float(i) * 1.7)
	# 4) Boşluk -66..-70, ortasında küçük basamak
	_platform(Vector3(0, -0.5, -68), Vector3(3.0, 1.0, 1.6), Color(1, 0.9, 0.6))
	# 5) Sallanan yumaklar
	for i in 3:
		_pendulum(Vector3(0, 9.0, -76 - i * 6.0), 7.5, 1.4 + i * 0.2, float(i) * 1.3)
	# 6) Son düzlük: iki şiş daha, bitiş kemeri
	_bar(Vector3(0, 0, -100), 6.0, 2.0)
	var arch := Plush.wool(Color(1.0, 0.8, 0.3), 6.0)
	for sx in [-1.0, 1.0]:
		Plush.add_mesh(self, Plush.cylinder(0.5, 7.0), arch, Vector3(sx * (W / 2.0 - 0.3), 3.5, FINISH_Z))
	Plush.add_mesh(self, Plush.box(Vector3(W + 1.0, 1.4, 1.0)), Plush.wool(Color(1.0, 0.45, 0.55), 6.0), Vector3(0, 7.2, FINISH_Z))
	for i in 12:
		for j in 2:
			var c := Color.WHITE if (i + j) % 2 == 0 else Color(0.12, 0.1, 0.15)
			Plush.add_mesh(self, Plush.box(Vector3(W / 12.0, 0.04, 0.6)), Plush.flat(c, 0.8),
				Vector3(-W / 2.0 + W / 24.0 + i * W / 12.0, 0.03, FINISH_Z - 0.3 + j * 0.6))
	# Kontrol noktası bayrakları
	for z in _cps.slice(1):
		for sx in [-1.0, 1.0]:
			Plush.add_mesh(self, Plush.cylinder(0.12, 3.0), Plush.flat(Color(1, 1, 1), 0.6), Vector3(sx * (W / 2.0 - 0.3), 1.5, z - 1.0))
			Plush.add_mesh(self, Plush.box(Vector3(0.05, 0.8, 1.1)), Plush.wool(Color(0.4, 0.85, 0.55), 12.0), Vector3(sx * (W / 2.0 - 0.3), 2.6, z - 1.55))
	clouds(40, 90.0, -16.0)
	for i in 8:
		var sx := -1.0 if i % 2 == 0 else 1.0
		windmill(Vector3(sx * 20.0, -8.0, -10.0 - i * 14.0), [Color(1, 0.6, 0.7), Color(0.6, 0.8, 1), Color(1, 0.85, 0.4)][i % 3], 1.3)


func _platform(center: Vector3, size: Vector3, col: Color) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = Fighter.LAYER_WORLD
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	Plush.add_mesh(b, Plush.box(size), Plush.wool(col, 5.0, 0.3, 0.4))
	# yan kenar şeridi
	Plush.add_mesh(b, Plush.box(Vector3(size.x + 0.2, 0.35, size.z + 0.05)), Plush.wool(col.darkened(0.25), 10.0), Vector3(0, -0.4, 0))
	add_child(b)
	b.position = center


func _bar(center: Vector3, length: float, speed: float) -> void:
	var hub := Node3D.new()
	add_child(hub)
	hub.position = center
	Plush.add_mesh(hub, Plush.cylinder(0.9, 1.6), Plush.wool(Color(0.95, 0.8, 0.45), 6.0), Vector3(0, 0.8, 0))
	post(center, 0.9, 1.6)
	var steel := Plush.flat(Color(0.82, 0.84, 0.9), 0.3)
	steel.metallic = 0.6
	Plush.add_mesh(hub, Plush.cylinder(0.3, length * 2.0), steel, Vector3(0, 0.75, 0), Vector3(0, 0, PI / 2))
	for x in [-length + 1.0, -length / 2.0, length / 2.0, length - 1.0]:
		Plush.add_mesh(hub, Plush.sphere(0.45), Plush.wool(Color(1, 0.45, 0.5), 14.0), Vector3(x, 0.75, 0))
	_bars.append({"node": hub, "center": center, "len": length, "speed": speed})


func _slider(base: Vector3, amp: float, speed: float, size: Vector3, ph: float) -> void:
	var n := Node3D.new()
	add_child(n)
	n.position = base
	Plush.add_mesh(n, Plush.box(size), Plush.wool(Color(0.6, 0.5, 0.95), 7.0, 0.5))
	Plush.add_mesh(n, Plush.box(size * Vector3(1.04, 0.2, 1.04)), Plush.wool(Color(1, 0.85, 0.35), 10.0), Vector3(0, size.y / 2.0, 0))
	# Gerçek gövde: karakter kayan bloğun içinden geçemez
	var b := AnimatableBody3D.new()
	b.collision_layer = Fighter.LAYER_WORLD
	b.sync_to_physics = false
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	n.add_child(b)
	_sliders.append({"node": n, "base": base, "amp": amp, "speed": speed, "size": size, "ph": ph, "vx": 0.0})


func _pendulum(pivot: Vector3, length: float, speed: float, ph: float) -> void:
	var n := Node3D.new()
	add_child(n)
	n.position = pivot
	var rope := Node3D.new()
	n.add_child(rope)
	Plush.add_mesh(rope, Plush.cylinder(0.08, length), Plush.wool(Color(0.95, 0.95, 0.9), 20.0), Vector3(0, -length / 2.0, 0))
	Plush.add_mesh(rope, Plush.sphere(1.5), Plush.wool(Color(1.0, 0.55, 0.3), 9.0, 0.5), Vector3(0, -length, 0))
	# Üstteki kiriş
	Plush.add_mesh(n, Plush.box(Vector3(W + 1.0, 0.5, 0.5)), Plush.wool(Color(0.85, 0.62, 0.38), 5.0), Vector3.ZERO)
	_pendulums.append({"node": rope, "pivot": pivot, "len": length, "speed": speed, "ph": ph, "ball": Vector3.ZERO, "vel": Vector3.ZERO})


func _start() -> void:
	var looks := other_looks(4)
	# Oyuncu iç şeritten başlar (kenar şeritlere kayan bloklar daha çok çarpar)
	var lanes := [-1.5, 1.5, -3.0, 3.0]
	for i in crowd(4):
		var lane: float = lanes[seat(i)]
		var p := Vector3(lane, 0, 3.0)
		var f := spawn_fighter(looks[i], p, Vector3(0, 0, -1))
		fighters.append(f)
		_checkpoint[looks[i].name] = 0.0
		_ai[looks[i].name] = {"lane": lane, "skill": [0.88, 0.92, 0.85, 0.8][i], "jumped": 0.0}
	hud.set_action("")
	_update_hud()


func _on_jump() -> void:
	fighters[0].jump_requested = true


func _emote(e: String) -> void:
	fighters[0].show_emote(e)


func _camera_target() -> Vector3:
	return fighters[0].center()


func _camera_offset() -> Vector3:
	return Vector3(0, 7.5, 10.5)


func _rank(f: Fighter) -> int:
	var r := 1
	for o in fighters:
		if o != f and (o.center().z < f.center().z or _finished.has(o.look.name)) and not _finished.has(f.look.name):
			r += 1
	return r


func _update_hud() -> void:
	var p := fighters[0]
	var prog := clampf(-p.center().z / -FINISH_Z, 0.0, 1.0)
	hud.set_stats("SIRA", "%d/%d" % [_rank(p), fighters.size()], "YOL", "%%%d" % int(prog * 100))


func _tick(delta: float) -> void:
	spin_decor(delta)
	_t += delta
	_animate(delta)
	if phase != Phase.PLAY:
		for f in fighters:
			if is_instance_valid(f):
				f.move_input = Vector3.ZERO
		return
	for i in fighters.size():
		var f := fighters[i]
		if not is_instance_valid(f):
			continue
		if _finished.has(f.look.name):
			f.move_input = Vector3.ZERO
			continue
		if f.puppet:
			pass   # başka telefon oynatıyor
		elif f == fighters[0] and not autopilot:
			f.move_input = player_move()
		else:
			_run_ai(f, delta)
		if not f.puppet:
			_hazards(f)
		# Kontrol noktası
		for z in _cps:
			if f.center().z < z - 1.0 and z < _checkpoint[f.look.name] and f.grounded:
				_checkpoint[f.look.name] = z
				if i == 0:
					hud.toast("Kontrol noktası!")
		if not is_boss():
			continue
		if f.center().y < KILL_Y:
			_respawn(i)
			continue
		if f.center().z < FINISH_Z and f.center().y > -1.0:
			_arrive(f)
			if i == 0:
				var r := _finished.size()
				_my_rank = r
				end_game(r == 1, "1. OLDUN!" if r == 1 else Tr.t("%d. OLDUN") % r)
				if phase == Phase.OVER:
					return
				continue
			hud.toast(Tr.t("%s bitirdi!") % f.look.name)
	if not _finished.is_empty():
		_since_first += delta
	_update_hud()


var _since_first := 0.0   ## ilk bitirenden beri geçen süre


func _arrive(f: Fighter) -> void:
	_finished.append(f.look.name)
	burst(f.center() + Vector3.UP, f.look.color, 40, 8.0)
	Sfx.play("coin", -6.0)
	if net and f == fighters[0]:
		hud.toast("Bitirdin! Diğerleri bekleniyor")


func _net_world() -> Variant:
	return [_t, _finished.map(func(n): return seat(_slot_of(n)))]


func _slot_of(n: String) -> int:
	for i in fighters.size():
		if fighters[i].look.name == n:
			return i
	return 0


func _net_apply(w: Variant) -> void:
	var d := float(w[0]) - _t
	_t += d if absf(d) > 1.0 else d * 0.2
	for s in w[1]:
		var f := fighters[clampi(net.local(int(s)), 0, fighters.size() - 1)]
		if not _finished.has(f.look.name):
			_arrive(f)
			if f != fighters[0]:
				hud.toast(Tr.t("%s bitirdi!") % f.look.name)


func _net_respawned(i: int) -> void:
	if i == 0:
		hud.toast("Düştün! Kontrol noktasından devam")


## Herkes bitirince ya da ilk bitirenden 20 sn sonra.
func _net_over() -> bool:
	return _finished.size() >= fighters.size() or _since_first > 20.0


func _net_scores() -> Array:
	return fighters.map(func(f):
		var at := _finished.find(f.look.name)
		return 100.0 - at if at >= 0 else clampf(-f.center().z / -FINISH_Z, 0.01, 1.0))


func _net_rank(rank: int) -> void:
	_my_rank = rank if _finished.has(fighters[0].look.name) else 0


func _respawn(i: int) -> void:
	var old := fighters[i]
	var z: float = _checkpoint[old.look.name]
	var f := spawn_fighter(old.look, Vector3(_ai[old.look.name].lane * 0.6, 0.2, z - 1.5), Vector3(0, 0, -1))
	fighters[i] = f
	old.queue_free()
	burst(f.center(), f.look.color, 16)
	if i == 0:
		hud.toast("Düştün! Kontrol noktasından devam")


func _animate(_delta: float) -> void:
	for b in _bars:
		b.node.rotation.y = _t * b.speed
	for s in _sliders:
		var x: float = sin(_t * s.speed + s.ph) * s.amp
		s.vx = cos(_t * s.speed + s.ph) * s.amp * s.speed
		s.node.position = s.base + Vector3(x, 0, 0)
	for p in _pendulums:
		var a: float = sin(_t * p.speed + p.ph) * 1.0
		p.node.rotation.z = a
		var prev: Vector3 = p.ball
		p.ball = p.pivot + Vector3(sin(a) * p.len, -cos(a) * p.len, 0)
		p.vel = Vector3(cos(_t * p.speed + p.ph) * p.speed * p.len * signf(1.0), 0, 0)


## Engellerle temas: elle hesaplanan savrulma (sağlam, öngörülebilir).
func _hazards(f: Fighter) -> void:
	if f.stun > 0.3:
		return
	var c := f.center()
	var feet := c.y - Fighter.STAND_HEIGHT
	for b in _bars:
		var local: Vector3 = c - b.center
		var ang: float = _t * b.speed
		var along := Vector3(cos(ang), 0, -sin(ang))
		var d := local.dot(along)
		var perp := (local - along * d)
		perp.y = 0
		if absf(d) < b.len and perp.length() < 0.8 and feet < 1.25:
			var tangential := Vector3(0, b.speed, 0).cross(Vector3(local.x, 0, local.z)).normalized()
			knock(f, tangential + Vector3(local.x, 0, 0).normalized() * 0.3, 32.0)
			return
	for s in _sliders:
		var n: Node3D = s.node
		var rel := c - n.position
		var half: Vector3 = s.size / 2.0 + Vector3(0.75, 0, 0.75)
		if absf(rel.x) < half.x and absf(rel.z) < half.z and feet < n.position.y + half.y:
			var dir := Vector3(signf(s.vx) if absf(s.vx) > 0.5 else signf(rel.x), 0, 0)
			knock(f, dir, 26.0)
			return
	for p in _pendulums:
		var pb: Vector3 = p.ball
		if c.distance_to(pb) < 2.2:
			var dir := Vector3(signf(p.vel.x) if absf(p.vel.x) > 0.5 else signf(c.x - pb.x), 0, 0)
			knock(f, dir, 34.0)
			return


func _run_ai(f: Fighter, delta: float) -> void:
	f.pace = Profile.bot(0.86, 1.0, 1.07)
	var st: Dictionary = _ai[f.look.name]
	var c := f.center()
	var target := Vector3(st.lane, 0, c.z - 6.0)
	# İkinci boşlukta yalnız ortada dar basamak var: oraya yönel
	if c.z < -58.0 and c.z > -72.0:
		target.x = 0.0
	# Kayan blok/yumak geliyorsa bekle (yeteneğe göre)
	var wait := false
	for s in _sliders:
		var n: Node3D = s.node
		if n.position.z < c.z and n.position.z > c.z - 4.0 and absf(n.position.x - c.x) < 3.5 and _rng.randf() < st.skill:
			wait = true
	for p in _pendulums:
		var pb: Vector3 = p.ball
		if pb.z < c.z and pb.z > c.z - 4.5 and absf(pb.x - c.x) < 4.0 and _rng.randf() < st.skill:
			wait = true
	f.move_input = Vector3.ZERO if wait else (target - c).normalized() * Vector3(1, 0, 1)
	st.jumped = maxf(0.0, st.jumped - delta)
	if not f.grounded or st.jumped > 0.0:
		return
	# Boşluk önünde zıpla
	for g in _gaps:
		if c.z < g.x + 1.3 and c.z > g.x:
			f.jump_requested = true
			st.jumped = 0.6
	# Şiş yaklaşıyorsa zıpla
	for b in _bars:
		var local: Vector3 = c - b.center
		if local.length() < b.len + 1.0:
			var ang: float = _t * b.speed
			var along := Vector3(cos(ang + 0.35 * signf(b.speed)), 0, -sin(ang + 0.35 * signf(b.speed)))
			var perp := local - along * local.dot(along)
			perp.y = 0
			if perp.length() < 1.0 and _rng.randf() < st.skill:
				f.jump_requested = true
				st.jumped = 0.8


func _time_up() -> void:
	end_game(false, "SÜRE BİTTİ")


## Madalya koşulları (minigames.gd INTRO).
func _medal_tier(won: bool) -> int:
	return Medals.tier([_my_rank == 1, _my_rank in [1, 2], _my_rank > 0])


func _crew_value(i: int) -> String:
	var f := fighters[i]
	var done := _finished.find(f.look.name)
	return "%d." % (done + 1 if done >= 0 else _rank(f))


func _crew_out(_i: int) -> bool:
	return false
