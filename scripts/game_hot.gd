extends MiniGame
## SICAK YUMAK: ateşli bir yün yumağı elden ele geçer. Yumak kimdeyken fitili
## biterse o oyuncu patlar ve elenir. Yumağı başkasına değerek ver; son kalan kazanır.

const HALF := 9.0           # arena yarı genişliği
const PASS_DIST := 1.35     # bu kadar yaklaşınca yumak geçer
const PASS_CD := 0.7        # geçtikten sonra geri alınamaz süre
const KILL_Y := -6.0

var fighters: Array[Fighter] = []
var _out: Array = []
var _ai := {}
var _holder: Fighter = null
var _fuse := 0.0
var _fuse_max := 9.0
var _cd := 0.0
var _gap := 0.0             ## patlamadan sonra yeni tura kalan süre
var _rounds := 0
var _my_passes := 0
var _ball: Node3D
var _fuse_label: Label3D


func _init() -> void:
	title = "Sıcak Yumak"
	hint = "Ateşli yumak sende kalmasın! Birine değerek ver."
	time_limit = 90.0
	_tie_wins = true


func _build_world() -> void:
	solid(Vector3(0, -0.5, 0), Vector3(HALF * 2 + 1.0, 1.0, HALF * 2 + 1.0), Plush.wool(Color(0.98, 0.78, 0.55), 4.0, 0.3, 0.4))
	# Dama desenli halı
	for x in 6:
		for z in 6:
			if (x + z) % 2 == 0:
				Plush.add_mesh(self, Plush.box(Vector3(3.0, 0.02, 3.0)), Plush.wool(Color(1.0, 0.62, 0.5), 6.0),
					Vector3((x - 2.5) * 3.0, 0.012, (z - 2.5) * 3.0))
	# Alçak yumak duvarlar
	for s in [-1.0, 1.0]:
		Plush.add_mesh(self, Plush.box(Vector3(HALF * 2 + 1.6, 0.8, 0.8)), Plush.wool(Color(0.95, 0.45, 0.4), 8.0), Vector3(0, 0.4, s * (HALF + 0.4)))
		Plush.add_mesh(self, Plush.box(Vector3(0.8, 0.8, HALF * 2 + 1.6)), Plush.wool(Color(0.95, 0.45, 0.4), 8.0), Vector3(s * (HALF + 0.4), 0.4, 0))
	fence_rect(HALF, HALF)
	# Ortada sütunlar: arkasına saklanmak için
	for p in [Vector3(-3.5, 0, -3.5), Vector3(3.5, 0, 3.5), Vector3(3.5, 0, -3.5), Vector3(-3.5, 0, 3.5)]:
		Plush.add_mesh(self, Plush.cylinder(0.7, 1.6), Plush.wool(Color(1.0, 0.85, 0.4), 8.0, 0.4), p + Vector3(0, 0.8, 0))
		Plush.add_mesh(self, Plush.sphere(0.75), Plush.wool(Color(0.55, 0.78, 1.0), 10.0, 0.4), p + Vector3(0, 1.7, 0))
		post(p, 0.7, 2.2)
	Plush.add_mesh(self, Plush.cylinder(70.0, 1.0), Plush.wool(Color(0.45, 0.72, 0.45), 3.0, 0.2, 0.3), Vector3(0, -2.2, 0))
	for i in 6:
		var a := i * TAU / 6.0
		windmill(Vector3(sin(a) * 26, -1.5, cos(a) * 26), [Color(1, 0.6, 0.7), Color(0.6, 0.8, 1), Color(1, 0.85, 0.4)][i % 3], 1.3)
	clouds(10, 45.0, 14.0)
	# Ateşli yumak
	_ball = Node3D.new()
	add_child(_ball)
	var hot := Plush.wool(Color(1.0, 0.35, 0.2), 14.0, 0.4)
	Plush.add_mesh(_ball, Plush.sphere(0.42), hot)
	var flame := StandardMaterial3D.new()
	flame.albedo_color = Color(1.0, 0.75, 0.2)
	flame.emission_enabled = true
	flame.emission = Color(1.0, 0.55, 0.1)
	flame.emission_energy_multiplier = 1.4
	for k in 3:
		var a := k * TAU / 3.0
		Plush.add_mesh(_ball, Plush.cone(0.12, 0.34), flame, Vector3(sin(a) * 0.14, 0.42, cos(a) * 0.14))
	_fuse_label = floor_label("", Vector3(0, 3.0, 0), UI.GOLD, 64)


