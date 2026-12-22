extends MiniGame
## YÜN PARKURU: boşluğun üstünde uzun engel parkuru. Dönen şişler, kayan
## yün blokları, sallanan dev yumaklar, boşluklar ve rampa. Düşen son
## kontrol noktasından devam eder. Bitişe ilk varan kazanır.

const KILL_Y := -10.0
const W := 12.0

var fighters: Array[Fighter] = []
var _checkpoint := {}   ## Fighter(look name) -> Vector3
var _ai := {}
var _bars: Array[Dictionary] = []      ## {node, center, len, speed}
var _sliders: Array[Dictionary] = []   ## {node, base, amp, speed, size}
var _pendulums: Array[Dictionary] = [] ## {node, pivot, len, speed, phase}
var _cps := [0.0, -17.0, -44.0, -70.0, -92.0, -116.0, -143.0]
var _gaps := [Vector2(-14.0, -17.0), Vector2(-66.0, -70.0)]   ## (başlangıç z, bitiş z)
var finish_z := -172.0
var _narrow := [Vector2(-58.0, -72.0)]   ## (z başı, z sonu): botlar ortadaki dar yola yönelir
var _segs := [[6.0, -14.0, 0.0], [-17.0, -44.0, 0.0], [-44.0, -66.0, 0.0], [-70.0, -92.0, 0.0], [-92.0, -116.0, 0.0], [-116.0, -138.0, 0.0], [-143.0, -178.0, 0.0]]
var _pads: Array[Dictionary] = []    ## zıplama minderi {z1, z2}
var _belts: Array[Dictionary] = []   ## yürüyen bant {z1, z2, speed, node}
var _finished: Array = []
var _t := 0.0
var _my_rank := 0   ## bitirince sıra (madalya)


func _init() -> void:
	title = "Yün Parkuru"
	hint = "Engelleri aş, bitiş kemerine ilk sen var!"
	time_limit = 180.0


func _build_world() -> void:
	_build_course()
	_build_common()


## Zemin parçaları: [z başı, z sonu, yükseklik]
func _floor() -> void:
	var pal := [Color(0.62, 0.82, 1.0), Color(1.0, 0.75, 0.85), Color(0.75, 0.92, 0.7), Color(1.0, 0.88, 0.55)]
	for i in _segs.size():
		var s: Array = _segs[i]
		var len: float = s[0] - s[1]
		var w: float = s[2] if s[2] > 0.0 else W   # 3. değer: genişlik (0 = tam genişlik)
		_platform(Vector3(0, -0.5, (s[0] + s[1]) / 2.0), Vector3(w, 1.0, len), pal[i % pal.size()])


## Engel dizilimi: türeyen parkurlar bunu değiştirir.
func _build_course() -> void:
	_floor()
	# 1) Boşluk -14..-18 (zıpla)
	# 2) Dönen şişler
	# Zorlaştırıldı (2026-12-22): şişler hızlı ve sık, bloklar daha geniş savruluyor
	_bar(Vector3(0, 0, -23), 6.0, 1.9)
	_bar(Vector3(0, 0, -31), 6.0, -2.3)
	_bar(Vector3(0, 0, -39), 6.0, 2.1)
	# 3) Kayan bloklar: dört sıra, daha hızlı
	for i in 4:
		_slider(Vector3(0, 1.1, -47.5 - i * 5.0), 3.8, 1.2 + i * 0.3, Vector3(3.2, 2.2, 2.0), float(i) * 1.7)
	# 4) Boşluk -66..-70, ortasında dar basamak
	_platform(Vector3(0, -0.5, -68), Vector3(2.6, 1.0, 1.6), Color(1, 0.9, 0.6))
	# 5) Sallanan yumaklar: dört tane, hızlı
	for i in 4:
		_pendulum(Vector3(0, 9.0, -74.5 - i * 4.8), 7.5, 2.0 + i * 0.2, float(i) * 1.3)
	# 6) Son düzlük: iki şiş, bitiş kemeri
	_bar(Vector3(0, 0, -98), 6.0, 2.8)
	_bar(Vector3(0, 0, -106), 6.0, -2.6)
	# 7) Yürüyen bant (geri taşır) + üstünde iki yumak
	_belt(-118.0, -132.0, 1.6)
	for i in 2:
		_pendulum(Vector3(0, 9.0, -122.0 - i * 6.0), 7.5, 2.2 + i * 0.3, float(i) * 1.5)
	# 8) Zıplama minderi: 6 m'lik boşluğu uçarak geç
	_pad(-134.0, -138.0)
	# 9) Son düzlük: iki hızlı şiş, iki kayan blok
	_bar(Vector3(0, 0, -150), 6.0, 2.9)
	_bar(Vector3(0, 0, -157), 6.0, -3.1)
	for i in 2:
		_slider(Vector3(0, 1.1, -163.0 - i * 4.5), 4.2, 2.0 + i * 0.4, Vector3(3.4, 2.2, 2.0), float(i) * 1.9)


