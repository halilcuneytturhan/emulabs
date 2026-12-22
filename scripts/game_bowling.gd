extends MiniGame
## YUMAK BOLİNG: gerçek fizikli yün bowling. Nişan çubuğu sağa sola gider, bir
## dokunuşla kilitle; güç çubuğu dolup boşalır, ikinci dokunuşla yuvarla.
## Herkes 3 atış yapar; devrilen lobut = puan, strike +3 bonus.

const LANE_W := 5.0
const LANE_Z0 := 6.0     # kulvarın oyuncu ucu
const LANE_Z1 := -20.0   # lobutların arkası (çukur)
const PIN_Z := -15.0
const BALL_START := Vector3(0, 0.45, 4.0)
const TURNS := 3
var players := 4

var looks: Array = []
var scores := [0, 0, 0, 0]
var turn := 0
var state := "init"
var _st_t := 0.0
var _aim := 0.0
var _power := 0.0
var _pins: Array[RigidBody3D] = []
var _pin_home := {}
var _ball: RigidBody3D
var _thrower: Node3D
var _marker: Node3D
var _plan := {}
var _result_label: Label3D
var _ball_mat: ShaderMaterial


func _init() -> void:
	title = "Yumak Boling"
	hint = "Dokun: nişanı kilitle. Tekrar dokun: gücü seç ve yuvarla!"
	time_limit = 170.0


func _build_world() -> void:
	var lane_mat := Plush.wool(Color(0.95, 0.68, 0.38), 5.0, 0.2, 0.35)
	var ln := LANE_Z0 - LANE_Z1
	var cz := (LANE_Z0 + LANE_Z1) / 2.0
	solid(Vector3(0, -0.5, cz), Vector3(LANE_W, 1.0, ln), lane_mat)
	# Oluklar (topun düştüğü alçak şeritler)
	var gut := Plush.wool(Color(0.45, 0.38, 0.6), 6.0)
	for s in [-1.0, 1.0]:
		solid(Vector3(s * 3.45, -0.9, cz), Vector3(1.9, 1.0, ln), gut)
		solid(Vector3(s * 4.7, 0.4, cz), Vector3(0.6, 2.2, ln), Plush.wool(Color(1.0, 0.62, 0.72), 8.0, 0.4))
	# Çukur + arka perde
	solid(Vector3(0, -1.6, LANE_Z1 - 0.7), Vector3(10.0, 1.0, 2.4), gut)
	solid(Vector3(0, 1.8, LANE_Z1 - 2.0), Vector3(10.4, 6.0, 0.8), Plush.wool(Color(0.55, 0.45, 0.8), 6.0, 0.3))
	# Kulvar okları
	for i in 5:
		var x := (i - 2) * 0.8
		Plush.add_mesh(self, Plush.box(Vector3(0.22, 0.02, 0.8 + (2 - absi(i - 2)) * 0.25)), Plush.flat(Color(0.75, 0.45, 0.25), 0.9),
			Vector3(x, 0.012, -6.0 + absi(i - 2) * 0.6))
	Plush.add_mesh(self, Plush.box(Vector3(LANE_W, 0.02, 0.1)), Plush.flat(Color(0.8, 0.35, 0.3), 0.9), Vector3(0, 0.012, 2.4))
	# Zemin ve dekor
	Plush.add_mesh(self, Plush.cylinder(70.0, 1.0), Plush.wool(Color(0.38, 0.72, 0.42), 3.0, 0.2, 0.3), Vector3(0, -3.2, 0))
	for i in 4:
		windmill(Vector3(-26 + i * 17.0, -2.5, -34), [Color(1, 0.6, 0.7), Color(0.6, 0.8, 1)][i % 2], 1.4)
	clouds(10, 40.0, 14.0)
	# Nişan işareti
	_marker = Node3D.new()
	add_child(_marker)
	Plush.add_mesh(_marker, Plush.cone(0.32, 0.7), Plush.flat(Color(1, 0.85, 0.2), 0.4), Vector3(0, 0.45, 0), Vector3(PI, 0, 0))
	Plush.add_mesh(_marker, Plush.cylinder(0.35, 0.04), Plush.flat(Color(1, 0.6, 0.2), 0.4), Vector3(0, 0.04, 0))
	_marker.visible = false


