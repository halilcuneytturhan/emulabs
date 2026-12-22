extends MiniGame
## RENK KAPMA: renkli örgü karolardan bir zemin. Bir renk söylenir; süre bitince
## o renkte olmayan bütün karolar düşer. Doğru renge koşmayan aşağı düşer ve elenir.
## Her turda süre kısalır. Ayakta en son kalan kazanır.

const GRID := 6
const STEP := 2.7
const SIZE := 2.55
const KILL_Y := -6.0
const COLORS := [Color(1.0, 0.45, 0.6), Color(0.35, 0.65, 1.0), Color(1.0, 0.82, 0.25), Color(0.35, 0.82, 0.45)]
const NAMES := ["PEMBE", "MAVİ", "SARI", "YEŞİL"]

enum Step { WAIT, CALL, DROP, BACK }

var fighters: Array[Fighter] = []
var _out: Array = []
var _ai := {}
var _tiles: Array[StaticBody3D] = []
var _target := 0
var _step := Step.WAIT
var _left := 1.5
var _rounds := 0
var _survived := 0
var _call_label: Label3D


func _init() -> void:
	title = "Renk Kapma"
	hint = "Söylenen renge koş! Diğer karolar düşer."
	time_limit = 90.0
	_tie_wins = true
	_drops = true


func _build_world() -> void:
	for x in GRID:
		for z in GRID:
			var b := StaticBody3D.new()
			b.collision_layer = Fighter.LAYER_WORLD
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = Vector3(SIZE, 0.5, SIZE)
			cs.shape = sh
			b.add_child(cs)
			var top := Plush.add_mesh(b, Plush.box(Vector3(SIZE, 0.5, SIZE)), Plush.wool(COLORS[0], 5.0, 0.3, 0.45))
			Plush.add_mesh(b, Plush.box(Vector3(SIZE + 0.06, 0.25, SIZE + 0.06)), Plush.wool(Color(0.98, 0.95, 0.9), 8.0), Vector3(0, -0.3, 0))
			b.set_meta("top", top)
			b.set_meta("home", Vector3((x - (GRID - 1) / 2.0) * STEP, 0.0, (z - (GRID - 1) / 2.0) * STEP))
			b.position = b.get_meta("home")
			add_child(b)
			_tiles.append(b)
	_paint()
	clouds(24, 55.0, -12.0)
	for i in 6:
		var a := i * TAU / 6.0 + 0.4
		windmill(Vector3(sin(a) * 26, -10, cos(a) * 26), COLORS[i % 4], 1.5)
	_call_label = floor_label("", Vector3(0, 2.6, -STEP * 3.3), Color.WHITE, 110)


## Karolara rastgele renk: her renkten en az 4 karo olsun.
func _paint() -> void:
	var cols: Array = []
	for i in _tiles.size():
		cols.append(i % COLORS.size())
	for i in range(cols.size() - 1, 0, -1):   # paylaşılan rng ile karıştır
		var j := _rng.randi_range(0, i)
		var tmp: int = cols[i]
		cols[i] = cols[j]
		cols[j] = tmp
	for i in _tiles.size():
		var k: int = cols[i]
		_tiles[i].set_meta("col", k)
		var top: MeshInstance3D = _tiles[i].get_meta("top")
		top.material_override = Plush.wool(COLORS[k], 5.0, 0.3, 0.45)


func _start() -> void:
	var looks := other_looks(4)
	var spots := [Vector3(-3, 1.4, 3), Vector3(3, 1.4, -3), Vector3(3, 1.4, 3), Vector3(-3, 1.4, -3)]
	for i in crowd(4):
		var at: Vector3 = spots[seat(i)]
		var f := Fighter.new().setup(looks[i], at, -at * Vector3(1, 0, 1))
		f.armed = false
		add_child(f)
		name_tag(f)
		fighters.append(f)
		_ai[f] = {"goal": at, "delay": 0.0, "wrong": false}
	hud.set_action("")
	_update_score()


func _alive() -> Array:
	var a: Array = []
	for f in fighters:
		if not _out.has(f):
			a.append(f)
	return a


func _call_time() -> float:
	return maxf(1.4, 3.6 - _rounds * 0.22)


func _update_score() -> void:
	hud.set_stats("KALAN", "%d/%d" % [_alive().size(), fighters.size()], "TUR", str(_rounds))


func _on_jump() -> void:
	fighters[0].jump_requested = true


func _emote(e: String) -> void:
	fighters[0].show_emote(e)


func _camera_target() -> Vector3:
	var p := fighters[0]
	if not _out.has(p):
		return p.center().lerp(Vector3.ZERO, 0.45)
	return Vector3.ZERO


func _camera_offset() -> Vector3:
	return Vector3(0, 13, 11)


func _tick(delta: float) -> void:
	spin_decor(delta)
	if phase != Phase.PLAY:
		for f in fighters:
			if is_instance_valid(f):
				f.move_input = Vector3.ZERO
		return
	_left -= delta
	if not is_boss():
		if _step == Step.CALL:
			_call_label.text = "%s  %d" % [Tr.t(NAMES[_target]), maxi(0, ceili(_left))]
	else:
		_run_steps()
	for f in fighters:
		if _out.has(f) or not is_instance_valid(f):
			continue
		if f.puppet:
			pass   # başka telefon oynatıyor
		elif f == fighters[0] and not autopilot:
			f.move_input = player_move()
		else:
			_run_ai(f, delta)
		if is_boss() and f.center().y < KILL_Y:
			_fall(f)
			if phase == Phase.OVER:
				return


