class_name MiniGame
extends Node3D
## Ayrı arenalı mini oyunların ortak temeli: geri sayım, kamera takibi,
## joystick/klavye, HUD, bitiş ve parti akışı (finished sinyali).

signal exit_to_menu
signal exit_to_shop
signal finished(player_won: bool)
signal replay

const HUD := preload("res://scripts/hud.gd")
enum Phase { INTRO, PLAY, OVER }

var player_look: Dictionary
var rival_look: Dictionary
var autopilot := false
var party := false
var game_id := ""
var medal := -1
var title := "Mini Oyun"
var hint := ""
var time_limit := 60.0

var hud
var cam: Camera3D
var phase := Phase.INTRO
var phase_time := 0.0
var time_left := 60.0
var _count_shown := -1
var _crew_n := 0   ## üst tabelada görünen diğer oyuncu sayısı
var _shake_amt := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	Arena.build_environment(self)
	cam = Camera3D.new()
	cam.fov = 60
	add_child(cam)
	_build_world()
	hud = HUD.new()
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud)
	hud.setup(player_look, rival_look, title)
	hud.emote_pressed.connect(func(e): _emote(e))
	hud.buy_pressed.connect(func():
		if Profile.buy_emote_pack():
			hud.refresh_shop()
			hud.toast("Piksel emote paketi açıldı!")
		else:
			hud.show_gem_short(Profile.EMOTE_PACK_PRICE))
	hud.jump_pressed.connect(func(): if phase == Phase.PLAY: _on_jump())
	hud.attack_pressed.connect(func(): if phase == Phase.PLAY: _on_action())
	hud.shop_requested.connect(func(): exit_to_shop.emit())
	hud.restart_pressed.connect(func(): replay.emit())
	hud.menu_pressed.connect(func():
		Engine.time_scale = 1.0
		get_tree().paused = false
		exit_to_menu.emit())
	hud.set_hearts_visible(false)
	time_left = time_limit
	hud.time_total = time_limit
	hud.set_timer(time_left)
	hud.set_score(0, 0)
	_start()
	var crew := _crew_looks()
	var others := []
	for i in range(1, crew.size()):
		others.append({"look": crew[i], "mate": _is_mate(i)})
	if others.size() > 1:
		hud.set_players(others)
		_crew_n = others.size()
		_refresh_crew()
	hud.show_banner(Tr.up(title), HUD.ACCENT)
	hud.show_hint(hint)
	_update_camera(1.0, true)


# --- Alt sınıfların dolduracağı kancalar
func _build_world() -> void: pass
func _start() -> void: pass
func _tick(_delta: float) -> void: pass
func _on_jump() -> void: pass
func _on_action() -> void: pass
func _emote(_name: String) -> void: pass
func _camera_target() -> Vector3: return Vector3.ZERO
func _camera_offset() -> Vector3: return Vector3(0, 9, 12)
func _time_up() -> void: end_game(false)


# --- Üst tabeladaki oyuncular (0 = sen)
func _crew_looks() -> Array:
	return get("fighters").map(func(f): return f.look) if get("fighters") is Array else []


func _is_mate(_i: int) -> bool:
	return false


## Köşede yazacak puan ya da sıra; boşsa yazılmaz.
func _crew_value(_i: int) -> String:
	return ""


func _crew_out(i: int) -> bool:
	var all: Array = get("fighters")
	var gone: Variant = get("_out")
	return not is_instance_valid(all[i]) or not all[i].alive or (gone is Array and gone.has(all[i]))


func _refresh_crew() -> void:
	for i in range(1, _crew_n + 1):
		hud.set_player(i - 1, _crew_value(i), _crew_out(i))


func _unhandled_input(event: InputEvent) -> void:
	if phase != Phase.PLAY:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				_on_jump()
			KEY_J, KEY_ENTER:
				_on_action()


func _physics_process(delta: float) -> void:
	phase_time += delta
	if _crew_n > 0 and Engine.get_physics_frames() % 10 == 0:
		_refresh_crew()
	match phase:
		Phase.INTRO:
			var c := int((phase_time - 1.2) / 0.6)
			if phase_time > 1.2 and c != _count_shown and c < 3:
				_count_shown = c
				hud.show_banner(str(3 - c))
				Sfx.play("beep")
			if phase_time > 3.0:
				phase = Phase.PLAY
				hud.show_banner("BAŞLA!", HUD.ACCENT)
				Sfx.play("go")
				hud.show_hint("")
				get_tree().create_timer(0.7).timeout.connect(func():
					if phase == Phase.PLAY:
						hud.show_banner(""))
			_tick(0.0)
		Phase.PLAY:
			_tick(delta)
			if phase == Phase.PLAY:
				time_left -= delta
				hud.set_timer(time_left)
				if time_left <= 0.0:
					_time_up()
		Phase.OVER:
			_tick(0.0)


