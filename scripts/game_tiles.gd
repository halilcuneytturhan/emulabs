extends MiniGame
## SÖKÜLEN KAROLAR: boşluğun üstünde iki kat örgü karo. Her karo üç
## basışta renk değiştirip sökülür ve düşer. Ayakta en son kalan kazanır.

const GRID := 9
const STEP := 2.9
const SIZE := 2.7
const LAYERS := [6.0, 0.0]
const KILL_Y := -9.0
const SEE_RADIUS := 5.0   ## alt kattayken üst kattan açılan görüş deliği
const STEP_COLORS := [Color(0.38, 0.68, 1.0), Color(1.0, 0.85, 0.35), Color(1.0, 0.55, 0.3)]

var fighters: Array[Fighter] = []
var _tiles := {}     ## Vector3i(layer, x, z) -> StaticBody3D
var _last := {}      ## Fighter -> Vector3i
var _stand := {}     ## Fighter -> süre (aynı karoda bekleme)
var _ai := {}
var _out: Array = []


func _init() -> void:
	title = "Sökülen Karolar"
	hint = "Karolar 3 basışta düşer. Ayakta kal!"
	time_limit = 90.0
	_tie_wins = true
	_drops = true
	_cam_walls = false   # üst karolar yaklaştırmaz, küçülür (_see_through)


func _build_world() -> void:
	var pal := [Color(0.3, 0.55, 0.95), Color(1.0, 0.5, 0.7)]
	for li in LAYERS.size():
		for x in GRID:
			for z in GRID:
				var b := StaticBody3D.new()
				b.collision_layer = Fighter.LAYER_WORLD
				var cs := CollisionShape3D.new()
				var sh := BoxShape3D.new()
				sh.size = Vector3(SIZE, 0.5, SIZE)
				cs.shape = sh
				b.add_child(cs)
				var top := Plush.add_mesh(b, Plush.box(Vector3(SIZE, 0.5, SIZE)), Plush.wool(STEP_COLORS[0], 5.0, 0.3, 0.45))
				# Kenar şeridi (kat rengi)
				Plush.add_mesh(b, Plush.box(Vector3(SIZE + 0.08, 0.3, SIZE + 0.08)), Plush.wool(pal[li], 8.0), Vector3(0, -0.28, 0))
				b.set_meta("top", top)
				b.set_meta("steps", 0)
				add_child(b)
				b.position = _tile_pos(li, x, z)
				_tiles[Vector3i(li, x, z)] = b
	clouds(26, 60.0, -16.0)
	for i in 6:
		var a := i * TAU / 6.0 + 0.3
		windmill(Vector3(sin(a) * 30, -14, cos(a) * 30), [Color(1, 0.6, 0.7), Color(0.6, 0.8, 1), Color(1, 0.85, 0.4)][i % 3], 1.6)


func _tile_pos(li: int, x: int, z: int) -> Vector3:
	return Vector3((x - (GRID - 1) / 2.0) * STEP, LAYERS[li], (z - (GRID - 1) / 2.0) * STEP)


func _start() -> void:
	var looks := other_looks(4)
	var spots := [Vector3(-4, 6.3, 4), Vector3(4, 6.3, -4), Vector3(4, 6.3, 4), Vector3(-4, 6.3, -4)]
	for i in crowd(4):
		var at: Vector3 = spots[seat(i)]
		var f := Fighter.new().setup(looks[i], at, -at * Vector3(1, 0, 1))
		f.armed = false
		add_child(f)
		if i == 0:
			name_tag(f)
		fighters.append(f)
		_ai[f] = {"goal": at, "think": 0.0}
	hud.set_action("")
	_update_score()


func _update_score() -> void:
	var left := 0
	for f in fighters:
		if not _out.has(f):
			left += 1
	hud.set_stats("KALAN", str(left), "ELENEN", str(_out.size()))


func _on_jump() -> void:
	fighters[0].jump_requested = true


func _emote(e: String) -> void:
	fighters[0].show_emote(e)


