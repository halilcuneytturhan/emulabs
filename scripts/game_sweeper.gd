extends MiniGame
## DÖNEN ŞİŞ: yuvarlak yün minder boşluğun üstünde yüzer; ortadaki makaradan
## çıkan dev örgü şişleri döner ve hızlanır. Zıpla, düşme! Son kalan kazanır.

const RADIUS := 11.0
const BAR_Y := 0.75
const KILL_Y := -8.0

var fighters: Array[Fighter] = []
var _out: Array = []
var _ai := {}
var _hub: Node3D
var _bars: Array[Node3D] = []
var _bar_len := RADIUS + 1.5
var _speed := 0.9
var _angle := 0.0
var _hit_cd := {}
var _elapsed := 0.0


func _init() -> void:
	title = "Dönen Şiş"
	hint = "Şiş gelince ZIPLA! Düşmeden en son sen kal."
	time_limit = 75.0
	_tie_wins = true
	_drops = true


func _build_world() -> void:
	# Yuvarlak minder
	var floor := StaticBody3D.new()
	floor.collision_layer = Fighter.LAYER_WORLD
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = RADIUS
	cyl.height = 1.0
	cs.shape = cyl
	floor.add_child(cs)
	floor.position.y = -0.5
	add_child(floor)
	Plush.add_mesh(floor, Plush.cylinder(RADIUS, 1.0), Plush.wool(Color(0.55, 0.82, 0.62), 3.0, 0.3, 0.35))
	for r in [3.5, 7.0]:
		var ring := TorusMesh.new()
		ring.inner_radius = r - 0.12
		ring.outer_radius = r + 0.12
		Fighter.step_on(Plush.add_mesh(floor, ring, Plush.flat(Color(1, 1, 1, 1), 0.8), Vector3(0, 0.5, 0)))
	var rim := TorusMesh.new()
	rim.inner_radius = RADIUS - 0.4
	rim.outer_radius = RADIUS + 0.5
	rim.rings = 64
	Fighter.step_on(Plush.add_mesh(floor, rim, Plush.wool(Color(1.0, 0.62, 0.72), 8.0, 0.4), Vector3(0, 0.45, 0)))
	# Altındaki sarkan ip püskülleri
	for i in 24:
		var a := i * TAU / 24.0
		Plush.add_mesh(floor, Plush.capsule(0.18, 2.4), Plush.wool(Color(1.0, 0.62, 0.72), 12.0),
			Vector3(sin(a) * (RADIUS - 0.3), -1.4, cos(a) * (RADIUS - 0.3)))

	# Dönen makara + şişler
	_hub = Node3D.new()
	add_child(_hub)
	Plush.add_mesh(_hub, Plush.cylinder(1.3, 1.8), Plush.wool(Color(0.95, 0.8, 0.45), 6.0), Vector3(0, 0.9, 0))
	Plush.add_mesh(_hub, Plush.cylinder(1.7, 0.3), Plush.wool(Color(0.75, 0.45, 0.25), 6.0), Vector3(0, 1.85, 0))
	Plush.add_mesh(_hub, Plush.cylinder(1.7, 0.3), Plush.wool(Color(0.75, 0.45, 0.25), 6.0), Vector3(0, 0.1, 0))
	var hub_body := StaticBody3D.new()
	hub_body.collision_layer = Fighter.LAYER_WORLD
	var hcs := CollisionShape3D.new()
	var hcyl := CylinderShape3D.new()
	hcyl.radius = 1.5
	hcyl.height = 12.0   # üstüne çıkılamaz: orada şiş değmez
	hcs.shape = hcyl
	hcs.position.y = 6.0
	hub_body.add_child(hcs)
	add_child(hub_body)
	for i in 2:
		var bar := Node3D.new()
		bar.rotation.y = i * PI
		_hub.add_child(bar)
		var steel := Plush.flat(Color(0.82, 0.84, 0.9), 0.3)
		steel.metallic = 0.6
		Plush.add_mesh(bar, Plush.cylinder(0.32, _bar_len), steel, Vector3(0, BAR_Y, -_bar_len / 2.0 - 1.0), Vector3(PI / 2, 0, 0))
		Plush.add_mesh(bar, Plush.cone(0.32, 0.8), steel, Vector3(0, BAR_Y, -_bar_len - 1.4), Vector3(-PI / 2, 0, 0))
		# Şişe sarılı yün
		var wrap := Plush.wool([Color(1, 0.45, 0.5), Color(0.45, 0.65, 1.0)][i], 14.0)
		for z in range(3, int(_bar_len), 3):
			Plush.add_mesh(bar, Plush.sphere(0.48), wrap, Vector3(0, BAR_Y, -z))
		_bars.append(bar)
	clouds(24, 55.0, -14.0)
	for i in 5:
		var a := i * TAU / 5.0
		windmill(Vector3(sin(a) * 26, -12, cos(a) * 26), [Color(1, 0.6, 0.7), Color(0.6, 0.8, 1), Color(1, 0.85, 0.4)][i % 3], 1.5)


func _start() -> void:
	var looks := other_looks(4)
	for i in crowd(4):
		var a := seat(i) * TAU / 4.0 + PI / 4.0
		var p := Vector3(sin(a) * 6.5, 0, cos(a) * 6.5)
		var f := Fighter.new().setup(looks[i], p, -p)
		f.armed = false
		add_child(f)
		if i == 0:
			name_tag(f)
		fighters.append(f)
		_ai[f] = {"goal": p, "think": 0.0, "skill": _rng.randf_range(0.82, 0.95)}
	hud.set_action("")
	_update_score()


func _net_world() -> Variant:
	return [_elapsed, _angle]


