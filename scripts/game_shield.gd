extends MiniGame
## KALKAN KAPMACA: ortada parlayan örgü kalkan. Kim tutarsa saniye toplar;
## diğerleri kovalar, değince kalkanı kapar. ATIL ile ileri fırla.
## 30 saniye dolduran ya da süre sonunda en çok tutan kazanır.

const RADIUS := 15.0
const GOAL := 20.0
const STEAL_RANGE := 1.7

var fighters: Array[Fighter] = []
var holder: Fighter
var held := {}       ## look.name -> saniye
var _immune := 0.0
var _dash_cd := {}
var _shield: Node3D
var _pads: Array[Vector3] = []
var _t := 0.0
var _ai := {}


func _init() -> void:
	title = "Kalkan Kapmaca"
	hint = "Kalkanı kap ve kaç! Kovalarken ATIL. 20 saniye tutan kazanır."
	time_limit = 75.0


func _build_world() -> void:
	# Yuvarlak bahçe, şişme kenarlı
	var floor := StaticBody3D.new()
	floor.collision_layer = Fighter.LAYER_WORLD
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = RADIUS + 1.0
	cyl.height = 1.0
	cs.shape = cyl
	floor.add_child(cs)
	floor.position.y = -0.5
	add_child(floor)
	Plush.add_mesh(floor, Plush.cylinder(RADIUS + 1.0, 1.0), Plush.wool(Color(0.5, 0.8, 0.5), 3.0, 0.2, 0.35))
	var ring := TorusMesh.new()
	ring.inner_radius = 5.8
	ring.outer_radius = 6.1
	ring.rings = 48
	Fighter.step_on(Plush.add_mesh(floor, ring, Plush.flat(Color(1, 1, 1), 0.8), Vector3(0, 0.5, 0)))
	var rim := TorusMesh.new()
	rim.inner_radius = RADIUS
	rim.outer_radius = RADIUS + 1.6
	rim.rings = 64
	Plush.add_mesh(self, rim, Plush.wool(Color(1.0, 0.62, 0.72), 8.0, 0.4), Vector3(0, 0.3, 0))
	for i in 40:
		var a := i * TAU / 40.0
		var w := StaticBody3D.new()
		w.collision_layer = Fighter.LAYER_WORLD
		var ws := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(2.6, 3, 1)
		ws.shape = bs
		w.add_child(ws)
		w.position = Vector3(sin(a) * (RADIUS + 0.6), 1.5, cos(a) * (RADIUS + 0.6))
		w.rotation.y = a
		add_child(w)
	Arena.fence_ring(self, RADIUS - 0.1)
	# Engeller: yumak direkleri (üstüne çıkılamaz)
	for i in 6:
		var a := i * TAU / 6.0 + 0.5
		var p := Vector3(sin(a) * 9.5, 0, cos(a) * 9.5)
		var b := StaticBody3D.new()
		b.collision_layer = Fighter.LAYER_WORLD
		var bcs := CollisionShape3D.new()
		var bcyl := CylinderShape3D.new()
		bcyl.radius = 1.0
		bcyl.height = 12.0
		bcs.shape = bcyl
		bcs.position.y = 6.0
		b.add_child(bcs)
		add_child(b)
		b.position = p
		Plush.add_mesh(b, Plush.cylinder(1.0, 3.0), Plush.wool([Color(1, 0.85, 0.4), Color(0.6, 0.8, 1), Color(0.8, 0.65, 1)][i % 3], 7.0), Vector3(0, 1.5, 0))
		Plush.add_mesh(b, Plush.sphere(1.2), Plush.wool(Color(1, 0.6, 0.65), 8.0), Vector3(0, 3.2, 0))
	# Hız pedleri (üstünden geçen fırlar)
	for i in 3:
		var a := i * TAU / 3.0
		var p := Vector3(sin(a) * 4.0, 0.06, cos(a) * 4.0)
		_pads.append(p)
		Fighter.step_on(Plush.add_mesh(self, Plush.cylinder(1.1, 0.1), Plush.flat(Color(1, 0.85, 0.2), 0.4), p))
		Plush.add_mesh(self, Plush.cone(0.5, 0.6), Plush.flat(Color(1, 0.6, 0.2), 0.4), p + Vector3.UP * 0.2, Vector3(PI / 2, -a, 0))
	# Kenardaki yel değirmenleri
	for i in 4:
		var a := i * TAU / 4.0 + 0.8
		windmill(Vector3(sin(a) * (RADIUS + 8), 0, cos(a) * (RADIUS + 8)), [Color(1, 0.6, 0.7), Color(0.6, 0.8, 1)][i % 2], 1.2)
	# Kalkan
	_shield = Node3D.new()
	add_child(_shield)
	var disc := Plush.wool(Color(0.35, 0.6, 1.0), 10.0, 0.5)
	Plush.add_mesh(_shield, Plush.cylinder(0.75, 0.2), disc, Vector3.ZERO, Vector3(PI / 2, 0, 0))
	var gold := Plush.flat(Color(1, 0.8, 0.2), 0.3)
	gold.metallic = 0.6
	var edge := TorusMesh.new()
	edge.inner_radius = 0.68
	edge.outer_radius = 0.86
	Plush.add_mesh(_shield, edge, gold, Vector3.ZERO, Vector3(PI / 2, 0, 0))
	Plush.add_mesh(_shield, Plush.sphere(0.25), gold, Vector3(0, 0, 0.12))
	var glow := OmniLight3D.new()
	glow.light_color = Color(1, 0.85, 0.4)
	glow.light_energy = 1.5
	glow.omni_range = 4.0
	_shield.add_child(glow)


