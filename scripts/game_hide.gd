extends MiniGame
## SAKLAMBAÇ: avcı gözleri kapalı sayarken yün eşyaların arasına karış.
## SAKLAN'a basınca en yakın eşyaya dönüşürsün ve hareketsiz kalırsın.
## Avcı açıkta yakalar; eşya sanıp denk gelirse de bulur. Süre bitene kadar sağ kal!

const RADIUS := 15.0
const COUNT_SECS := 8.0
const PROP_COUNT := 26
const CATCH_RANGE := 1.9   ## gövde gövdeye değince 1.2
const KINDS := ["pillow", "ball", "mushroom", "pot", "cube", "cactus"]

var seeker: Fighter
var hiders: Array[Fighter] = []
var _props: Array = []        # {pos, kind, node}
var _caught: Array = []
var _disguise := {}           # Fighter -> Node3D
var _hider_state := {}        # Fighter -> {kind, still}
var _ai := {}
var _t := 0.0
var _s_target := {}
var _s_inspect := 0.0
var _seen := {}               # Fighter -> süre (avcının görüş alanında)
var _checked := {}
var _count_label: Label3D
var _safe_for := INF          ## yakalanana kadar saklandığı süre


func _init() -> void:
	title = "Saklambaç"
	hint = "Avcı sayarken eşyalara karış! SAKLAN'a bas ve kıpırdama."
	time_limit = 66.0
	_tie_wins = true


func _build_world() -> void:
	solid(Vector3(0, -0.5, 0), Vector3(RADIUS * 2.2, 1.0, RADIUS * 2.2), Plush.wool(Color(0.42, 0.76, 0.4), 4.0, 0.25, 0.4))
	# Halı deseni
	Fighter.step_on(Plush.add_mesh(self, Plush.cylinder(RADIUS * 0.7, 0.03), Plush.wool(Color(0.98, 0.76, 0.5), 6.0), Vector3(0, 0.015, 0)))
	var ring := TorusMesh.new()
	ring.inner_radius = RADIUS * 0.7
	ring.outer_radius = RADIUS * 0.7 + 0.5
	Fighter.step_on(Plush.add_mesh(self, ring, Plush.wool(Color(1.0, 0.62, 0.72), 8.0), Vector3(0, 0.05, 0)))
	# Çit
	for i in 44:
		var a := i * TAU / 44.0
		var w := StaticBody3D.new()
		w.collision_layer = Fighter.LAYER_WORLD
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(2.4, 3, 0.8)
		cs.shape = bs
		w.add_child(cs)
		add_child(w)
		w.position = Vector3(sin(a) * (RADIUS + 0.4), 1.5, cos(a) * (RADIUS + 0.4))
		w.rotation.y = a
		Plush.add_mesh(w, Plush.box(Vector3(2.3, 1.6, 0.6)), Plush.wool(Color(1.0, 0.85, 0.6) if i % 2 == 0 else Color(1.0, 0.7, 0.75), 8.0, 0.3), Vector3(0, -0.5, 0))
	for i in 5:
		var a := i * TAU / 5.0 + 0.4
		windmill(Vector3(sin(a) * (RADIUS + 9), 0, cos(a) * (RADIUS + 9)), [Color(1, 0.6, 0.7), Color(0.6, 0.8, 1)][i % 2], 1.2)
	Arena.fence_ring(self, RADIUS - 0.25)
	clouds(8, 45.0, 14.0)
	_scatter_props()


func _scatter_props() -> void:
	var tries := 0
	while _props.size() < PROP_COUNT and tries < 500:
		tries += 1
		var a := _rng.randf() * TAU
		var d := sqrt(_rng.randf()) * (RADIUS - 2.0)
		var p := Vector3(sin(a) * d, 0, cos(a) * d)
		if p.length() < 3.0:
			continue
		var ok := true
		for q in _props:
			if p.distance_to(q.pos) < 3.0:
				ok = false
				break
		if not ok:
			continue
		var kind: String = KINDS[_props.size() % KINDS.size()]
		var node := make_prop(kind, _rng.randi() % 5)
		add_child(node)
		node.position = p
		node.rotation.y = _rng.randf() * TAU
		_add_prop_collider(node, kind)
		_props.append({"pos": p, "kind": kind, "node": node})