func _run_steps() -> void:
	match _step:
		Step.WAIT:
			if _left <= 0.0:
				_call()
		Step.CALL:
			_call_label.text = "%s  %d" % [Tr.t(NAMES[_target]), ceili(_left)]
			var blink := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.02)
			for t in _tiles:
				if t.get_meta("col") != _target:
					var top: MeshInstance3D = t.get_meta("top")
					top.transparency = 0.35 * blink if _left < 1.0 else 0.0
			if _left <= 0.0:
				_drop()
		Step.DROP:
			if _left <= 0.0:
				_back()
		Step.BACK:
			if _left <= 0.0:
				_step = Step.WAIT
				_left = 0.6


func _cols() -> Array:
	return _tiles.map(func(t): return int(t.get_meta("col")))


func _set_cols(c: Variant) -> void:
	if not (c is Array) or c.size() != _tiles.size():
		return
	for i in _tiles.size():
		var k := clampi(int(c[i]), 0, COLORS.size() - 1)
		_tiles[i].set_meta("col", k)
		var top: MeshInstance3D = _tiles[i].get_meta("top")
		top.material_override = Plush.wool(COLORS[k], 5.0, 0.3, 0.45)


func _net_event(_r: int, ev: String, d: Dictionary) -> void:
	if is_boss():
		return
	match ev:
		"call":
			_set_cols(d.get("c"))
			_rounds = int(d.get("r", _rounds)) - 1
			_call(int(d.get("t", 0)), float(d.get("l", 2.0)))
		"drop":
			_drop()
		"back":
			_back(d.get("c"))


func _call(forced := -1, left := -1.0) -> void:
	_rounds += 1
	_target = forced if forced >= 0 else _rng.randi() % COLORS.size()
	if net and is_boss():
		net.say("call", {"t": _target, "c": _cols(), "r": _rounds, "l": _call_time()})
	_step = Step.CALL
	_left = left if left > 0.0 else _call_time()
	_call_label.modulate = COLORS[_target].lightened(0.2)
	Sfx.play("beep", -6.0)
	hud.toast(Tr.t("%s karoya koş!") % Tr.t(NAMES[_target]))
	for f in fighters:
		if not _out.has(f) and (f != fighters[0] or autopilot):
			_plan(f)
	_update_score()


func _drop() -> void:
	if net and is_boss():
		net.say("drop")
	_step = Step.DROP
	_left = 1.8
	_call_label.text = ""
	Sfx.play("pop", -8.0, 0.6)
	for t in _tiles:
		var top: MeshInstance3D = t.get_meta("top")
		top.transparency = 0.0
		if t.get_meta("col") != _target:
			t.collision_layer = 0
			var tw := create_tween()
			tw.tween_property(t, "position:y", -14.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if not _out.has(fighters[0]):
		_survived = _rounds


func _back(cols: Variant = null) -> void:
	_step = Step.BACK
	_left = 0.8
	if cols != null:
		_set_cols(cols)
	else:
		_paint()
		if net and is_boss():
			net.say("back", {"c": _cols()})
	for t in _tiles:
		var home: Vector3 = t.get_meta("home")
		if t.position.y < home.y - 0.1:
			t.position.y = home.y - 6.0
			var tw := create_tween()
			tw.tween_property(t, "position:y", home.y, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_callback(func(): t.collision_layer = Fighter.LAYER_WORLD)


func _fall(f: Fighter) -> void:
	_out.append(f)
	burst(f.center() + Vector3.UP * 3.0, f.look.color, 24)
	hud.toast("Sen düştün!" if f == fighters[0] else Tr.t("%s düştü!") % f.look.name)
	shake(0.2 if f == fighters[0] else 0.05)
	_update_score()
	if _alive().size() <= 1:
		var won := not _out.has(fighters[0])
		end_game(won, "SON AYAKTA KALAN!" if won else "DÜŞTÜN!")
	elif f == fighters[0]:
		spectate("DÜŞTÜN!")


## Bot hedefi: en yakın doğru renkli karo; zorluğa göre geç kalabilir ya da yanılabilir.
func _plan(f: Fighter) -> void:
	var st: Dictionary = _ai[f]
	var c := f.center()
	var miss := clampf(0.04 + _rounds * 0.03, 0.0, 0.45) * Profile.bot(1.6, 1.0, 0.55)
	st.wrong = _rng.randf() < miss
	var best := c
	var bd := INF
	for t in _tiles:
		var ok: bool = t.get_meta("col") == _target
		if ok == st.wrong:
			continue
		var p: Vector3 = t.get_meta("home")
		var d := Vector2(p.x - c.x, p.z - c.z).length() + _rng.randf() * 1.2
		if d < bd:
			bd = d
			best = p
	st.goal = best
	st.delay = _rng.randf_range(0.15, 0.6) * Profile.bot(1.5, 1.0, 0.6)


func _run_ai(f: Fighter, delta: float) -> void:
	var st: Dictionary = _ai[f]
	if st.delay > 0.0:
		st.delay -= delta
		f.move_input = Vector3.ZERO
		return
	var d: Vector3 = st.goal - f.center()
	d.y = 0
	f.move_input = d.normalized() * minf(1.0, d.length() * 0.8) if d.length() > 0.35 else Vector3.ZERO


func _time_up() -> void:
	var won := not _out.has(fighters[0])
	end_game(won, "SÜRE BİTTİ - AYAKTASIN!" if won else "SÜRE BİTTİ")


## Madalya koşulları (minigames.gd INTRO).
func _medal_tier(won: bool) -> int:
	var r := survival_rank(fighters, _out)
	return Medals.tier([won and r == 1, r <= 2, _survived >= 4])
