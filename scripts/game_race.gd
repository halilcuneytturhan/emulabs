extends MiniGame
## MAKARA RALLİSİ: iplik makarasından arabalarla küçük oval pistte 3 tur.
## Gaz otomatik; joystick ile direksiyon, TURBO butonu ile hız patlaması.

const L := 44.0      ## düzlük uzunluğu
const R := 15.0      ## viraj yarıçapı
const W := 10.0      ## pist genişliği
const LAPS := 3
const MAX_SPEED := 19.0
const TURBO_SPEED := 29.0
const KART_GAP := 2.3     ## iki araba merkezi arası en az uzaklık

var karts: Array[Dictionary] = []
var _total := 0.0
var _my_rank := 0   ## bitirince sıra (madalya), 0 = bitiremedi


func _init() -> void:
	title = "Makara Rallisi"
	hint = "Gaz otomatik! Joystick ile dön, TURBO'ya bas."
	time_limit = 120.0


# --- Pist geometrisi (stadyum ovali); s = merkez çizgi üzerindeki yay uzunluğu
func _point(s: float) -> Vector3:
	s = fposmod(s, _total)
	if s < L:
		return Vector3(-L / 2.0 + s, 0, -R)
	s -= L
	if s < PI * R:
		var a := -PI / 2.0 + s / R
		return Vector3(L / 2.0 + R * cos(a), 0, R * sin(a))
	s -= PI * R
	if s < L:
		return Vector3(L / 2.0 - s, 0, R)
	s -= L
	var b := PI / 2.0 + s / R
	return Vector3(-L / 2.0 + R * cos(b), 0, R * sin(b))


## Konumdan (s, yanal sapma) — sapma > 0 dış taraf.
func _project(p: Vector3) -> Vector2:
	if absf(p.x) <= L / 2.0:
		if p.z < 0.0:
			return Vector2(p.x + L / 2.0, -p.z - R)
		return Vector2(L + PI * R + (L / 2.0 - p.x), p.z - R)
	if p.x > L / 2.0:
		var a := atan2(p.z, p.x - L / 2.0)
		return Vector2(L + (a + PI / 2.0) * R, Vector2(p.x - L / 2.0, p.z).length() - R)
	var b := atan2(p.z, p.x + L / 2.0)
	if b < 0.0:
		b += TAU
	return Vector2(2.0 * L + PI * R + (b - PI / 2.0) * R, Vector2(p.x + L / 2.0, p.z).length() - R)


func _build_world() -> void:
	_total = 2.0 * L + TAU * R
	# Çim zemin
	var ground := StaticBody3D.new()
	add_child(ground)
	Plush.add_mesh(ground, Plush.cylinder(70.0, 1.0), Plush.wool(Color(0.36, 0.7, 0.38), 2.0, 0.05, 0.3), Vector3(0, -0.52, 0))
	# Pist şeridi
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 160
	for i in n:
		var s0 := _total * i / n
		var s1 := _total * (i + 1) / n
		var a0 := _point(s0)
		var a1 := _point(s1)
		var o0 := _outward(s0)
		var o1 := _outward(s1)
		var p := [a0 - o0 * W / 2, a0 + o0 * W / 2, a1 - o1 * W / 2, a1 + o1 * W / 2]
		for v in [p[0], p[1], p[2], p[1], p[3], p[2]]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v + Vector3.UP * 0.02)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Plush.wool(Color(0.55, 0.5, 0.62), 4.0, 0.15, 0.35)
	add_child(mi)
	# Kenar bordürü: kırmızı/beyaz yün boncuklar
	var red := Plush.wool(Color(0.95, 0.3, 0.35), 10.0)
	var white := Plush.wool(Color(0.95, 0.85, 0.7), 10.0)
	var k := 0
	var s := 0.0
	var beads := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	while s < _total:
		for side in [-1.0, 1.0]:
			beads[k % 2 + (2 if side > 0.0 else 0)].append(_point(s) + _outward(s) * side * (W / 2.0 + 0.3) + Vector3.UP * 0.2)
		s += 1.6
		k += 1
	for i in 4:
		Plush.many(self, Plush.sphere(0.42), red if i % 2 == 0 else white, beads[i])
	# Başlangıç çizgisi (dama)
	for i in 10:
		for j in 2:
			var c := Color.WHITE if (i + j) % 2 == 0 else Color(0.12, 0.1, 0.15)
			Plush.add_mesh(self, Plush.box(Vector3(0.5, 0.04, W / 10.0)), Plush.flat(c, 0.8),
				Vector3(-L / 2.0 - 0.25 + j * 0.5, 0.04, -R - W / 2.0 + W / 20.0 + i * W / 10.0))
	# Başlangıç kemeri
	var arch := Plush.wool(Color(1.0, 0.8, 0.3), 6.0)
	for side in [-1.0, 1.0]:
		Plush.add_mesh(self, Plush.cylinder(0.4, 6.0), arch, Vector3(-L / 2.0, 3.0, -R + side * (W / 2.0 + 0.8)))
	Plush.add_mesh(self, Plush.box(Vector3(1.0, 1.2, W + 2.4)), Plush.wool(Color(1.0, 0.45, 0.55), 6.0), Vector3(-L / 2.0, 6.2, -R))
	# İç alan: dönen yel değirmenleri ve dev yumaklar
	for x in [-14.0, 0.0, 14.0]:
		windmill(Vector3(x, 0, 0), [Color(1, 0.6, 0.7), Color(0.6, 0.8, 1), Color(1, 0.85, 0.4)][int(x / 14.0 + 1)], 0.9)
	for i in 14:
		var a := i * TAU / 14.0
		var d := 42.0 + randf() * 10.0
		Plush.add_mesh(self, Plush.sphere(randf_range(2.0, 3.5)), Plush.wool(Color.from_hsv(randf(), 0.45, 0.95), 5.0),
			Vector3(sin(a) * d * 1.3, 1.5, cos(a) * d * 0.7))