static func prop_height(kind: String) -> float:
	return {"pillow": 0.7, "ball": 1.5, "mushroom": 1.4, "pot": 1.5, "cube": 1.1, "cactus": 1.9}.get(kind, 1.0)


func _add_prop_collider(node: Node3D, kind: String) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = Fighter.LAYER_WORLD
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.7
	sh.height = prop_height(kind)
	cs.shape = sh
	cs.position.y = prop_height(kind) / 2.0
	b.add_child(cs)
	node.add_child(b)


## Yün eşya görseli (hem sahnede hem de saklanan oyuncunun kılığı).
func make_prop(kind: String, ci: int) -> Node3D:
	var pal := [Color(1.0, 0.5, 0.65), Color(0.4, 0.7, 1.0), Color(1.0, 0.8, 0.3), Color(0.55, 0.85, 0.5), Color(0.7, 0.55, 1.0)]
	var col: Color = pal[ci % pal.size()]
	var m := Plush.wool(col, 10.0, 0.3, 0.45)
	var n := Node3D.new()
	match kind:
		"pillow":
			Plush.add_mesh(n, Plush.box(Vector3(1.5, 0.7, 1.3)), m, Vector3(0, 0.35, 0))
			Plush.add_mesh(n, Plush.sphere(0.1), Plush.flat(Color.WHITE, 0.6), Vector3(0, 0.72, 0))
		"ball":
			Plush.add_mesh(n, Plush.sphere(0.75), m, Vector3(0, 0.75, 0))
			Plush.add_mesh(n, Plush.cylinder(0.77, 0.12), Plush.wool(col.lightened(0.4), 14.0), Vector3(0, 0.75, 0))
		"mushroom":
			Plush.add_mesh(n, Plush.cylinder(0.3, 0.8), Plush.wool(Color(1.0, 0.85, 0.6), 10.0), Vector3(0, 0.4, 0))
			Plush.add_mesh(n, Plush.sphere(0.8), Plush.wool(Color(0.95, 0.4, 0.45), 10.0), Vector3(0, 0.95, 0), Vector3.ZERO, Vector3(1, 0.65, 1))
			for p in [Vector3(0.3, 1.35, 0.2), Vector3(-0.35, 1.25, -0.25), Vector3(0.1, 1.38, -0.4)]:
				Plush.add_mesh(n, Plush.sphere(0.12), Plush.flat(Color.WHITE, 0.6), p)
		"pot":
			Plush.add_mesh(n, Plush.cylinder(0.6, 0.9, 0.75), Plush.wool(Color(0.9, 0.55, 0.4), 10.0), Vector3(0, 0.45, 0))
			Plush.add_mesh(n, Plush.sphere(0.55), Plush.wool(Color(0.5, 0.82, 0.5), 10.0), Vector3(0, 1.1, 0))
			Plush.add_mesh(n, Plush.sphere(0.3), Plush.wool(Color(1, 0.6, 0.7), 10.0), Vector3(0.25, 1.4, 0.1))
		"cube":
			Plush.add_mesh(n, Plush.box(Vector3(1.1, 1.1, 1.1)), m, Vector3(0, 0.55, 0))
			Plush.add_mesh(n, Plush.box(Vector3(1.14, 1.14, 0.2)), Plush.wool(Color(1.0, 0.8, 0.4), 12.0), Vector3(0, 0.55, 0))
		"cactus":
			Plush.add_mesh(n, Plush.capsule(0.42, 1.9), Plush.wool(Color(0.5, 0.8, 0.5), 10.0), Vector3(0, 0.95, 0))
			Plush.add_mesh(n, Plush.capsule(0.2, 0.8), Plush.wool(Color(0.5, 0.8, 0.5), 10.0), Vector3(0.55, 1.1, 0), Vector3(0, 0, -0.8))
			Plush.add_mesh(n, Plush.sphere(0.2), Plush.wool(Color(1, 0.6, 0.7), 10.0), Vector3(0, 1.95, 0))
	return n