func _start() -> void:
	players = crowd(4)
	looks = other_looks(players)
	hud.set_action("AT", "ball")
	hud.set_sides("SEN", "EN İYİ")
	hud.set_jump_visible(false)
	_result_label = floor_label("", Vector3(0, 3.2, -12), UI.GOLD, 80)
	_result_label.visible = false
	state = "begin"
	_update_hud()


func _on_action() -> void:
	_press()


func _on_jump() -> void:
	_press()


func _press() -> void:
	if turn >= TURNS * players or not _is_human_turn():
		return
	if state == "aim":
		state = "power"
		_st_t = 0.0
		Sfx.play("beep", -6.0)
	elif state == "power":
		_launch()


func _is_human_turn() -> bool:
	return _cur() == 0 and not autopilot


func _emote(_e: String) -> void:
	pass


func _camera_target() -> Vector3:
	if (state == "roll" or state == "result") and is_instance_valid(_ball):
		return Vector3(0, 0.8, clampf(_ball.global_position.z, -12.0, 2.0))
	return Vector3(0, 0.9, -5.0)


func _look_stays() -> bool:
	return false


func _camera_offset() -> Vector3:
	return Vector3(0, 3.6, 9.5)


## Atış sırası gelen oyuncu (yerel sıra). Ortak maçta sıra herkeste aynıdır.
func _cur() -> int:
	return net.local(turn % players) if net else turn % players


## Nişanı ve gücü atan seçer, yuvarlanma her telefonda aynı fizikle döner; lobutu atanın telefonu sayar.
func _net_own() -> Variant:
	return [turn, state, snappedf(_aim, 0.01), snappedf(_power, 0.01)] if _mine(_cur()) and state in ["aim", "power"] else null


func _net_own_in(_r: int, u: Variant) -> void:
	if int(u[0]) == turn and state in ["aim", "power"] and not _mine(_cur()):
		_aim = float(u[2])
		_power = float(u[3])


func _net_event(_r: int, ev: String, d: Dictionary) -> void:
	var t := int(d.get("t", -1))
	if t < turn or t >= TURNS * players:
		return
	if ev == "roll":
		if t > turn or state in ["begin", "result"]:
			turn = t
			_begin_turn()
		if state in ["aim", "power"]:
			_aim = clampf(float(d.get("a", 0.0)), -2.0, 2.0)
			_power = clampf(float(d.get("p", 0.5)), 0.0, 1.0)
			_launch()
	elif ev == "pts" and t == turn and state != "result":
		_score_throw(clampi(int(d.get("n", 0)), 0, 10))


func _net_world() -> Variant:
	return [turn, _by_seat(scores.slice(0, players)), state == "done"]


func _net_apply(w: Variant) -> void:
	if int(w[0]) > turn:
		turn = int(w[0])
		var list := _by_slot(w[1])
		for i in players:
			scores[i] = int(list[i])
		_result_label.visible = false
		state = "done" if turn >= TURNS * players else "begin"
		_update_hud()


func _net_over() -> bool:
	return state == "done"


func _net_scores() -> Array:
	return range(players).map(func(i): return float(scores[i]))


func _begin_turn() -> void:
	_rack()
	if is_instance_valid(_thrower):
		_thrower.queue_free()
	_thrower = avatar(looks[_cur()], Vector3(-3.5, 0, 5.4), -0.4, 0.9)
	if _cur() == 0:
		var tg := Fighter.mark_me(Fighter.make_tag(Tr.t("SEN"), Fighter.ME_COLOR))
		tg.position = Vector3(0, 3.0, 0)
		_thrower.add_child(tg)
	if not is_instance_valid(_ball):
		_make_ball()
	_ball.freeze = true
	_ball.global_position = BALL_START
	_ball.linear_velocity = Vector3.ZERO
	_ball.angular_velocity = Vector3.ZERO
	_ball_mat.set_shader_parameter("base_color", looks[_cur()].color)
	state = "aim"
	_st_t = 0.0
	_marker.visible = true
	_plan = {"aim": _rng.randfn(0.0, Profile.bot(1.5, 0.8, 0.45)), "power": _rng.randf_range(0.6, 0.9), "t1": _rng.randf_range(0.9, 1.5), "t2": _rng.randf_range(0.5, 0.9)}
	if _is_human_turn():
		hud.toast("Sıra sende! Dokun, nişanı kilitle.")
	_update_hud()