func _start() -> void:
	var looks := other_looks(4)
	for i in crowd(4):
		var a := seat(i) * TAU / 4.0
		var p := Vector3(sin(a) * 11.0, 0, cos(a) * 11.0)
		var f := spawn_fighter(looks[i], p, -p)
		fighters.append(f)
		held[f.look.name] = 0.0
		name_tag(f)
		_ai[f] = {"think": 0.0, "goal": Vector3.ZERO}
	_shield.position = Vector3(0, 1.4, 0)
	hud.set_action("ATIL", "bolt")
	hud.set_sides("SEN", "EN İYİ")
	_update_hud()


func _on_jump() -> void:
	fighters[0].jump_requested = true


func _on_action() -> void:
	_dash(fighters[0])


func _emote(e: String) -> void:
	fighters[0].show_emote(e)


func _dash(f: Fighter) -> void:
	if _dash_cd.get(f, 0.0) > 0.0:
		return
	_dash_cd[f] = 1.8
	var d := f.face_dir
	var mv := Vector3(f.move_input.x, 0, f.move_input.z)
	if mv.length() > 0.2:
		d = mv.normalized()
	f.stun = 0.25
	f.torso.apply_central_impulse(d * 30.0 + Vector3.UP * 3.0)
	burst(f.center() - Vector3.UP * 0.8, Color(1, 1, 1), 8, 3.0)


func _update_hud() -> void:
	var me: float = held[fighters[0].look.name]
	var top := 0.0
	for f in fighters:
		if f != fighters[0]:
			top = maxf(top, held[f.look.name])
	hud.set_score(int(me), int(top))
	var who: String = Tr.t("SENDE!") if holder == fighters[0] else (Tr.t("%s'DA") % Tr.up(holder.look.name) if holder else Tr.t("ORTADA"))
	hud.set_info(Tr.t("KALKAN %s   ·   HEDEF %d sn") % [who, int(GOAL)])


func _camera_target() -> Vector3:
	return fighters[0].center()


func _camera_offset() -> Vector3:
	return Vector3(0, 11, 11)


func _give(f: Fighter) -> void:
	if holder == f:
		return
	var prev := holder
	holder = f
	_immune = 1.2
	Sfx.play("coin", -6.0)
	burst(f.center() + Vector3.UP, Color(1, 0.85, 0.3), 24, 6.0)
	if prev:
		prev.shove((prev.center() - f.center()).normalized() * 14.0 + Vector3.UP * 4.0, 0.5)
	if f == fighters[0]:
		hud.toast("Kalkan sende! Kaç!")
		shake(0.2)
	elif prev == fighters[0]:
		hud.toast(Tr.t("%s kalkanı kaptı!") % f.look.name)
		f.show_emote("haha")


func _net_world() -> Variant:
	return [seat(fighters.find(holder)) if holder else -1, _by_seat(fighters.map(func(f): return snappedf(held[f.look.name], 0.1)))]


func _net_apply(w: Variant) -> void:
	var h := net.local(int(w[0])) if int(w[0]) >= 0 else -1
	if h >= 0 and fighters[h] != holder:
		var was := holder
		holder = null   # savurma haberi baş telefondan ayrıca gelir
		_give(fighters[h])
		if was == fighters[0]:
			hud.toast(Tr.t("%s kalkanı kaptı!") % fighters[h].look.name)
	var list := _by_slot(w[1])
	for i in fighters.size():
		held[fighters[i].look.name] = float(list[i])


func _net_over() -> bool:
	return held.values().max() >= GOAL


func _net_scores() -> Array:
	return fighters.map(func(f): return snappedf(held[f.look.name], 0.1))