func _camera_target() -> Vector3:
	var p := fighters[0]
	if is_instance_valid(p) and not _out.has(p):
		return p.center()
	for f in fighters:
		if not _out.has(f):
			return f.center()
	return Vector3.ZERO


func _camera_offset() -> Vector3:
	return Vector3(0, 12, 13)


func _process(delta: float) -> void:
	super._process(delta)
	_see_through(delta)


## Alt kata inince (ya da düşerken) kamerayla karakterin arasında kalan üst karolar küçülür:
## karakter hep görünür, karoların yeri de belli kalır. Yalnız görüntü, çarpışma aynı.
func _see_through(delta: float) -> void:
	var c := _camera_target()
	var eye := cam.global_position
	for k in _tiles:
		var b: StaticBody3D = _tiles[k]
		var y: float = LAYERS[k.x]
		var goal := 1.0
		if c.y < y - 0.5 and eye.y > y:
			var q := c.lerp(eye, (y - c.y) / (eye.y - c.y))   # bakış çizgisinin bu kattan geçtiği yer
			var d := Vector2(b.position.x - q.x, b.position.z - q.z).length()
			goal = 0.01 if d < 2.2 else (0.22 if d < SEE_RADIUS else 1.0)   # tam öndekiler hiç görünmez
		var top: MeshInstance3D = b.get_meta("top")
		var s := move_toward(top.scale.x, goal, delta * 5.0)
		if s != top.scale.x:
			for m in b.get_children():
				if m is MeshInstance3D:
					m.scale = Vector3.ONE * s


func _tick(delta: float) -> void:
	spin_decor(delta)
	if phase != Phase.PLAY:
		for f in fighters:
			if is_instance_valid(f):
				f.move_input = Vector3.ZERO
		return
	for f in fighters:
		if _out.has(f):
			continue
		if f.puppet:
			pass   # başka telefon oynatıyor
		elif f == fighters[0] and not autopilot:
			f.move_input = player_move()
		else:
			_run_ai(f, delta)
		if not is_boss():
			continue
		_step_on(f, delta)
		if f.center().y < KILL_Y:
			_out.append(f)
			burst(f.center() + Vector3.UP * 4.0, f.look.color, 30)
			hud.toast("Sen düştün!" if f == fighters[0] else Tr.t("%s düştü!") % f.look.name)
			if f != fighters[0]:
				f.queue_free.call_deferred()
			_update_score()
			_check_end()
			if phase == Phase.OVER:
				return


func _step_on(f: Fighter, delta: float) -> void:
	if not f.grounded:
		# Olduğu yerde zıplamak da beklemek sayılır, yoksa karo hiç yıpranmaz
		var on: Variant = _last.get(f)
		if on != null and _over(f.center(), on):
			_stand[f] = _stand.get(f, 0.0) + delta
		return
	var k: Variant = _tile_under(f.center())
	if k == null:
		return
	if _last.get(f) != k:
		_last[f] = k
		_stand[f] = 0.0
		_press(k)
	else:
		_stand[f] = _stand.get(f, 0.0) + delta
		if _stand[f] > 1.4:   # aynı karoda beklemek de karoyu yıpratır
			_stand[f] = 0.0
			_press(k)


func _over(c: Vector3, k: Vector3i) -> bool:
	return int(round(c.x / STEP + (GRID - 1) / 2.0)) == k.y and int(round(c.z / STEP + (GRID - 1) / 2.0)) == k.z


func _tile_under(c: Vector3) -> Variant:
	var x := int(round(c.x / STEP + (GRID - 1) / 2.0))
	var z := int(round(c.z / STEP + (GRID - 1) / 2.0))
	if x < 0 or z < 0 or x >= GRID or z >= GRID:
		return null
	for li in LAYERS.size():
		if absf(c.y - LAYERS[li] - Fighter.STAND_HEIGHT - 0.25) < 0.9:
			var k := Vector3i(li, x, z)
			return k if _tiles.has(k) else null
	return null