func _start() -> void:
	var n := crowd(3)
	var looks := other_looks(n + 1)
	for i in n:
		var a := TAU * (seat(i) + 0.3) / n
		var p := Vector3(sin(a) * 4.5, 1.4, cos(a) * 4.5)
		var f := spawn_fighter(looks[i], p, -p)
		hiders.append(f)
		_hider_state[f] = {"kind": "", "still": 0.0}
		name_tag(f)
		_ai[f] = {"goal": Vector3.ZERO, "delay": _rng.randf_range(0.6, 2.2), "chosen": false}
	seeker = spawn_fighter(looks[n], Vector3(0, 1.4, 0), Vector3.BACK)
	name_tag(seeker, Color(1.0, 0.45, 0.45))
	seeker.name = "Seeker"
	_count_label = floor_label("", Vector3(0, 3.6, 0), Color(1.0, 0.6, 0.5), 70)
	hud.set_action("SAKLAN", "hide")
	_update_hud()


func _on_jump() -> void:
	if not _caught.has(hiders[0]) and not _disguise.has(hiders[0]):
		hiders[0].jump_requested = true


func _on_action() -> void:
	_toggle(hiders[0])


func _emote(e: String) -> void:
	hiders[0].show_emote(e)


func _nearest_prop(p: Vector3, maxd := 5.0) -> Variant:
	var best: Variant = null
	var bd := maxd
	for q in _props:
		var d: float = p.distance_to(q.pos)
		if d < bd:
			bd = d
			best = q
	return best


func _toggle(f: Fighter) -> void:
	if _caught.has(f) or phase != Phase.PLAY:
		return
	if _disguise.has(f):
		_reveal(f)
		return
	var q: Variant = _nearest_prop(Vector3(f.center().x, 0, f.center().z))
	if q == null:
		if f == hiders[0]:
			hud.toast("Yakında eşya yok!")
		return
	_hide_as(f, q.kind)


func _net_bodies() -> Array:
	return hiders + [seeker]


## Kılığa girme ve çıkma haberi; avcıyı, saati ve yakalamayı baş telefon yönetir.
func _net_event(r: int, ev: String, d: Dictionary) -> void:
	if ev != "hide" and ev != "show":
		return
	var i := net.local(int(d.get("r", -1)))
	if i < 0 or i >= hiders.size() or _mine(i) or _caught.has(hiders[i]) or not (int(d.r) == r or r == net.boss):
		return
	if _disguise.has(hiders[i]):
		_reveal(hiders[i])
	if ev == "hide" and KINDS.has(d.get("k")):
		_hide_as(hiders[i], d.k, int(d.get("c", 0)), float(d.get("y", 0.0)), net.v_in(d.get("p")))


func _net_world() -> Variant:
	return [_t, _caught.map(func(f): return seat(hiders.find(f)))]


func _net_apply(w: Variant) -> void:
	if absf(float(w[0]) - _t) > 0.5:
		_t = float(w[0])
	for s in w[1]:
		var i := net.local(int(s))
		if i >= 0 and i < hiders.size():
			_catch(hiders[i])


func _net_over() -> bool:
	return _caught.size() >= hiders.size()


func _net_scores() -> Array:
	return hiders.map(func(f): return _caught.find(f) + 1.0 if _caught.has(f) else 100.0)


func _hide_as(f: Fighter, kind: String, ci := -1, yaw := 0.0, at := Vector3.ZERO) -> void:
	if ci < 0:
		ci = _rng.randi() % 5
		yaw = _rng.randf() * TAU
		at = f.center()
		if net:
			net.say("hide", {"r": seat(hiders.find(f)), "k": kind, "c": ci, "y": yaw, "p": net.v_out(at)})
	var node := make_prop(kind, ci)
	add_child(node)
	node.position = Vector3(at.x, 0, at.z)
	node.rotation.y = yaw
	_disguise[f] = node
	_hider_state[f].kind = kind
	f.visible = false
	f.move_input = Vector3.ZERO
	f.torso.freeze = true
	burst(node.position + Vector3.UP * 0.7, Color(1, 1, 1), 12, 3.0)
	Sfx.play("pop", -8.0, 1.4)
	if f == hiders[0]:
		hud.toast("Saklandın! Kıpırdama.")
		hud.set_action("ÇIK", "person")