func _start() -> void:
	var looks := other_looks(4)
	var spots := [Vector3(-6, 1.4, 6), Vector3(6, 1.4, -6), Vector3(6, 1.4, 6), Vector3(-6, 1.4, -6)]
	for i in crowd(4):
		var at: Vector3 = spots[seat(i)]
		var f := Fighter.new().setup(looks[i], at, -at * Vector3(1, 0, 1))
		f.armed = false
		add_child(f)
		name_tag(f)
		fighters.append(f)
		_ai[f] = {"wander": Vector3.ZERO, "think": 0.0, "skill": Profile.bot(0.55, 0.75, 0.95)}
	hud.set_action("")
	if is_boss():
		_new_round()


func _alive() -> Array:
	var a: Array = []
	for f in fighters:
		if not _out.has(f):
			a.append(f)
	return a


func _new_round() -> void:
	var a := _alive()
	if a.size() <= 1:
		return
	_rounds += 1
	_fuse_max = maxf(5.0, 10.0 - _rounds * 1.0) + _rng.randf_range(-0.8, 0.8)
	_fuse = _fuse_max
	_give(a[_rng.randi() % a.size()])
	_update_score()


func _give(f: Fighter) -> void:
	_holder = f
	_cd = PASS_CD
	Sfx.play("coin", -8.0, 0.8)
	if f == fighters[0]:
		hud.toast("Yumak sende! Birine değ!")
		shake(0.12)


func _update_score() -> void:
	hud.set_stats("KALAN", "%d/%d" % [_alive().size(), fighters.size()], "FİTİL", "%.0f" % maxf(0.0, _fuse))


func _on_jump() -> void:
	fighters[0].jump_requested = true


func _emote(e: String) -> void:
	fighters[0].show_emote(e)


func _camera_target() -> Vector3:
	var p := fighters[0]
	if not _out.has(p):
		return p.center().lerp(Vector3.ZERO, 0.3)
	return _holder.center() if is_instance_valid(_holder) else Vector3.ZERO


func _camera_offset() -> Vector3:
	return Vector3(0, 13, 12)


func _tick(delta: float) -> void:
	spin_decor(delta)
	if phase != Phase.PLAY:
		for f in fighters:
			f.move_input = Vector3.ZERO
		_place_ball(delta)
		return
	_cd = maxf(0.0, _cd - delta)
	for f in fighters:
		if _out.has(f):
			continue
		if f.puppet:
			pass   # başka telefon oynatıyor
		elif f == fighters[0] and not autopilot:
			f.move_input = player_move()
		else:
			_run_ai(f, delta)
		if is_boss() and f.center().y < KILL_Y:
			_explode(f)
			return
	if not is_boss():
		_fuse -= delta * float(_gap <= 0.0)
		_place_ball(delta)
		_update_score()
		return
	if _gap > 0.0:
		_gap -= delta
		if _gap <= 0.0:
			_new_round()
		_place_ball(delta)
		return
	# Yumak değince geçer
	if is_instance_valid(_holder) and _cd <= 0.0:
		for f in _alive():
			if f != _holder and f.center().distance_to(_holder.center()) < PASS_DIST:
				if _holder == fighters[0]:
					_my_passes += 1
				f.shove((f.center() - _holder.center()).normalized() * 6.0 + Vector3.UP * 2.0, 0.25)
				_give(f)
				break
	_fuse -= delta
	if _fuse <= 0.0 and is_instance_valid(_holder):
		_explode(_holder)
		return
	_place_ball(delta)
	_update_score()