func _net_event(_r: int, ev: String, d: Dictionary) -> void:
	if ev == "press" and d.get("k") is Array and d.k.size() == 3:
		var k := Vector3i(int(d.k[0]), int(d.k[1]), int(d.k[2]))
		if _tiles.has(k):
			_press(k)


func _press(k: Vector3i) -> void:
	if net and is_boss():
		net.say("press", {"k": [k.x, k.y, k.z]})
	var b: StaticBody3D = _tiles[k]
	var n: int = b.get_meta("steps") + 1
	b.set_meta("steps", n)
	var top: MeshInstance3D = b.get_meta("top")
	if n < 3:
		top.material_override = Plush.wool(STEP_COLORS[n], 5.0, 0.3, 0.45)
		var tw := b.create_tween()
		tw.tween_property(b, "position:y", b.position.y - 0.12, 0.06)
		tw.tween_property(b, "position:y", _tile_pos(k.x, k.y, k.z).y, 0.12)
		return
	# Sökül: titre, sonra düş
	_tiles.erase(k)
	top.material_override = Plush.wool(Color(0.95, 0.35, 0.3), 5.0, 0.3, 0.45)
	var base := b.position
	var tw := b.create_tween()
	for i in 4:
		tw.tween_property(b, "position", base + Vector3(0.08 if i % 2 == 0 else -0.08, 0, 0), 0.06)
	tw.tween_callback(func(): b.collision_layer = 0; burst(b.global_position, Color(1, 0.95, 0.85), 8, 3.0))
	tw.tween_property(b, "position:y", base.y - 25.0, 1.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(b, "rotation", Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), 1.4)
	tw.tween_callback(b.queue_free)


func _run_ai(f: Fighter, delta: float) -> void:
	var st: Dictionary = _ai[f]
	st.think -= delta
	var to: Vector3 = st.goal - f.center()
	to.y = 0
	if st.think <= 0.0 or to.length() < 0.6:
		st.think = _rng.randf_range(0.5, 1.2) * Profile.bot(1.7, 1.0, 0.8)
		st.goal = _pick_goal(f)
		to = st.goal - f.center()
		to.y = 0
	f.move_input = to.normalized() * (1.0 if to.length() > 0.8 else 0.0)
	# Önündeki karo yoksa zıpla
	var ahead := f.center() + to.normalized() * 1.6
	if f.grounded and _tile_under(Vector3(ahead.x, f.center().y, ahead.z)) == null and _rng.randf() < 0.25:
		f.jump_requested = true


## En sağlam yakın karo (aynı katta).
func _pick_goal(f: Fighter) -> Vector3:
	var c := f.center()
	var best := c
	var best_score := -INF
	for k in _tiles:
		var b: StaticBody3D = _tiles[k]
		var p := b.position
		if absf(p.y + Fighter.STAND_HEIGHT - c.y) > 2.0:
			continue
		var d := Vector2(p.x - c.x, p.z - c.z).length()
		if d > 7.0 or d < 1.5:
			continue
		var s: float = -b.get_meta("steps") * 3.0 - d * 0.4 + _rng.randf() * 2.0 - p.length() * 0.05
		if s > best_score:
			best_score = s
			best = p
	return best


func _check_end() -> void:
	var alive: Array = []
	for f in fighters:
		if not _out.has(f):
			alive.append(f)
	if alive.size() <= 1:
		var won := not _out.has(fighters[0])
		end_game(won, "SON AYAKTA KALAN!" if won else "DÜŞTÜN!")
	elif _out.has(fighters[0]):
		spectate("DÜŞTÜN!")


func _time_up() -> void:
	end_game(not _out.has(fighters[0]), "SÜRE BİTTİ - HAYATTASIN!" if not _out.has(fighters[0]) else "")


## Madalya koşulları (minigames.gd INTRO).
func _medal_tier(won: bool) -> int:
	var r := survival_rank(fighters, _out)
	return Medals.tier([won and r == 1, r <= 2, elapsed() >= 30.0])