func _reveal(f: Fighter) -> void:
	if net and not f.puppet:
		net.say("show", {"r": seat(hiders.find(f))})
	var node: Node3D = _disguise[f]
	_disguise.erase(f)
	node.queue_free()
	f.visible = true
	f.torso.freeze = f.puppet
	_hider_state[f].kind = ""
	if f == hiders[0]:
		hud.set_action("SAKLAN", "hide")


func _camera_target() -> Vector3:
	var f := seeker if net and _caught.has(hiders[0]) else hiders[0]   # yakalanan avcıyı izler
	return Vector3(f.center().x, 0.6, f.center().z) if is_instance_valid(f) else Vector3.ZERO


func _camera_offset() -> Vector3:
	return Vector3(0, 12, 9.5)


func _update_hud() -> void:
	var left := 0
	for f in hiders:
		if not _caught.has(f):
			left += 1
	hud.set_stats("SAKLANAN", str(left), "YAKALANAN", str(_caught.size()))
	hud.set_info("AVCI SAYIYOR" if _t < COUNT_SECS else "AVCI AVDA")


func _tick(delta: float) -> void:
	spin_decor(delta)
	if phase != Phase.PLAY:
		seeker.move_input = Vector3.ZERO
		return
	_t += delta
	if _t < COUNT_SECS:
		_count_label.text = Tr.t("AVCI SAYIYOR  %d") % int(ceil(COUNT_SECS - _t))
		_count_label.global_position = seeker.center() + Vector3(0, 2.4, 0)
		seeker.move_input = Vector3.ZERO
	else:
		_count_label.visible = false
		if is_boss():
			_seeker_ai(delta)
	for f in hiders:
		if _caught.has(f) or f.puppet:
			continue
		if f == hiders[0] and not autopilot:
			f.move_input = Vector3.ZERO if _disguise.has(f) else player_move()
		else:
			_hider_ai(f, delta)
	_update_hud()


func _hider_ai(f: Fighter, delta: float) -> void:
	var st: Dictionary = _ai[f]
	if _disguise.has(f):
		return
	st.delay -= delta
	if st.delay > 0.0:
		return
	if not st.chosen:
		# Avcıdan uzak bir eşya seç (birkaç rastgele adaydan en uzağı)
		var best: Dictionary = _props[_rng.randi() % _props.size()]
		for k in 4:
			var q: Dictionary = _props[_rng.randi() % _props.size()]
			if q.pos.distance_to(seeker.center()) > best.pos.distance_to(seeker.center()):
				best = q
		st.goal = best.pos + Vector3(1.0, 0, 0.6).rotated(Vector3.UP, _rng.randf() * TAU)
		st.chosen = true
	var to: Vector3 = st.goal - f.center()
	to.y = 0
	var near: Variant = _nearest_prop(Vector3(f.center().x, 0, f.center().z), 2.6)
	if to.length() < 1.3 or (near != null and to.length() < 2.4):
		var k: Variant = near if near != null else _nearest_prop(Vector3(f.center().x, 0, f.center().z), 8.0)
		_hide_as(f, k.kind if k != null else "ball")
		return
	f.move_input = to.normalized() * 0.95


