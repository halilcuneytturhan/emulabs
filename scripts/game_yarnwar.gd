extends MiniGame
## YUMAK SAVAŞI: 2'ye 2 takım, ortada yün ağ. Gerçek fizikli yumaklar yay
## çizerek uçar, siperlere çarpıp sekebilir. Herkesin 3 canı var; ATIŞ
## en yakın rakibe nişan alır. Rakip takımı tamamen patlatan kazanır.

const HALF_L := 12.0
const HALF_W := 7.0
const MAX_HP := 3
const FLIGHT := 0.85

var fighters: Array[Fighter] = []
var team := {}        # Fighter -> 0 (bizim) | 1 (rakip)
var hp := {}
var _balls: Array = []   # {node, life, team}
var _cd := {}
var _ai := {}
var _covers: Array = []
var _t := 0.0
var my_hits := 0   ## oyuncunun isabetleri (madalya)
var spread_scale := 1.0   ## nişan sapması çarpanı (fizik testi 0 verir)


func _init() -> void:
	title = "Yumak Savaşı"
	hint = "ATIŞ'a bas: en yakın rakibe yumak fırlat! Siperin arkasına saklan."
	time_limit = 80.0


func _build_world() -> void:
	solid(Vector3(0, -0.5, 0), Vector3(HALF_L * 2 + 2, 1.0, HALF_W * 2 + 2), Plush.wool(Color(0.4, 0.74, 0.5), 4.0, 0.25, 0.4))
	# Takım yarıları
	Plush.add_mesh(self, Plush.box(Vector3(HALF_L, 0.02, HALF_W * 2)), Plush.wool(Color(0.45, 0.7, 1.0), 6.0, 0.2, 0.3), Vector3(-HALF_L / 2.0, 0.012, 0))
	Plush.add_mesh(self, Plush.box(Vector3(HALF_L, 0.02, HALF_W * 2)), Plush.wool(Color(1.0, 0.55, 0.55), 6.0, 0.2, 0.3), Vector3(HALF_L / 2.0, 0.012, 0))
	Plush.add_mesh(self, Plush.cylinder(80.0, 1.0), Plush.wool(Color(0.36, 0.68, 0.4), 3.0, 0.2, 0.3), Vector3(0, -2.2, 0))
	# Duvarlar (sınır)
	var wall := Plush.wool(Color(1.0, 0.82, 0.45), 8.0, 0.3)
	solid(Vector3(0, 1.2, -HALF_W - 1.0), Vector3(HALF_L * 2 + 2, 2.6, 0.8), wall)
	solid(Vector3(0, 1.2, HALF_W + 1.0), Vector3(HALF_L * 2 + 2, 2.6, 0.8), wall)
	solid(Vector3(-HALF_L - 1.0, 1.2, 0), Vector3(0.8, 2.6, HALF_W * 2 + 2), wall)
	solid(Vector3(HALF_L + 1.0, 1.2, 0), Vector3(0.8, 2.6, HALF_W * 2 + 2), wall)
	# Orta ağ (görsel; yumaklar üstünden geçer)
	for z in range(-6, 7, 2):
		Plush.add_mesh(self, Plush.cylinder(0.14, 2.4), Plush.wool(Color(1.0, 0.85, 0.4), 8.0), Vector3(0, 1.2, z))
	for y in [0.7, 1.4, 2.1]:
		Plush.add_mesh(self, Plush.box(Vector3(0.05, 0.05, HALF_W * 2)), Plush.flat(Color.WHITE, 0.8), Vector3(0, y, 0))
	# Karakter ne sahadan çıkar ne de ağdan geçer
	fence_rect(HALF_L + 0.4, HALF_W + 0.4)
	fence(Vector3(0, 6, 0), Vector3(0.5, 16, HALF_W * 2 + 2))
	# Siperler: yumuşak büyük yastıklar
	var spots := [Vector3(-5.5, 0, -3.0), Vector3(-5.5, 0, 3.2), Vector3(5.5, 0, -3.2), Vector3(5.5, 0, 3.0)]
	for i in spots.size():
		var c := solid(spots[i] + Vector3(0, 0.85, 0), Vector3(1.4, 1.7, 2.6), Plush.wool([Color(0.72, 0.86, 1.0), Color(0.72, 0.86, 1.0), Color(1.0, 0.72, 0.78), Color(1.0, 0.72, 0.78)][i], 9.0, 0.35, 0.45))
		_covers.append(c)
	for i in 4:
		windmill(Vector3(-27 + i * 18.0, -1.0, -24), [Color(1, 0.6, 0.7), Color(0.6, 0.8, 1)][i % 2], 1.4)
	clouds(8, 45.0, 14.0)