func _place_ball(_delta: float) -> void:
	if _gap > 0.0 or not is_instance_valid(_holder) or _out.has(_holder):
		_ball.visible = false
		_fuse_label.text = ""
		return
	_ball.visible = true
	var t := Time.get_ticks_msec() * 0.001
	var hurry := 1.0 - clampf(_fuse / _fuse_max, 0.0, 1.0)
	_ball.global_position = _holder.center() + Vector3(0, 1.75 + sin(t * 8.0) * 0.08, 0)
	_ball.rotation.y = t * 4.0
	_ball.scale = Vector3.ONE * (1.0 + sin(t * (6.0 + hurry * 18.0)) * 0.12 * hurry)
	_fuse_label.global_position = _ball.global_position + Vector3(0, 0.9, 0)
	_fuse_label.text = "%d" % ceili(_fuse)
	_fuse_label.modulate = Color.WHITE.lerp(Color(1, 0.3, 0.25), hurry)


## Baş telefonun durumu: yumak kimde, fitil, ara.
func _net_world() -> Variant:
	return [seat(fighters.find(_holder)) if is_instance_valid(_holder) else -1, snappedf(_fuse, 0.01), snappedf(_fuse_max, 0.01), snappedf(_gap, 0.01), _rounds]


func _net_apply(w: Variant) -> void:
	if not (w is Array) or w.size() < 5:
		return
	var r := int(w[0])
	var h: Fighter = null
	if r >= 0:
		var i := net.local(r)
		if i >= 0 and i < fighters.size():
			h = fighters[i]
	if h != _holder and _holder == fighters[0] and h != null and not _out.has(fighters[0]):
		_my_passes += 1
	if h != _holder and h != null and h == fighters[0]:
		hud.toast("Yumak sende! Birine değ!")
		Sfx.play("coin", -8.0, 0.8)
	_holder = h
	_fuse = float(w[1])
	_fuse_max = maxf(1.0, float(w[2]))
	_gap = float(w[3])
	_rounds = int(w[4])


func _explode(f: Fighter) -> void:
	_out.append(f)
	burst(f.center(), Color(1.0, 0.45, 0.2), 40, 8.0)
	burst(f.center(), f.look.color, 30, 6.0)
	f.pop()
	shake(0.35 if f == fighters[0] else 0.15)
	Sfx.play("pop", -2.0)
	hud.toast("Sen patladın!" if f == fighters[0] else Tr.t("%s patladı!") % f.look.name)
	_holder = null
	_gap = 1.6
	_update_score()
	var a := _alive()
	if a.size() <= 1:
		var won := not _out.has(fighters[0])
		end_game(won, "SON KALAN SENSİN!" if won else "PATLADIN!")
	elif f == fighters[0]:
		spectate("PATLADIN!")


func _run_ai(f: Fighter, delta: float) -> void:
	var st: Dictionary = _ai[f]
	var c := f.center()
	var dir := Vector3.ZERO
	if f == _holder:
		# En yakın rakibe koş
		var best: Fighter = null
		var bd := INF
		for o in _alive():
			if o != f and c.distance_to(o.center()) < bd:
				bd = c.distance_to(o.center())
				best = o
		if best:
			dir = best.center() - c
	elif is_instance_valid(_holder) and _gap <= 0.0:
		var away := c - _holder.center()
		away.y = 0
		var d := away.length()
		if d < 7.0:
			dir = away.normalized() * (7.0 - d)
			# Kenara sıkışmasın: merkeze doğru yan kaç
			if absf(c.x) > HALF - 2.0 or absf(c.z) > HALF - 2.0:
				dir += Vector3(-c.x, 0, -c.z).normalized() * 3.0 + away.cross(Vector3.UP).normalized() * 3.0
	st.think -= delta
	if st.think <= 0.0:
		st.think = _rng.randf_range(0.5, 1.2)
		st.wander = Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * (1.0 - st.skill) * 2.0
	dir += st.wander
	dir.y = 0
	f.move_input = dir.normalized() * (0.75 + 0.25 * st.skill) if dir.length() > 0.2 else Vector3.ZERO


func _time_up() -> void:
	var won := not _out.has(fighters[0]) and _holder != fighters[0]
	end_game(won, "SÜRE BİTTİ - PATLAMADIN!" if won else "SÜRE BİTTİ")


## Madalya koşulları (minigames.gd INTRO).
func _medal_tier(won: bool) -> int:
	var r := survival_rank(fighters, _out)
	return Medals.tier([won and r == 1, r <= 2, _my_passes >= 3])
