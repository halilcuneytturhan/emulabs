extends MiniGame
## HAFIZA DÜĞMELERİ: dört renkli yün düğme sırayla yanar. Sonra sıra sende:
## düğmelere AYNI SIRAYLA bas. Yanlış düğmeye basan ya da süresi dolan elenir.
## Her turda dizi bir uzar; son kalan kazanır.

const PAD_DIST := 6.0
const PAD_R := 2.0
const MAX_LEN := 10
const COLORS := [Color(1.0, 0.38, 0.42), Color(0.36, 0.6, 1.0), Color(0.38, 0.86, 0.5), Color(1.0, 0.84, 0.3)]
const NAMES := ["KIRMIZI", "MAVİ", "YEŞİL", "SARI"]

var fighters: Array[Fighter] = []
var _out: Array = []
var _pads: Array[Node3D] = []
var _mats: Array[StandardMaterial3D] = []
var _seq: Array = []
var _round := 0
var _mode := "start"       # start | show | input | gap
var _mt := 0.0
var _show_i := 0
var _progress := {}        # Fighter -> doğru basış sayısı
var _on_pad := {}          # Fighter -> pad index (-1)
var _ai := {}
var _limit := 8.0


func _init() -> void:
	title = "Hafıza Düğmeleri"
	hint = "Düğmelerin yanış sırasını aklında tut, sonra aynı sırayla bas!"
	time_limit = 150.0
	_tie_wins = true


func _build_world() -> void:
	solid(Vector3(0, -0.5, 0), Vector3(22.0, 1.0, 22.0), Plush.wool(Color(0.98, 0.78, 0.5), 4.0, 0.25, 0.4))
	Plush.add_mesh(self, Plush.cylinder(70.0, 1.0), Plush.wool(Color(0.38, 0.7, 0.5), 3.0, 0.2, 0.3), Vector3(0, -2.2, 0))
	var wall := Plush.wool(Color(1.0, 0.7, 0.78), 8.0, 0.4)
	solid(Vector3(0, 1.2, -11.4), Vector3(23, 2.6, 0.8), wall)
	solid(Vector3(0, 1.2, 11.4), Vector3(23, 2.6, 0.8), wall)
	solid(Vector3(-11.4, 1.2, 0), Vector3(0.8, 2.6, 22), wall)
	solid(Vector3(11.4, 1.2, 0), Vector3(0.8, 2.6, 22), wall)
	fence_rect(10.8, 10.8)
	for i in 4:
		var a := PI / 4.0 + i * PI / 2.0
		var p := Vector3(sin(a) * PAD_DIST, 0, cos(a) * PAD_DIST)
		var n := Node3D.new()
		add_child(n)
		n.position = p
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = COLORS[i].darkened(0.3)
		Fighter.step_on(Plush.add_mesh(n, Plush.cylinder(PAD_R, 0.22), mat, Vector3(0, 0.11, 0)))
		var rim := TorusMesh.new()
		rim.inner_radius = PAD_R - 0.05
		rim.outer_radius = PAD_R + 0.25
		Fighter.step_on(Plush.add_mesh(n, rim, Plush.wool(COLORS[i].lightened(0.35), 10.0), Vector3(0, 0.1, 0)))
		# Renk körleri için şekil: yumak, koni, kutu, halka
		var shape_mat := Plush.wool(Color(1.0, 0.97, 0.88), 14.0, 0.3, 0.3)
		match i:
			0: Plush.add_mesh(n, Plush.sphere(0.6), shape_mat, Vector3(0, 0.7, 0))
			1: Plush.add_mesh(n, Plush.cone(0.6, 1.1), shape_mat, Vector3(0, 0.75, 0))
			2: Plush.add_mesh(n, Plush.box(Vector3(0.9, 0.9, 0.9)), shape_mat, Vector3(0, 0.65, 0))
			3:
				var t := TorusMesh.new()
				t.inner_radius = 0.3
				t.outer_radius = 0.65
				Plush.add_mesh(n, t, shape_mat, Vector3(0, 0.55, 0))
		# Üstüne basılan işaret: basık dursun, karakter içinden geçiyor gibi görünmesin
		var mark := n.get_child(n.get_child_count() - 1) as MeshInstance3D
		mark.scale.y = 0.06
		mark.position.y = 0.24
		Fighter.step_on(mark)
		_pads.append(n)
		_mats.append(mat)
	for i in 5:
		windmill(Vector3(-26 + i * 13.0, -1.0, -22), [Color(1, 0.6, 0.7), Color(0.6, 0.8, 1)][i % 2], 1.3)
	clouds(8, 40.0, 14.0)