func _make_ball() -> void:
	_ball = RigidBody3D.new()
	_ball.mass = 6.0
	_ball.continuous_cd = false
	var pm := PhysicsMaterial.new()
	pm.friction = 0.35
	pm.bounce = 0.08
	_ball.physics_material_override = pm
	_ball.angular_damp = 0.15
	_ball.linear_damp = 0.0
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.42
	cs.shape = sh
	_ball.add_child(cs)
	_ball_mat = Plush.own_wool(Color.WHITE, 12.0, 0.3, 0.5)
	Plush.add_mesh(_ball, Plush.sphere(0.42), _ball_mat)
	for p in [Vector3(0.12, 0.34, 0.2), Vector3(-0.1, 0.36, 0.18), Vector3(0.0, 0.3, -0.26)]:
		Plush.add_mesh(_ball, Plush.sphere(0.06), Plush.flat(Color(0.15, 0.12, 0.2), 0.8), p)
	add_child(_ball)


func _rack() -> void:
	for p in _pins:
		if is_instance_valid(p):
			p.queue_free()
	_pins.clear()
	_pin_home.clear()
	var pm := PhysicsMaterial.new()
	pm.friction = 1.0
	pm.bounce = 0.35
	var white := Plush.wool(Color(1, 0.98, 0.94), 14.0, 0.3, 0.4)
	var red := Plush.wool(Color(0.95, 0.35, 0.4), 14.0)
	for row in 4:
		for i in row + 1:
			var p := RigidBody3D.new()
			p.mass = 0.3
			p.physics_material_override = pm
			p.linear_damp = 0.1
			p.angular_damp = 0.15
			p.continuous_cd = false
			var cs := CollisionShape3D.new()
			var sh := CylinderShape3D.new()
			sh.radius = 0.21
			sh.height = 0.95
			cs.shape = sh
			p.add_child(cs)
			Plush.add_mesh(p, Plush.capsule(0.23, 0.95), white)
			Plush.add_mesh(p, Plush.cylinder(0.232, 0.08), red, Vector3(0, 0.12, 0))
			Plush.add_mesh(p, Plush.sphere(0.2), white, Vector3(0, 0.55, 0))
			add_child(p)
			p.position = Vector3((i - row * 0.5) * 0.62, 0.49, PIN_Z - row * 0.75)
			_pins.append(p)
			_pin_home[p] = p.position


func _launch() -> void:
	if net and _mine(_cur()):
		net.say("roll", {"t": turn, "a": _aim, "p": _power})
	Sfx.play("whoosh", -4.0)
	state = "roll"
	_st_t = 0.0
	_marker.visible = false
	# Çok sert atış nişandaki kaymayı büyütür, çok yavaş atış lobutları zor devirir
	var target := Vector3(_aim * (1.0 + maxf(0.0, _power - 0.8) * 3.0), 0, -8.0)
	var dir := (target - BALL_START)
	dir.y = 0
	dir = dir.normalized()
	var speed := lerpf(6.5, 18.0, _power)
	_ball.freeze = false
	_ball.linear_velocity = dir * speed
	_ball.angular_velocity = Vector3.UP.cross(_ball.linear_velocity) / 0.42
	if is_instance_valid(_thrower):
		var tw := _thrower.create_tween()
		tw.tween_property(_thrower, "position:z", _thrower.position.z - 0.5, 0.12)
		tw.tween_property(_thrower, "position:z", _thrower.position.z, 0.3)


func _count_down() -> int:
	var n := 0
	for p in _pins:
		if not is_instance_valid(p):
			continue
		var tilt: float = p.global_basis.y.dot(Vector3.UP)
		if tilt < 0.8 or p.global_position.y < 0.2 or Vector2(p.global_position.x, p.global_position.z).distance_to(Vector2(_pin_home[p].x, _pin_home[p].z)) > 1.6:
			n += 1
	return n