func _start() -> void:
	var looks := other_looks(4)
	var spawns := [Vector3(-9, 1.4, 1.5), Vector3(-9, 1.4, -3.5), Vector3(9, 1.4, 1.5), Vector3(9, 1.4, -3.5)]
	var half := crowd(4) / 2
	var teams := range(crowd(4)).map(func(i): return 0 if i < half else 1)
	for i in crowd(4):
		var at: Vector3 = spawns[i]
		if net:
			at = spawns[seat(i) / 2]
			if teams[i] == 1:
				at = Vector3(-at.x, at.y, -at.z)
		var f := spawn_fighter(looks[i], at, Vector3.RIGHT if teams[i] == 0 else Vector3.LEFT)
		fighters.append(f)
		team[f] = teams[i]
		hp[f] = MAX_HP
		_cd[f] = _rng.randf_range(0.5, 1.2)
		_ai[f] = {"goal": at, "think": 0.0}
		name_tag(f, Fighter.ME_COLOR if teams[i] == 0 else Fighter.RIVAL_COLOR)
	hud.set_sides("TAKIMIN", "RAKİP")
	hud.set_action("ATIŞ", "wool")
	hud.set_jump_visible(false)
	_update_hud()


func _on_action() -> void:
	_throw(fighters[0])


func _on_jump() -> void:
	_throw(fighters[0])


func _emote(e: String) -> void:
	fighters[0].show_emote(e)


func _enemy_of(f: Fighter) -> Fighter:
	var best: Fighter = null
	var bd := INF
	for o in fighters:
		if team[o] != team[f] and o.alive and not o.popped:
			var d := f.center().distance_to(o.center())
			# Oyuncu için: baktığı yöne yakın olanı tercih et
			if f == fighters[0]:
				var dir := (o.center() - f.center())
				dir.y = 0
				d -= maxf(0.0, f.face_dir.dot(dir.normalized())) * 6.0
			if d < bd:
				bd = d
				best = o
	return best


func _throw(f: Fighter) -> void:
	if phase != Phase.PLAY or not f.alive or _cd[f] > 0.0:
		return
	var tgt := _enemy_of(f)
	if tgt == null:
		return
	_cd[f] = 1.05 if f == fighters[0] else _rng.randf_range(1.1, 1.7) * Profile.bot(1.5, 1.0, 0.75)
	var origin := f.center() + Vector3(0, 0.7, 0) + (tgt.center() - f.center()).normalized() * Vector3(1, 0, 1) * 0.9
	var d := tgt.center() - origin
	d.y = 0
	var T := clampf(d.length() / 15.0, 0.55, 1.1)
	var lead := tgt.velocity() * T * 0.8
	lead.y = 0
	var aim := tgt.center() + lead
	# Otomatik nişan kusursuz değil: oyuncu botlardan biraz daha isabetli.
	var spread := (0.55 if f == fighters[0] else Profile.bot(1.5, 0.9, 0.6)) * spread_scale
	aim += Vector3(_rng.randfn(0.0, spread * 0.85), 0, _rng.randfn(0.0, spread))
	var g: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
	var delta := aim - origin
	var v := Vector3(delta.x / T, delta.y / T + 0.5 * g * T, delta.z / T)
	_fling(f, origin, v)
	if net:
		net.say("throw", {"r": seat(fighters.find(f)), "o": net.v_out(origin), "v": net.v_out(v)})
	# Atış hareketi: ileri hafif atılım + yön
	f.face_dir = (Vector3(d.x, 0, d.z)).normalized()
	f.torso.apply_central_impulse(f.face_dir * 1.6 + Vector3.UP * 1.2)