func _process(delta: float) -> void:
	_update_camera(delta, false)


func end_game(won: bool, text := "") -> void:
	if phase == Phase.OVER:
		return
	phase = Phase.OVER
	Profile.record_game(won)
	Sfx.play("win" if won else "lose")
	Sfx.buzz(60)
	hud.show_banner(text if text != "" else ("KAZANDIN!" if won else "KAYBETTİN"), HUD.ACCENT)
	medal = _medal_tier(won)
	hud.show_hint(Medals.grant(game_id, medal))
	if not party:
		var ht := Profile.settle_heart(medal >= 0)
		if ht != "":
			hud.show_hint(Tr.t(hud._hint.text) + "   ·   " + Tr.t(ht))
	hud.refresh_shop()
	if party:
		hud.show_hint(Tr.t(hud._hint.text) + "   ·   " + Tr.t("Sıradaki oyun geliyor..."))
		get_tree().create_timer(3.0).timeout.connect(func(): finished.emit(won))
	else:
		hud.show_end(true)


## Oyunun madalyası: alt sınıflar kendi koşullarıyla ezer (Medals.tier).
func _medal_tier(won: bool) -> int:
	return 0 if won else -1


## Oyunun başından beri geçen süre (oyuncu elendiği anda oyun biter).
func elapsed() -> float:
	return time_limit - time_left


## Elenmeli oyunlarda oyuncunun sırası (1 = son kalan).
func survival_rank(all: Array, out: Array) -> int:
	var p = all[0]
	if out.has(p):
		return all.size() - out.find(p)
	return 1


## Joystick + WASD, kameraya göre dünya yönü.
func player_move() -> Vector3:
	var v: Vector2 = hud.stick.vector
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y += 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1
	v = v.limit_length(1.0)
	var fwd := -cam.global_basis.z
	fwd.y = 0
	var right := cam.global_basis.x
	right.y = 0
	return right.normalized() * v.x + fwd.normalized() * v.y


func steer_input() -> float:
	var x: float = hud.stick.vector.x
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		x += 1
	return clampf(x, -1, 1)


func shake(a: float) -> void:
	_shake_amt = maxf(_shake_amt, a)


func _update_camera(delta: float, snap: bool) -> void:
	var t := _camera_target()
	var k: float = 1.0 if snap else minf(1.0, delta * 3.0)
	cam.global_position = cam.global_position.lerp(t + _camera_offset(), k)
	cam.look_at(t + Vector3.UP * 0.5, Vector3.UP)
	if _shake_amt > 0.01:
		cam.global_position += Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * _shake_amt * 0.6
		_shake_amt = maxf(0.0, _shake_amt - delta * 2.5)


## Yün parçacık patlaması.
func burst(at: Vector3, color: Color, amount: int, speed := 6.0) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = 1.2
	p.mesh = Lod.of(Plush.sphere(0.08))
	p.material_override = Plush.wool(color, 40.0)
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -6, 0)
	p.damping_min = 2.0
	p.damping_max = 4.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)


## Uzakta dönen dekor: dev yün yel değirmeni.
func windmill(at: Vector3, color: Color, size := 1.0) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.position = at
	root.scale = Vector3.ONE * size
	Plush.add_mesh(root, Plush.cylinder(0.8, 9.0), Plush.wool(Color(0.86, 0.66, 0.48), 6.0), Vector3(0, 4.5, 0))
	var hub := Node3D.new()
	hub.name = "Hub"
	hub.position = Vector3(0, 9.0, 1.0)
	root.add_child(hub)
	Plush.add_mesh(hub, Plush.sphere(0.9), Plush.wool(color.darkened(0.2), 8.0))
	for i in 4:
		var blade := Node3D.new()
		blade.rotation.z = i * PI / 2
		hub.add_child(blade)
		Plush.add_mesh(blade, Plush.box(Vector3(1.4, 4.6, 0.3)), Plush.wool(color if i % 2 == 0 else Color(1.0, 0.82, 0.38), 6.0), Vector3(0, 2.8, 0))
	root.set_meta("spin", randf_range(0.6, 1.2))
	Plush.no_shadow(root)
	return root


func spin_decor(delta: float) -> void:
	for c in get_children():
		if c.has_meta("spin"):
			var h := c.get_node_or_null("Hub") as Node3D
			if h:
				h.rotation.z += delta * float(c.get_meta("spin"))
			else:
				c.rotation.y += delta * float(c.get_meta("spin"))