func _finish_throw() -> void:
	var down := _count_down()
	if net:
		net.say("pts", {"t": turn, "n": down})
	_score_throw(down)


func _score_throw(down: int) -> void:
	var pts := down + (3 if down >= 10 else 0)
	scores[_cur()] += pts
	state = "result"
	_st_t = 0.0
	_result_label.text = "STRIKE!" if down >= 10 else (Tr.t("%d LOBUT") % down if down > 0 else "OLUK!")
	_result_label.modulate = UI.GOLD if down >= 7 else Color.WHITE
	_result_label.visible = true
	Sfx.play("win" if down >= 10 else ("coin" if down > 0 else "lose"), -6.0)
	if down >= 10:
		shake(0.3)
		burst(Vector3(0, 1.5, PIN_Z - 1.0), Color(1, 0.85, 0.3), 36, 7.0)
	elif down > 0:
		burst(Vector3(0, 1.0, PIN_Z - 1.0), looks[_cur()].color, 14, 4.0)
	_update_hud()


func _update_hud() -> void:
	var top := 0
	for i in range(1, players):
		top = maxi(top, scores[i])
	hud.set_score(scores[0], top)
	var t: int = mini(turn / players + 1, TURNS)
	hud.set_info(Tr.t("ATIŞ %d/%d  ·  SIRA: %s") % [t, TURNS, Tr.up(str(looks[_cur()].name)) if turn < TURNS * players else "-"])


func _tick(delta: float) -> void:
	spin_decor(delta)
	if phase != Phase.PLAY:
		return
	_st_t += delta
	var bot := _mine(_cur()) and not _is_human_turn()
	if net and state in ["aim", "power"]:
		if _is_human_turn() and _st_t > 12.0:
			_press()   # sırası gelen beklerse oyun takılmasın
		elif not _mine(_cur()):
			_marker.position.x = lerpf(_marker.position.x, _aim, 0.3)
			_marker.position.z = -8.0
			if is_boss() and _st_t > 32.0:
				net.say("pts", {"t": turn, "n": 0})
				_score_throw(0)
			return
	match state:
		"begin":
			_begin_turn()
		"aim":
			_aim = sin(_st_t * 2.3) * 2.0
			_marker.position = Vector3(_aim, 0.0, -8.0)
			if bot and _st_t > _plan.t1:
				_aim = clampf(_plan.aim, -2.0, 2.0)
				_marker.position.x = _aim
				state = "power"
				_st_t = 0.0
		"power":
			_power = absf(sin(_st_t * 2.6))
			hud.set_info(Tr.t("GÜÇ %%%d") % int(_power * 100))
			if bot and _st_t > _plan.t2:
				_power = _plan.power
				_launch()
		"roll":
			var gone := _ball.global_position.y < -0.5 or _ball.global_position.z < LANE_Z1 + 0.2
			if net and not _mine(_cur()):
				if is_boss() and _st_t > 12.0:
					_finish_throw()   # sayan telefondan haber gelmedi
			elif _st_t > 1.8 and (gone or _st_t > 4.6 or (_st_t > 3.0 and _all_still())):
				_finish_throw()
		"result":
			if _st_t > 1.9:
				_result_label.visible = false
				turn += 1
				if turn >= TURNS * players:
					_finish_game()
				else:
					state = "begin"


func _all_still() -> bool:
	for p in _pins:
		if is_instance_valid(p) and p.linear_velocity.length() > 0.25:
			return false
	return _ball.linear_velocity.length() < 0.4


func _finish_game() -> void:
	state = "done"
	var me: int = scores[0]
	var win := true
	for i in range(1, players):
		if scores[i] > me:
			win = false
	end_game(win, Tr.t("TOPLAM %d PUAN") % me if win else Tr.t("KAYBETTİN  (%d puan)") % me)


func _time_up() -> void:
	_finish_game()


## Madalya koşulları (minigames.gd INTRO).
func _medal_tier(won: bool) -> int:
	return Medals.tier([won, scores[0] >= 15, scores[0] >= 1])


func _crew_looks() -> Array:
	return looks


func _crew_value(i: int) -> String:
	return str(scores[i])


func _crew_out(_i: int) -> bool:
	return false