func _outward(s: float) -> Vector3:
	var t := (_point(s + 0.5) - _point(s - 0.5)).normalized()
	return Vector3(t.z, 0, -t.x)   # pistin dış tarafı


func _make_kart(look: Dictionary) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	# Makara gövdesi (yatay iplik makarası)
	var spool := Plush.wool(look.color, 9.0)
	Plush.add_mesh(body, Plush.cylinder(0.75, 2.4), spool, Vector3(0, 0.75, 0), Vector3(PI / 2, 0, 0))
	var wood := Plush.wool(Color(0.85, 0.62, 0.38), 5.0, 0.1)
	for z in [-1.25, 1.25]:
		Plush.add_mesh(body, Plush.cylinder(0.95, 0.18), wood, Vector3(0, 0.75, z), Vector3(PI / 2, 0, 0))
	# Düğme tekerlekler
	var btn := Plush.flat(Color(0.2, 0.18, 0.22), 0.6)
	for x in [-0.95, 0.95]:
		for z in [-1.0, 1.0]:
			Plush.add_mesh(body, Plush.cylinder(0.42, 0.28), btn, Vector3(x, 0.42, z), Vector3(0, 0, PI / 2))
	# Sürücü: peluşun küçültülmüş hali
	var driver := Node3D.new()
	driver.position = Vector3(0, 1.75, 0.25)
	driver.scale = Vector3.ONE * 0.6
	driver.rotation.y = PI
	body.add_child(driver)
	Plush.build_body(driver, look)
	# Egzozdan yün tüyü
	var p := CPUParticles3D.new()
	p.name = "Puff"
	p.amount = 20
	p.lifetime = 0.6
	p.local_coords = false
	p.mesh = Lod.of(Plush.sphere(0.12))
	p.material_override = Plush.wool(Color(1, 1, 1), 20.0)
	p.direction = Vector3(0, 0.4, -1)
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.0
	p.gravity = Vector3(0, 1.0, 0)
	p.position = Vector3(0, 0.6, -1.5)
	body.add_child(p)
	return root


func _start() -> void:
	var looks := other_looks(3)
	for i in crowd(3):
		var sp := seat(i)
		# Oyuncu ortadan başlar: bir rakip önde, biri arkada (pole avantajı yok)
		var s0: float = _total - [8.5, 4.0, 13.0, 17.5][sp]
		# Önde başlayan dış çizgide; iç (kısa) çizgi en arkadakinde
		var lane: float = [0.0, 2.0, -1.5, 1.0][sp]
		var n := _make_kart(looks[i])
		var pos := _point(s0) + _outward(s0) * lane
		var heading := (_point(s0 + 1.0) - _point(s0)).normalized()
		karts.append({"node": n, "look": looks[i], "pos": pos, "dir": heading, "speed": 0.0,
			"last_s": s0, "progress": -(_total - s0), "turbo": 0.0, "turbo_cd": 0.0,
			"lane": lane, "skill": [1.0, 1.0, 0.96, 0.98][i] + Profile.bot(-0.08, 0.0, 0.03) if not _human(i) else 1.0, "finished": false, "bot_turbo": _rng.randf_range(3, 8)})
		_place(karts[i])
		if i == 0:
			var tg := Fighter.make_tag(Tr.t("SEN"), Fighter.ME_COLOR)
			tg.position = Vector3(0, 3.6, 0)
			n.add_child(tg)
		elif net:
			var tg := Fighter.make_tag(looks[i].name, Color.WHITE)
			tg.position = Vector3(0, 3.6, 0)
			n.add_child(tg)
	hud.set_action("TURBO", "bolt")
	hud.set_jump_visible(false)
	_update_hud()