func _net_event(r: int, ev: String, d: Dictionary) -> void:
	if ev != "throw":
		return
	var i := net.local(int(d.get("r", -1)))
	if i < 0 or i >= fighters.size() or not fighters[i].puppet or not fighters[i].alive or not (int(d.r) == r or r == net.boss):
		return
	var at := net.v_in(d.get("o"))
	_fling(fighters[i], at if at.distance_to(fighters[i].center()) < 6.0 else fighters[i].center(), net.v_in(d.get("v")).limit_length(40.0))


func _net_world() -> Variant:
	return _by_seat(fighters.map(func(f): return hp[f]))


func _net_apply(w: Variant) -> void:
	var list := _by_slot(w)
	for i in fighters.size():
		var f := fighters[i]
		if int(list[i]) < hp[f]:
			f.hurt = 1.0
			Sfx.play("hit", -4.0)
			if int(list[i]) <= 0:
				hud.toast("Sen patladın!" if i == 0 else Tr.t("%s patladı!") % f.look.name)
		hp[f] = int(list[i])
	_update_hud()


func _net_over() -> bool:
	var t := _totals()
	return t[0] <= 0 or t[1] <= 0


func _net_scores() -> Array:
	var t := _totals()
	return fighters.map(func(f): return float(t[team[f]]))


## Yumağı havaya bırakır; ortak maçta her telefonda aynı atış çizilir.
func _fling(f: Fighter, origin: Vector3, v: Vector3) -> void:
	var b := RigidBody3D.new()
	b.mass = 0.6
	b.continuous_cd = false
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.35
	pm.friction = 0.8
	b.physics_material_override = pm
	b.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	b.linear_damp = 0.0
	b.angular_damp = 0.5
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.3
	cs.shape = sh
	b.add_child(cs)
	var col: Color = f.look.color
	Plush.add_mesh(b, Plush.sphere(0.3), Plush.wool(col.lightened(0.2), 18.0, 0.3, 0.5))
	Plush.add_mesh(b, Plush.cylinder(0.31, 0.06), Plush.wool(Color(1.0, 0.85, 0.4), 20.0), Vector3(0, 0.05, 0))
	add_child(b)
	b.global_position = origin
	b.linear_velocity = v
	b.angular_velocity = Vector3(_rng.randf_range(-8, 8), _rng.randf_range(-8, 8), _rng.randf_range(-8, 8))
	_balls.append({"node": b, "life": 0.0, "team": team[f], "by": f})
	Sfx.play("throw", -8.0, 1.2)


func _camera_target() -> Vector3:
	var f := fighters[0]
	if f.alive and not f.popped:
		return Vector3(0.0, 0.0, f.center().z * 0.35)
	for m in fighters:
		if team[m] == team[f] and hp[m] > 0:
			return Vector3(0.0, 0.0, m.center().z * 0.35)
	return Vector3.ZERO


func _camera_offset() -> Vector3:
	return Vector3(-15.0 if team[fighters[0]] == 0 else 15.0, 13.0, 2.0)


func _totals() -> Array:
	var a := 0
	var b := 0
	for f in fighters:
		if team[f] == 0:
			a += hp[f]
		else:
			b += hp[f]
	return [a, b]


func _update_hud() -> void:
	var t := _totals()
	hud.set_score(t[0], t[1])
	hud.set_info(Tr.t("CANIN %d") % hp[fighters[0]])


func _tick(delta: float) -> void:
	spin_decor(delta)
	if phase != Phase.PLAY:
		for f in fighters:
			f.move_input = Vector3.ZERO
		return
	_t += delta
	for f in fighters:
		_cd[f] = maxf(0.0, _cd[f] - delta)
		if not f.alive or f.popped:
			continue
		if f.puppet:
			continue
		if f == fighters[0] and not autopilot:
			f.move_input = player_move()
			if f.move_input.length() < 0.1:
				var e := _enemy_of(f)
				if e:
					var d := e.center() - f.center()
					d.y = 0
					f.face_dir = d.normalized()
		else:
			_run_ai(f, delta)
		# Kendi yarısında tut
		var sx := -1.0 if team[f] == 0 else 1.0
		var depth := f.center().x * sx   # kendi yarısında >0
		if depth < 1.2:
			f.torso.apply_central_force(Vector3(sx * (1.2 - depth) * 260.0, 0, 0))
	_update_balls(delta)