## Bitiş kemeri, kontrol bayrakları, bulutlar: her parkurda aynı.
func _build_common() -> void:
	var arch := Plush.wool(Color(1.0, 0.8, 0.3), 6.0)
	for sx in [-1.0, 1.0]:
		Plush.add_mesh(self, Plush.cylinder(0.5, 7.0), arch, Vector3(sx * (W / 2.0 - 0.3), 3.5, finish_z))
	Plush.add_mesh(self, Plush.box(Vector3(W + 1.0, 1.4, 1.0)), Plush.wool(Color(1.0, 0.45, 0.55), 6.0), Vector3(0, 7.2, finish_z))
	for i in 12:
		for j in 2:
			var c := Color.WHITE if (i + j) % 2 == 0 else Color(0.12, 0.1, 0.15)
			Plush.add_mesh(self, Plush.box(Vector3(W / 12.0, 0.04, 0.6)), Plush.flat(c, 0.8),
				Vector3(-W / 2.0 + W / 24.0 + i * W / 12.0, 0.03, finish_z - 0.3 + j * 0.6))
	# Kontrol noktası bayrakları
	for z in _cps.slice(1):
		for sx in [-1.0, 1.0]:
			Plush.add_mesh(self, Plush.cylinder(0.12, 3.0), Plush.flat(Color(1, 1, 1), 0.6), Vector3(sx * (W / 2.0 - 0.3), 1.5, z - 1.0))
			Plush.add_mesh(self, Plush.box(Vector3(0.05, 0.8, 1.1)), Plush.wool(Color(0.4, 0.85, 0.55), 12.0), Vector3(sx * (W / 2.0 - 0.3), 2.6, z - 1.55))
	clouds(40, 90.0, -16.0)
	for i in 8:
		var sx := -1.0 if i % 2 == 0 else 1.0
		windmill(Vector3(sx * 36.0, -14.0, -10.0 - i * 14.0), [Color(1, 0.6, 0.7), Color(0.6, 0.8, 1), Color(1, 0.85, 0.4)][i % 3], 1.3)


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


func _ready() -> void:
	super._ready()
	cam.fov = 72   # geniş açı


func _camera_offset() -> Vector3:
	# Arkadan ve biraz yukarıdan; kamera ileriye bakar (oyuncu ekranın altında, yol önünde açık)
	return Vector3(0, 6.2, 9.0)


func _camera_look() -> Vector3:
	return Vector3(0, 1.0, -9.0)


func _rank(f: Fighter) -> int:
	var r := 1
	for o in fighters:
		if o != f and (o.center().z < f.center().z or _finished.has(o.look.name)) and not _finished.has(f.look.name):
			r += 1
	return r


func _update_hud() -> void:
	var p := fighters[0]
	var prog := clampf(-p.center().z / -finish_z, 0.0, 1.0)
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
			_surfaces(f, delta)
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
		if f.center().z < finish_z and f.center().y > -1.0:
			_arrive(f)
			if i == 0:
				var r := _finished.size()
				_my_rank = r
				end_game(r == 1, "1. OLDUN!" if r == 1 else Tr.t("%d. OLDUN") % r)
				if phase == Phase.OVER:
					return
	_update_hud()


func _arrive(f: Fighter) -> void:
	_finished.append(f.look.name)
	burst(f.center() + Vector3.UP, f.look.color, 40, 8.0)
	Sfx.play("coin", -6.0)
	if net and f == fighters[0]:
		hud.toast("Bitirdin! Diğerleri bekleniyor")
	if net or f != fighters[0]:
		line_crossed(f.look.name)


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