func _start() -> void:
	var looks := other_looks(4)
	var spots := [Vector3(-1.4, 1.4, 1.4), Vector3(1.4, 1.4, 1.4), Vector3(-1.4, 1.4, -1.4), Vector3(1.4, 1.4, -1.4)]
	for i in crowd(4):
		var f := spawn_fighter(looks[i], spots[seat(i)], Vector3.BACK)
		fighters.append(f)
		_progress[f] = 0
		_on_pad[f] = -1
		name_tag(f)
		_ai[f] = {"delay": 0.0, "plan": [], "acc": minf([0.95, 0.86, 0.78][maxi(i - 1, 0)] + Profile.bot(-0.12, 0.0, 0.05), 0.98), "k": 0}
	hud.set_action("")
	_update_hud()


func _on_jump() -> void:
	fighters[0].jump_requested = true


func _emote(e: String) -> void:
	fighters[0].show_emote(e)


func _camera_target() -> Vector3:
	return Vector3.ZERO


func _camera_offset() -> Vector3:
	return Vector3(0, 17.0, 13.0)


func _alive() -> Array:
	var a: Array = []
	for f in fighters:
		if not _out.has(f):
			a.append(f)
	return a


func _light(i: int, on: bool) -> void:
	var tw := create_tween()
	tw.tween_property(_mats[i], "albedo_color", COLORS[i].lightened(0.25) if on else COLORS[i].darkened(0.3), 0.08)
	_pads[i].position.y = 0.12 if on else 0.0
	if on:
		Sfx.play("coin", -6.0, 0.8 + i * 0.22)
		var l := OmniLight3D.new()
		l.light_color = COLORS[i]
		l.light_energy = 2.0
		l.omni_range = 6.0
		_pads[i].add_child(l)
		l.position.y = 1.5
		get_tree().create_timer(0.55).timeout.connect(l.queue_free)


func _new_round() -> void:
	_round += 1
	if _seq.is_empty():
		for k in 2:
			_seq.append(_next_pad())
	_seq.append(_next_pad())
	if _round > MAX_LEN - 2:
		_done = true
		_finish_game()
		return
	for f in fighters:
		_progress[f] = 0
		_on_pad[f] = -1
		_ai[f].k = 0
		_ai[f].delay = 0.0
		_ai[f].plan = []
	_mode = "show"
	_mt = 0.0
	_show_i = -1
	hud.show_hint(Tr.t("İZLE!  (%d düğme)") % _seq.size())
	_update_hud()


func _next_pad() -> int:
	var prev: int = _seq[-1] if not _seq.is_empty() else -1
	var n := _rng.randi() % 4
	while n == prev:
		n = _rng.randi() % 4
	return n


func _update_hud() -> void:
	var left := _alive().size()
	hud.set_stats("RAUNT", str(_round), "KALAN", "%d/%d" % [left, fighters.size()])


func _tick(delta: float) -> void:
	spin_decor(delta)
	if phase != Phase.PLAY:
		for f in fighters:
			f.move_input = Vector3.ZERO
		return
	_mt += delta
	match _mode:
		"start":
			if _mt > 1.0 and is_boss():
				_new_round()
		"show":
			for f in fighters:
				f.move_input = Vector3.ZERO
			var step := 0.85
			var i := int((_mt - 0.8) / step)
			if _mt > 0.8 and i != _show_i and i < _seq.size():
				_show_i = i
				_light(_seq[i], true)
				get_tree().create_timer(0.5).timeout.connect(func(): _light(_seq[i], false))
			if _mt > 0.8 + step * _seq.size() + 0.4 and is_boss():
				_mode = "input"
				_mt = 0.0
				_limit = 6.0 + _seq.size() * 1.5
				for f in fighters:
					_on_pad[f] = -1 if _out.has(f) else _pad_at(f.center())   # üstünde durduğu düğme basış sayılmaz
				hud.show_hint("SIRA SENDE! Aynı sırayla bas")
				Sfx.play("go", -6.0)
		"input":
			_input_tick(delta)
		"gap":
			for f in fighters:
				if net and f == fighters[0] and not autopilot:
					f.move_input = Vector3.ZERO if _out.has(f) else player_move()   # son bastığı düğmeden inebilsin
					continue
				f.move_input = Vector3.ZERO if _out.has(f) or f.puppet else (Vector3(0, 0, 0) - f.center()).limit_length(1.0) * 0.5
			if _mt > 1.6 and is_boss():
				_new_round()


var _done := false   ## bütün turlar bitti


func _net_world() -> Variant:
	return [_mode, snappedf(_mt, 0.01), _seq, _round, _by_seat(fighters.map(func(f): return _progress[f]))]