func _place(k: Dictionary) -> void:
	var n: Node3D = k.node
	n.global_position = k.pos
	n.look_at(k.pos - k.dir, Vector3.UP)   # düğümün +Z'si gidiş yönü


func _on_action() -> void:
	_turbo(karts[0])


func _turbo(k: Dictionary) -> void:
	if k.turbo_cd > 0.0:
		return
	k.turbo = 1.6
	if k == karts[0]:
		Sfx.play("whoosh")
	k.turbo_cd = 4.0
	burst(k.pos + Vector3.UP, Color(1, 0.85, 0.3), 16, 4.0)
	if k == karts[0]:
		shake(0.2)


func _emote(e: String) -> void:
	pass


# Ortak maç: herkes kendi arabasını sürer, konumunu yollar; bitiş sırasını baş telefon tutar
var _order: Array = []      ## bitirenler (yerel sıra)
var _since_first := 0.0


func _net_own() -> Variant:
	var rows := []
	for i in karts.size():
		if _mine(i):
			var k := karts[i]
			rows.append([seat(i)] + net.v_out(k.pos) + [snappedf(atan2(k.dir.x, k.dir.z), 0.001), snappedf(k.speed, 0.1),
				1 if k.turbo > 0.0 else 0, snappedf(k.progress, 0.1), 1 if k.finished else 0])
	return rows


func _net_own_in(_r: int, u: Variant) -> void:
	for row in u:
		var i := net.local(int(row[0]))
		if i < 0 or i >= karts.size() or _mine(i):
			continue
		var k := karts[i]
		k.npos = net.v_in(row, 1)
		k.ndir = Vector3(sin(float(row[4])), 0, cos(float(row[4])))
		k.age = 0.0
		k.speed = float(row[5])
		if int(row[6]) == 1 and k.turbo <= 0.0:
			burst(k.pos + Vector3.UP, Color(1, 0.85, 0.3), 16, 4.0)
		k.turbo = 0.3 if int(row[6]) == 1 else 0.0
		k.progress = float(row[7])
		if int(row[8]) == 1 and not k.finished:
			k.finished = true
			_on_finish(k)


## Başka telefondaki araba: son haberden ileriyi tahmin eder.
func _follow(k: Dictionary, delta: float) -> void:
	if not k.has("npos"):
		return
	k.age += delta
	var want: Vector3 = k.npos + k.ndir * k.speed * minf(k.age, 0.3)
	k.pos = want if k.pos.distance_to(want) > 8.0 else k.pos.lerp(want, 1.0 - exp(-delta * 14.0))
	k.dir = k.dir.lerp(k.ndir, minf(1.0, delta * 10.0)).normalized()
	k.last_s = _project(k.pos).x


func _net_world() -> Variant:
	return _order.map(func(i): return seat(i))


func _net_apply(w: Variant) -> void:
	_order = w.map(func(s): return net.local(int(s)))


func _net_over() -> bool:
	return _order.size() >= karts.size() or _since_first > 20.0


func _net_scores() -> Array:
	return range(karts.size()).map(func(i):
		return 100.0 - _order.find(i) if _order.has(i) else clampf(karts[i].progress / (LAPS * _total), 0.01, 1.0))


func _net_rank(rank: int) -> void:
	_my_rank = rank if _order.has(0) else 0


func _camera_target() -> Vector3:
	return karts[0].pos + Vector3.UP * 1.0 if not karts.is_empty() else Vector3.ZERO


func _camera_offset() -> Vector3:
	if karts.is_empty():
		return Vector3(0, 6, 9)
	var d: Vector3 = karts[0].dir
	return -d * 8.5 + Vector3.UP * 4.5