func _seeker_ai(delta: float) -> void:
	var c := seeker.center()
	var flat := Vector3(c.x, 0, c.z)
	seeker.pace = 1.0
	# 1) Açıkta yakalama: görüş alanındaki saklanmamış oyuncu
	for f in hiders:
		if _caught.has(f) or _disguise.has(f):
			continue
		var to: Vector3 = f.center() - c
		to.y = 0
		var d := to.length()
		var in_view := d < 9.0 and (d < 3.0 or seeker.face_dir.dot(to.normalized()) > 0.35)
		if in_view:
			# Uzaktan yalnız görür ve kovalar; yakalamak için yanına gelmesi gerekir
			_seen[f] = minf(_seen.get(f, 0.0) + delta, 1.0)
			seeker.pace = Profile.bot(1.1, 1.25, 1.35)
			if d < CATCH_RANGE and _seen[f] > Profile.bot(0.5, 0.35, 0.2):
				_catch(f)
				return
			_s_target = {"pos": f.center(), "hider": f}
		else:
			_seen[f] = maxf(0.0, _seen.get(f, 0.0) - delta * 1.5)
			if _seen[f] <= 0.0 and _s_target.get("hider") == f:
				_s_target = {}   # izini kaybetti
	# 2) Bir sonraki adayı seç: eşyalar ve saklananlar eşit görünür
	if _s_target.is_empty():
		var weights: Array = []
		var cands: Array = []
		for q in _props:
			cands.append({"pos": q.pos, "prop": q})
		for f in hiders:
			if _disguise.has(f) and not _caught.has(f):
				cands.append({"pos": Vector3(f.center().x, 0, f.center().z), "hider": f})
		for q in cands:
			var w := 1.0 / (flat.distance_to(q.pos) + 5.0)
			if q.has("prop") and _checked.has(q.prop):
				w *= 0.15
			elif q.has("hider"):
				w *= Profile.bot(1.8, 3.0, 4.5)   # yeni beliren eşya dikkat çeker
			weights.append(w)
		var sum := 0.0
		for w in weights:
			sum += w
		var r := _rng.randf() * sum
		for i in cands.size():
			r -= weights[i]
			if r <= 0.0:
				_s_target = cands[i]
				break
		if _s_target.is_empty():
			_s_target = cands[0]
		_s_inspect = 0.0
	var tp: Vector3 = _s_target.pos
	if _s_target.has("hider") and not _disguise.has(_s_target.hider):
		tp = _s_target.hider.center()
	var to := tp - c
	to.y = 0
	if to.length() > 1.5:
		seeker.move_input = to.normalized() * 0.9
	else:
		seeker.move_input = Vector3.ZERO
		_s_inspect += delta
		seeker.face_dir = to.normalized() if to.length() > 0.1 else seeker.face_dir
		if _s_inspect > 0.55:
			if _s_target.has("hider") and not _caught.has(_s_target.hider):
				_catch(_s_target.hider)
			elif _s_target.has("prop"):
				_checked[_s_target.prop] = true
				_s_target.prop.node.scale = Vector3.ONE * 1.15
				var tw := create_tween()
				tw.tween_property(_s_target.prop.node, "scale", Vector3.ONE, 0.25)
			_s_target = {}


func _catch(f: Fighter) -> void:
	if _caught.has(f):
		return
	_caught.append(f)
	if _disguise.has(f):
		var n: Node3D = _disguise[f]
		burst(n.position + Vector3.UP * 0.7, f.look.color, 24, 6.0)
		_disguise.erase(f)
		n.queue_free()
	f.visible = true
	f.torso.freeze = false
	if not f.popped:
		f.pop()
	burst(f.center(), f.look.color, 30, 6.0)
	Sfx.play("pop", -2.0)
	shake(0.3 if f == hiders[0] else 0.12)
	_s_target = {}
	_seen.erase(f)
	if f == hiders[0]:
		hud.set_action("")
		_safe_for = elapsed() - COUNT_SECS
		if net:
			hud.toast("Yakalandın! Maçı izliyorsun")
		end_game(false, "YAKALANDIN!")
	else:
		hud.toast(Tr.t("%s yakalandı!") % f.look.name)


func _time_up() -> void:
	end_game(not _caught.has(hiders[0]), "AVCIYI ATLATTIN!")


## Madalya koşulları (minigames.gd INTRO).
func _medal_tier(won: bool) -> int:
	var p := hiders[0]
	return Medals.tier([won, minf(_safe_for, elapsed() - COUNT_SECS) >= 30.0, _hider_state.has(p) or _disguise.has(p)])


## Saklananlar mavi, avcı kırmızı.
func _crew_looks() -> Array:
	return hiders.map(func(f): return f.look) + [seeker.look]


func _is_mate(i: int) -> bool:
	return i < hiders.size()


func _crew_out(i: int) -> bool:
	return i < hiders.size() and _caught.has(hiders[i])