## Altta süzülen pamuk bulutlar (boşluğun üstünde yüzen arenalar için).
func clouds(count: int, radius: float, y: float) -> void:
	var white := Plush.wool(Color(0.86, 0.92, 1.0), 4.0, 0.6, 0.2)
	for i in count:
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(radius * 0.4, radius)
		var c := Node3D.new()
		add_child(c)
		c.position = Vector3(sin(a) * d, y + _rng.randf_range(-6, 4), cos(a) * d)
		for k in 4:
			Plush.add_mesh(c, Plush.sphere(_rng.randf_range(2.0, 3.6)), white,
				Vector3(_rng.randf_range(-3, 3), _rng.randf_range(-0.6, 0.8), _rng.randf_range(-2, 2)))
		Plush.no_shadow(c)


func spawn_fighter(look: Dictionary, pos: Vector3, face: Vector3, weapon := "") -> Fighter:
	var f := Fighter.new().setup(look, pos, face * Vector3(1, 0, 1) if face.length() > 0.01 else Vector3.FORWARD)
	f.armed = weapon != ""
	if weapon != "":
		f.weapon = weapon
	add_child(f)
	if look.name == player_look.name:
		name_tag(f)   # her oyunda kendini hemen bul
	return f


## Engel çarpması: savrulma + kısa kontrol kaybı.
func knock(f: Fighter, dir: Vector3, power := 30.0) -> void:
	Sfx.play("hit", -8.0)
	f.stun = 0.8
	f.hurt = 1.0
	f.torso.apply_central_impulse(dir.normalized() * power + Vector3.UP * power * 0.3)
	burst(f.center(), f.look.color, 10, 4.0)


func other_looks(n: int) -> Array:
	var looks := [player_look, rival_look]
	var names := [player_look.name, rival_look.name]
	for l in Plush.unlocked_looks():
		if not names.has(l.name):
			names.append(l.name)
			looks.append(l)
	return looks.slice(0, n)


## Çarpışmalı kutu (zemin, duvar, mobilya).
func solid(pos: Vector3, size: Vector3, mat: Material) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = Fighter.LAYER_WORLD
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	Plush.add_mesh(b, Plush.box(size), mat)
	add_child(b)
	b.position = pos
	return b


## Görünmez sınır: yalnız karakterleri durdurur, top ve mermi geçer.
func fence(pos: Vector3, size: Vector3) -> StaticBody3D:
	return Arena.fence(self, pos, size)


## Dikdörtgen alanın çevresi; hx, hz = iç yüzün merkeze uzaklığı. Zıplayınca aşılamaz.
func fence_rect(hx: float, hz: float) -> void:
	for s in [-1.0, 1.0]:
		fence(Vector3(s * (hx + 1.0), 6, 0), Vector3(2, 16, hz * 2.0 + 4.0))
		fence(Vector3(0, 6, s * (hz + 1.0)), Vector3(hx * 2.0 + 4.0, 16, 2))


## Çarpışmalı dik silindir (direk, makara).
func post(pos: Vector3, radius: float, height: float) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = Fighter.LAYER_WORLD
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = radius
	sh.height = height
	cs.shape = sh
	b.add_child(cs)
	add_child(b)
	b.position = pos + Vector3.UP * height / 2.0


## Fizik gövdesiz, sabit gösterim karakteri (boling, pasta yığma gibi sıra tabanlı oyunlar).
## Yüzü -Z'ye bakar; face_y ile döndürülür.
func avatar(look: Dictionary, pos: Vector3, face_y := 0.0, s := 1.0) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.position = pos
	root.rotation.y = face_y
	root.scale = Vector3.ONE * s
	var body := Node3D.new()
	body.position.y = Fighter.STAND_HEIGHT
	root.add_child(body)
	Plush.build_body(body, look)
	Plush.build_display_limbs(body, look)
	return root


## Yerde duran düz yazı (3B etiket).
func floor_label(text: String, pos: Vector3, color := Color.WHITE, size := 56) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = UI.font()
	l.font_size = size
	l.outline_size = 16
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.pixel_size = 0.008
	add_child(l)
	l.position = pos
	return l


## Başın üstünde isim etiketi; oyuncunun kendisinde hep mavi "SEN" yazar.
func name_tag(f: Fighter, color := Color.WHITE) -> Label3D:
	if f.look.name == player_look.name:
		return f.tag(Tr.t("SEN"), Fighter.ME_COLOR)
	return f.tag(f.look.name, color)