func _tick(delta: float) -> void:
	spin_decor(delta)
	if karts.is_empty():
		return
	_bump_karts()
	if not _order.is_empty():
		_since_first += delta
	for i in karts.size():
		var k: Dictionary = karts[i]
		if not _mine(i):
			_follow(k, delta)
			_place(k)
			_wobble(k, i, 0.0, delta)
			continue
		var steer := 0.0
		var gas: bool = phase == Phase.PLAY and not k.finished
		if i == 0 and not autopilot:
			steer = steer_input()
		else:
			steer = _bot_steer(k)
			k.bot_turbo -= delta
			if k.bot_turbo <= 0.0 and gas:
				k.bot_turbo = _rng.randf_range(4, 9)
				_turbo(k)
		k.turbo = maxf(0.0, k.turbo - delta)
		k.turbo_cd = maxf(0.0, k.turbo_cd - delta)
		var top: float = (TURBO_SPEED if k.turbo > 0.0 else MAX_SPEED) * k.skill
		var target: float = top if gas else 0.0
		k.speed = move_toward(k.speed, target, delta * (14.0 if gas else 20.0))
		# Direksiyon (hızla orantılı)
		var turn: float = -steer * delta * 2.4 * clampf(k.speed / 8.0, 0.0, 1.0)
		k.dir = k.dir.rotated(Vector3.UP, turn).normalized()
		k.pos += k.dir * k.speed * delta
		# Pist sınırı: bordüre sürtünce yavaşla ve içeri itil
		var pr := _project(k.pos)
		var lim := W / 2.0 - 1.0
		if absf(pr.y) > lim:
			var o := _outward(pr.x)
			k.pos -= o * (absf(pr.y) - lim) * signf(pr.y)
			k.speed *= 1.0 - delta * 2.5
			var t := (_point(pr.x + 1.0) - _point(pr.x)).normalized()
			k.dir = k.dir.lerp(t, delta * 4.0).normalized()
			if i == 0 and k.speed > 8.0:
				shake(0.08)
		# İlerleme / tur
		var ds: float = pr.x - k.last_s
		if ds < -_total / 2.0:
			ds += _total
		elif ds > _total / 2.0:
			ds -= _total
		k.progress += ds
		k.last_s = pr.x
		_place(k)
		_wobble(k, i, steer, delta)
		if not k.finished and k.progress >= LAPS * _total:
			k.finished = true
			_on_finish(k)
	if phase == Phase.PLAY:
		_update_hud()


func _wobble(k: Dictionary, i: int, steer: float, delta: float) -> void:
	var body: Node3D = k.node.get_node("Body")
	body.rotation.z = lerpf(body.rotation.z, steer * 0.15 * clampf(k.speed / 10.0, 0, 1), delta * 6.0)
	body.position.y = absf(sin(Time.get_ticks_msec() * 0.02 + i)) * 0.06 * clampf(k.speed / 10.0, 0, 1)
	(body.get_node("Puff") as CPUParticles3D).emitting = k.speed > 3.0


## Arabalar birbirinin içinden geçmez: değenler iki yana itilir.
func _bump_karts() -> void:
	for i in karts.size():
		for j in range(i + 1, karts.size()):
			var d: Vector3 = karts[j].pos - karts[i].pos
			d.y = 0
			var gap := KART_GAP - d.length()
			if gap <= 0.0:
				continue
			var n := d.normalized() if d.length() > 0.01 else _outward(karts[i].last_s)
			var both := _mine(i) == _mine(j)   # başkasının arabası yerinden oynamaz, bizimki kayar
			if _mine(i):
				karts[i].pos -= n * gap * (0.5 if both else 1.0)
			if _mine(j):
				karts[j].pos += n * gap * (0.5 if both else 1.0)


func _bot_steer(k: Dictionary) -> float:
	var pr := _project(k.pos)
	var aim: Vector3 = _point(pr.x + 7.0) + _outward(pr.x + 7.0) * k.lane * 0.6
	var to: Vector3 = aim - k.pos
	to.y = 0
	var cross: float = k.dir.cross(to.normalized()).y
	return clampf(-cross * 3.0, -1.0, 1.0)


func _rank(k: Dictionary) -> int:
	if _order.has(karts.find(k)):
		return _order.find(karts.find(k)) + 1
	var r := 1
	for o in karts:
		if o != k and o.progress > k.progress:
			r += 1
	return r


func _update_hud() -> void:
	var me: Dictionary = karts[0]
	var lap := clampi(int(floor(me.progress / _total)) + 1, 1, LAPS)
	hud.set_stats("TUR", "%d/%d" % [lap, LAPS], "SIRA", "%d/%d" % [_rank(me), karts.size()])


func _on_finish(k: Dictionary) -> void:
	burst(k.pos + Vector3.UP * 2.0, k.look.color, 30)
	if net and is_boss() and not _order.has(karts.find(k)):
		_order.append(karts.find(k))
	if net and k == karts[0]:
		hud.toast("Bitirdin! Diğerleri bekleniyor")
	if k == karts[0]:
		var r := _rank(k)
		_my_rank = r
		end_game(r == 1, "1. OLDUN!" if r == 1 else Tr.t("%d. OLDUN") % r)
	elif phase == Phase.PLAY:
		hud.toast(Tr.t("%s bitirdi!") % k.look.name)


func _time_up() -> void:
	end_game(false, "SÜRE BİTTİ")


## Madalya koşulları (minigames.gd INTRO).
func _medal_tier(won: bool) -> int:
	return Medals.tier([_my_rank == 1, _my_rank == 2, _my_rank > 0])


func _crew_looks() -> Array:
	return karts.map(func(k): return k.look)


func _crew_value(i: int) -> String:
	return "%d." % _rank(karts[i])


func _crew_out(_i: int) -> bool:
	return false