func _net_respawned(i: int) -> void:
	if i == 0:
		hud.toast("Düştün! Kontrol noktasından devam")


## Herkes bitirince; ilk bitirenden 10 sn sonra süre zaten dolar (line_crossed).
func _net_over() -> bool:
	return _finished.size() >= fighters.size()


func _net_scores() -> Array:
	return fighters.map(func(f):
		var at := _finished.find(f.look.name)
		return 100.0 - at if at >= 0 else clampf(-f.center().z / -finish_z, 0.01, 1.0))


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


## Zıplama minderi: üstüne basan yükseğe ve ileri fırlar (önündeki geniş boşluğu aşar).
func _pad(z1: float, z2: float) -> void:
	var col := Color(1.0, 0.45, 0.65)
	for i in 3:
		var x := -W / 3.0 + i * W / 3.0
		Plush.add_mesh(self, Plush.cylinder(1.6, 0.35), Plush.wool(col, 10.0, 0.5), Vector3(x, 0.15, (z1 + z2) / 2.0), Vector3.ZERO, Vector3(1, 1, (z1 - z2) / 3.2))
		Plush.add_mesh(self, Plush.cylinder(1.1, 0.12), Plush.flat(Color(1, 0.95, 0.6), 0.4), Vector3(x, 0.36, (z1 + z2) / 2.0), Vector3.ZERO, Vector3(1, 1, (z1 - z2) / 3.2))
	_pads.append({"z1": z1, "z2": z2})


## Yürüyen bant: üstündekini geriye taşır; çizgiler akar.
func _belt(z1: float, z2: float, speed: float, w := 0.0) -> void:
	var bw := (w if w > 0.0 else W) - 0.6
	var n := Node3D.new()
	add_child(n)
	var dark := Plush.wool(Color(0.35, 0.32, 0.45), 8.0)
	var stripe := Plush.wool(Color(1.0, 0.85, 0.3), 10.0)
	Plush.add_mesh(self, Plush.box(Vector3(bw, 0.06, z1 - z2)), dark, Vector3(0, 0.02, (z1 + z2) / 2.0))
	var k := int((z1 - z2) / 2.0)
	for i in k:
		Plush.add_mesh(n, Plush.cylinder(0.5, 1.0), stripe, Vector3(0, 0.07, z1 - 1.0 - i * 2.0), Vector3.ZERO, Vector3(bw - 0.8, 0.03, 0.5))
	_belts.append({"z1": z1, "z2": z2, "speed": speed, "node": n, "len": float(k) * 2.0})


func _surfaces(f: Fighter, delta: float) -> void:
	var c := f.center()
	if not f.grounded or absf(c.x) > W / 2.0:
		return
	for b in _belts:
		if c.z < b.z1 and c.z > b.z2:
			f.torso.global_position.z += b.speed * delta
	for p in _pads:
		if c.z < p.z1 and c.z > p.z2 and f.torso.linear_velocity.y < 3.0:
			var v := f.torso.linear_velocity
			f.torso.linear_velocity = Vector3(v.x, 12.5, minf(v.z, -8.0))
			Sfx.play("hop", -10.0)
			burst(c + Vector3.DOWN, Color(1, 0.6, 0.8), 10, 4.0)


func _animate(_delta: float) -> void:
	for bt in _belts:
		var off: float = fmod(_t * bt.speed, 2.0)
		bt.node.position.z = off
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
	for nz in _narrow:
		if c.z < nz.x and c.z > nz.y:
			target.x = 0.0
	# Kayan blok/yumak geliyorsa bekle (yeteneğe göre)
	var wait := false
	for s in _sliders:
		var n: Node3D = s.node
		if n.position.z < c.z and n.position.z > c.z - 4.0 and absf(n.position.x - c.x) < 3.5 and _rng.randf() < st.skill:
			wait = true
	var on_belt := _belts.any(func(bt): return c.z < bt.z1 and c.z > bt.z2)
	for p in _pendulums:
		var pb: Vector3 = p.ball
		if not on_belt and pb.z < c.z and pb.z > c.z - 4.5 and absf(pb.x - c.x) < 4.0 and _rng.randf() < st.skill:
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