func _tick(delta: float) -> void:
	spin_decor(delta)
	_t += delta
	for f in _dash_cd.keys():
		_dash_cd[f] = maxf(0.0, _dash_cd[f] - delta)
	# Kalkan: yerdeyse döner, birindeyse başının üstünde
	if holder:
		_shield.global_position = holder.center() + Vector3.UP * 1.6
		_shield.rotation.y = _t * 3.0
	else:
		_shield.position.y = 1.4 + sin(_t * 3.0) * 0.2
		_shield.rotation.y = _t * 1.5
	if phase != Phase.PLAY:
		for f in fighters:
			f.move_input = Vector3.ZERO
		return
	_immune = maxf(0.0, _immune - delta)
	for i in fighters.size():
		var f := fighters[i]
		if f.puppet:
			pass   # başka telefon oynatıyor
		elif f == fighters[0] and not autopilot:
			f.move_input = player_move()
		else:
			_run_ai(f, delta)
		# Hız pedi
		for p in _pads if not f.puppet else []:
			if Vector2(f.center().x - p.x, f.center().z - p.z).length() < 1.1 and f.stun <= 0.0 and f.grounded:
				var d := Vector3(f.move_input.x, 0, f.move_input.z)
				f.stun = 0.3
				f.torso.apply_central_impulse((d.normalized() if d.length() > 0.1 else f.face_dir) * 28.0 + Vector3.UP * 5.0)
				burst(p + Vector3.UP * 0.3, Color(1, 0.85, 0.2), 10, 4.0)
		if not is_boss():
			continue
		# Kalkanı yerden al
		if holder == null and f.center().distance_to(_shield.global_position) < 1.8 and f == _nearest_to_shield():
			_give(f)
	if not is_boss():
		_update_hud()
		return
	# Kapma
	if holder and _immune <= 0.0:
		# Birden çok kişi yetişirse en yakındaki alır (liste sırası avantaj vermesin)
		var best: Fighter = null
		var bd := STEAL_RANGE
		for f in fighters:
			var d := f.center().distance_to(holder.center())
			if f != holder and d < bd:
				bd = d
				best = f
		if best:
			_give(best)
	if holder:
		held[holder.look.name] += delta
		if held[holder.look.name] >= GOAL:
			_finish()
			if phase == Phase.OVER:
				return
	_update_hud()


func _run_ai(f: Fighter, delta: float) -> void:
	f.pace = Profile.bot(0.86, 1.0, 1.07)
	var st: Dictionary = _ai[f]
	var c := f.center()
	var mv := Vector3.ZERO
	if holder == null:
		mv = _shield.global_position - c
	elif holder == f:
		# Kaç: en yakın kovalayıcıdan uzaklaş, kenardan merkeze doğru kay
		var away := Vector3.ZERO
		for o in fighters:
			if o != f:
				var d := c - o.center()
				d.y = 0
				away += d.normalized() / maxf(d.length(), 1.0)
		away = away.normalized()
		var r := Vector3(c.x, 0, c.z)
		if r.length() > RADIUS - 4.0:
			away = (away - r.normalized() * 1.2).normalized()
		st.think -= delta
		if st.think <= 0.0:
			st.think = 0.6
			st.goal = away.rotated(Vector3.UP, _rng.randf_range(-0.6, 0.6))
		mv = st.goal
	else:
		var tgt := holder.center() + holder.velocity() * 0.3
		mv = tgt - c
		if mv.length() < 4.5 and mv.length() > 1.5 and _rng.randf() < 0.04:
			f.move_input = mv.normalized()
			_dash(f)
	mv.y = 0
	f.move_input = mv.normalized() * (0.92 if holder != f else 1.0)
	if _rng.randf() < 0.004:
		f.jump_requested = true


func _finish() -> void:
	var me: float = held[fighters[0].look.name]
	var win := true
	for f in fighters:
		if f != fighters[0] and held[f.look.name] >= me:
			win = false
	end_game(win, Tr.t("KALKAN SENİN! %d sn") % int(me) if win else "KAYBETTİN")


func _time_up() -> void:
	_finish()


## Madalya koşulları (minigames.gd INTRO).
func _medal_tier(won: bool) -> int:
	var s: float = held.get(fighters[0].look.name, 0.0)
	return Medals.tier([s >= GOAL, s >= 10.0, s > 0.0])


## Kalkana en yakın oyuncu (aynı anda yetişenlerde liste sırası avantaj vermesin).
func _nearest_to_shield() -> Fighter:
	var best: Fighter = null
	var bd := INF
	for f in fighters:
		var d := f.center().distance_to(_shield.global_position)
		if d < bd:
			bd = d
			best = f
	return best


func _crew_value(i: int) -> String:
	return str(int(held[fighters[i].look.name]))