func _net_apply(w: Variant) -> void:
	if int(w[3]) != _round and w[0] == "show":
		_seq = w[2].map(func(x): return clampi(int(x), 0, 3))
		_round = int(w[3])
		_show_i = -1
		for f in fighters:
			_progress[f] = 0
			_on_pad[f] = -1
			_ai[f].k = 0
			_ai[f].delay = 0.0
			_ai[f].plan = []
		hud.show_hint(Tr.t("İZLE!  (%d düğme)") % _seq.size())
	if w[0] != _mode:
		_mode = str(w[0])
		_mt = float(w[1])
		if _mode == "input":
			hud.show_hint("SIRA SENDE! Aynı sırayla bas")
			Sfx.play("go", -6.0)
		elif _mode == "gap":
			hud.show_hint(Tr.t("Aferin! Tur %d bitti") % _round)
	var list := _by_slot(w[4])
	for i in fighters.size():
		var n := int(list[i])
		if i == 0 and n > _progress[fighters[0]]:
			Sfx.play("coin", -8.0)
			hud.show_hint("%d / %d" % [n, _seq.size()])
		_progress[fighters[i]] = n
	_update_hud()


func _net_over() -> bool:
	return _done or super()


func _pad_at(c: Vector3) -> int:
	if c.y > 2.6:
		return -1
	for i in 4:
		var p := _pads[i].global_position
		if Vector2(c.x - p.x, c.z - p.z).length() < PAD_R - 0.2:
			return i
	return -1


func _input_tick(delta: float) -> void:
	var all_done := true
	for f in fighters:
		if _out.has(f):
			continue
		if f.puppet:
			pass   # başka telefon oynatıyor
		elif f == fighters[0] and not autopilot:
			f.move_input = player_move()
		else:
			_bot(f, delta)
		if not is_boss():
			continue
		var was: int = _on_pad[f]
		var pi: int = _pad_at(f.center()) if f.grounded else was   # zıplayıp üstüne inen de basmış olur
		_on_pad[f] = pi
		if pi != -1 and pi != was and _progress[f] < _seq.size():
			_press(f, pi)
		if not _out.has(f) and _progress[f] < _seq.size():
			all_done = false
	_update_hud()
	if phase != Phase.PLAY or not is_boss():
		return
	if all_done or _mt > _limit:
		for f in fighters:
			if not _out.has(f) and _progress[f] < _seq.size():
				_eliminate(f, "Süre bitti!")
		if _alive().size() <= 1 or (net == null and _out.has(fighters[0])):
			_finish_game()
			return
		_mode = "gap"
		_mt = 0.0
		hud.show_hint(Tr.t("Aferin! Tur %d bitti") % _round)


func _press(f: Fighter, pi: int) -> void:
	if pi == _seq[_progress[f]]:
		_progress[f] += 1
		if f == fighters[0]:
			Sfx.play("coin", -8.0, 0.8 + pi * 0.22)
			hud.show_hint("%d / %d" % [_progress[f], _seq.size()])
		burst(_pads[pi].global_position + Vector3.UP * 0.4, COLORS[pi], 6, 3.0)
	else:
		_eliminate(f, "Yanlış düğme!")


func _eliminate(f: Fighter, why: String) -> void:
	if _out.has(f):
		return
	_out.append(f)
	burst(f.center(), f.look.color, 22, 6.0)
	f.knock_out(Vector3(randf_range(-1, 1), 0.3, randf_range(-1, 1)).normalized())
	if f == fighters[0]:
		Sfx.play("lose", -6.0)
		hud.show_hint(why)
	else:
		hud.toast(Tr.t("%s elendi!") % f.look.name)
	_update_hud()
	if _out.has(fighters[0]) or _alive().size() <= 1:
		get_tree().create_timer(0.9).timeout.connect(func():
			if phase == Phase.PLAY:
				_finish_game())


func _bot(f: Fighter, delta: float) -> void:
	var st: Dictionary = _ai[f]
	if st.plan.is_empty():
		# Dizinin ezberlenme kalitesi: uzadıkça hata artar
		for s in _seq:
			var ok: bool = _rng.randf() < pow(st.acc, 1.0 + _seq.size() * 0.1)
			st.plan.append(s if ok else (s + 1 + _rng.randi() % 3) % 4)
		st.delay = _rng.randf_range(0.6, 1.6)
	st.delay -= delta
	if st.delay > 0.0 or st.k >= st.plan.size():
		f.move_input = Vector3.ZERO
		return
	var tp := _pads[st.plan[st.k]].global_position
	var to := tp - f.center()
	to.y = 0
	if to.length() < 0.7:
		st.k += 1
		st.delay = _rng.randf_range(0.1, 0.35)
	f.move_input = to.normalized()


func _finish_game() -> void:
	if phase == Phase.OVER:
		return
	var win: bool = not _out.has(fighters[0])
	end_game(win, Tr.t("HAFIZA USTASI! %d TUR") % _round if win else Tr.t("ELENDİN  (tur %d)") % _round)


func _time_up() -> void:
	_finish_game()


## Madalya koşulları (minigames.gd INTRO).
func _medal_tier(won: bool) -> int:
	var passed := _round - (1 if _out.has(fighters[0]) else 0)
	return Medals.tier([won, passed >= 5, passed >= 3])