func _run_ai(f: Fighter, delta: float) -> void:
	var st: Dictionary = _ai[f]
	st.think -= delta
	var sx := -1.0 if team[f] == 0 else 1.0
	if st.think <= 0.0:
		st.think = _rng.randf_range(0.8, 1.8)
		# Siper arkası ya da rastgele nokta
		if _rng.randf() < 0.5:
			var cvr: StaticBody3D = _covers[(0 if team[f] == 0 else 2) + _rng.randi() % 2]
			st.goal = cvr.position + Vector3(sx * 1.8, 0, 0)
			st.goal.y = 1.4
		else:
			st.goal = Vector3(sx * _rng.randf_range(2.5, HALF_L - 2.0), 1.4, _rng.randf_range(-HALF_W + 1.5, HALF_W - 1.5))
	var to: Vector3 = st.goal - f.center()
	to.y = 0
	f.move_input = to.normalized() * (0.9 if to.length() > 0.8 else 0.0)
	if _cd[f] <= 0.0:
		var e := _enemy_of(f)
		if e and f.center().distance_to(e.center()) < 19.0:
			_throw(f)


func _update_balls(delta: float) -> void:
	for i in range(_balls.size() - 1, -1, -1):
		var bd: Dictionary = _balls[i]
		var b: RigidBody3D = bd.node
		bd.life += delta
		if not is_instance_valid(b):
			_balls.remove_at(i)
			continue
		var hit := false
		if b.global_position.y < 0.45:
			bd["dead"] = true   # yere değen yumak artık vurmaz
		for f in fighters if not bd.has("dead") else []:
			if team[f] == bd.team or not f.alive or f.popped:
				continue
			var p := b.global_position - f.center()
			if Vector2(p.x, p.z).length() < 0.85 and p.y > -1.3 and p.y < 1.5:
				if bd.get("by") == fighters[0]:
					my_hits += 1
				if is_boss():
					_hit(f, b)
				else:
					burst(b.global_position, f.look.color.lightened(0.3), 16, 5.0)   # canı baş telefon düşürür
					b.queue_free()
				hit = true
				break
		if hit or bd.life > 3.5 or b.global_position.y < -3.0:
			if not hit:
				b.queue_free()
			_balls.remove_at(i)


func _hit(f: Fighter, b: RigidBody3D) -> void:
	var dir := b.linear_velocity
	dir.y = 0
	dir = dir.normalized() if dir.length() > 0.1 else Vector3.UP
	burst(b.global_position, f.look.color.lightened(0.3), 16, 5.0)
	b.queue_free()
	hp[f] -= 1
	f.hurt = 1.0
	Sfx.play("hit", -4.0)
	if hp[f] <= 0:
		f.pop()
		burst(f.center(), f.look.color, 36, 7.0)
		shake(0.3)
		hud.toast("Sen patladın!" if f == fighters[0] else Tr.t("%s patladı!") % f.look.name)
		if f == fighters[0] and net == null and _team_alive(team[f]) > 0:
			spectate("Sen patladın!")   # takım arkadaşın sürdürür
	else:
		f.shove(dir * 9.0 + Vector3.UP * 4.0, 0.5)
		if f == fighters[0]:
			shake(0.2)
	_update_hud()
	_check_end()


func _check_end() -> void:
	var t := _totals()
	if t[1] <= 0:
		end_game(true, "RAKİP TAKIM PATLADI!")
	elif t[0] <= 0:
		end_game(false, "TAKIMIN PATLADI")


func _team_alive(tm: int) -> int:
	var n := 0
	for f in fighters:
		if team[f] == tm and hp[f] > 0:
			n += 1
	return n


func _time_up() -> void:
	var t := _totals()
	end_game(t[0] > t[1], Tr.t("SÜRE BİTTİ - %d : %d") % [t[0], t[1]] if t[0] > t[1] else ("BERABERE" if t[0] == t[1] else ""))


## Madalya koşulları (minigames.gd INTRO).
func _medal_tier(won: bool) -> int:
	return Medals.tier([won, my_hits >= 2, my_hits >= 1])


func _is_mate(i: int) -> bool:
	return i < fighters.size() / 2


func _crew_value(i: int) -> String:
	return str(maxi(0, hp[fighters[i]]))