func _net_apply(w: Variant) -> void:
	_elapsed = float(w[0])
	var d := float(w[1]) - _angle
	_angle += d if absf(d) > 1.0 else d * 0.2


func _update_score() -> void:
	var left := fighters.size() - _out.size()
	hud.set_stats("KALAN", str(left), "ELENEN", str(_out.size()))


func _on_jump() -> void:
	fighters[0].jump_requested = true


func _emote(e: String) -> void:
	fighters[0].show_emote(e)


func _camera_target() -> Vector3:
	var p := fighters[0]
	if not _out.has(p):
		return p.center().lerp(Vector3(0, 1, 0), 0.35)
	return Vector3(0, 1, 0)


func _camera_offset() -> Vector3:
	return Vector3(0, 12, 14)


func _tick(delta: float) -> void:
	spin_decor(delta)
	if phase == Phase.PLAY:
		_elapsed += delta
		_speed = 0.9 + _elapsed * 0.025   # gittikçe hızlanır
		if int(_elapsed) % 20 == 0 and int(_elapsed - delta) % 20 != 0 and _elapsed > 1.0:
			hud.toast("Şiş hızlandı!")
	_angle += delta * _speed
	_hub.rotation.y = _angle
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
		if not f.puppet:
			_check_bar(f, delta)   # şişe çarpmayı herkes kendi ekranında görür
		if not is_boss():
			continue
		if f.center().y < KILL_Y:
			_out.append(f)
			hud.toast("Sen düştün!" if f == fighters[0] else Tr.t("%s düştü!") % f.look.name)
			_update_score()
			if f == fighters[0]:
				spectate("DÜŞTÜN!")
			else:
				f.queue_free.call_deferred()
			if fighters.size() - _out.size() <= 1:
				var won := not _out.has(fighters[0])
				end_game(won, "SON AYAKTA KALAN!" if won else "DÜŞTÜN!")
				return


## Şişe çarpan, dönüş yönüne doğru savrulur.
func _bar_hits(f: Fighter) -> Vector3:
	var c := f.center()
	var flat := Vector2(c.x, c.z)
	var r := flat.length()
	if r < 1.4 or r > _bar_len + 1.6:
		return Vector3.ZERO
	if c.y - Fighter.STAND_HEIGHT > BAR_Y + 0.55:   # üstünden atladı
		return Vector3.ZERO
	for bar in _bars:
		var fwd := -bar.global_basis.z
		var along := Vector2(fwd.x, fwd.z).normalized()
		var perp := absf(along.x * flat.y - along.y * flat.x)
		if flat.dot(along) > 0.0 and perp < 0.85:
			var tangent := Vector3(-along.y, 0, along.x)
			if tangent.dot(Vector3(fwd.z, 0, -fwd.x)) < 0.0:
				tangent = -tangent
			return tangent
	return Vector3.ZERO


func _check_bar(f: Fighter, delta: float) -> void:
	_hit_cd[f] = maxf(0.0, _hit_cd.get(f, 0.0) - delta)
	if _hit_cd[f] > 0.0:
		return
	var t := _bar_hits(f)
	if t == Vector3.ZERO:
		return
	# Dönüş yönü: açısal hız (0, speed, 0) x konum
	var c := f.center()
	var push := Vector3(0, _speed, 0).cross(Vector3(c.x, 0, c.z)).normalized()
	f.stun = 0.9
	f.torso.apply_central_impulse(push * (34.0 + _speed * 8.0) + Vector3.UP * 10.0 + Vector3(c.x, 0, c.z).normalized() * 12.0)
	f.hurt = 1.0
	_hit_cd[f] = 0.8
	burst(c, f.look.color, 14, 5.0)
	if f == fighters[0]:
		shake(0.5)


func _run_ai(f: Fighter, delta: float) -> void:
	var st: Dictionary = _ai[f]
	st.think -= delta
	var to: Vector3 = st.goal - f.center()
	to.y = 0
	if st.think <= 0.0:
		st.think = _rng.randf_range(1.0, 2.5)
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(3.0, 7.5)
		st.goal = Vector3(sin(a) * d, 0, cos(a) * d)
	# Kenardan uzak dur
	var c := f.center()
	var r := Vector2(c.x, c.z).length()
	var mv := to.normalized() * (1.0 if to.length() > 0.8 else 0.0)
	if r > RADIUS - 2.5:
		mv = -Vector3(c.x, 0, c.z).normalized()
	f.move_input = mv
	# Şiş yaklaşıyorsa zıpla
	if f.grounded and _bar_near(f, _speed * 0.28) and not st.get("decided", false):
		st.decided = true
		if _rng.randf() < st.skill + Profile.bot(-0.14, 0.0, 0.04):
			f.jump_requested = true
	elif not _bar_near(f, _speed * 0.28):
		st.decided = false


func _bar_near(f: Fighter, look_ahead_rad: float) -> bool:
	var c := f.center()
	var my := atan2(c.x, c.z)
	for bar in _bars:
		var fwd := -bar.global_basis.z
		var ba := atan2(fwd.x, fwd.z)
		# şiş artan açıyla mı dönüyor? hub.rotation.y artınca atan2(x,z) de artar
		var diff := wrapf(my - ba, -PI, PI)
		if diff > 0.0 and diff < look_ahead_rad + 0.12:
			return true
	return false


func _time_up() -> void:
	end_game(not _out.has(fighters[0]), "HAYATTA KALDIN!")


## Madalya koşulları (minigames.gd INTRO).
func _medal_tier(won: bool) -> int:
	var r := survival_rank(fighters, _out)
	return Medals.tier([won and r == 1, r <= 2, elapsed() >= 20.0])
