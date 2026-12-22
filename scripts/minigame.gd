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

# --- Ortak maç (net_match.gd). net == null ise oyun tek telefonda, botlarla oynanır.
var net: NetMatch = null
var _net_go := false         ## herkes sahneye geldi, geri sayım başlasın
var _net_wait := 0.0
var _net_ready := {}
var _net_final: Array = []   ## maç bitti: ortak sıraya göre puanlar
var _net_rows: Array = []    ## son bilinen karakterlerin kimliği (yeniden doğanı fark etmek için)
const RUSH_SECS := 10.0
var _rush := false           ## biri bitirdi, son saniyeler sayılıyor
var _tie_wins := false       ## birincilik paylaşılınca hepsi kazanır (hayatta kalma oyunları)
var _drops := false          ## elenen karakter boşluğa düşer, sahneden silinir


func _ready() -> void:
	if net:
		_rng.seed = net.seed   # rastgele dizilen eşyalar herkeste aynı yerde olsun
	else:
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
	hud.look.stay = _look_stays()
	hud.emote_pressed.connect(func(e):
		_emote(e)
		if net:
			net.say("emo", {"e": e}))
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
	var mine := _net_bodies()
	if not mine.is_empty() and mine[0] is Fighter:
		mine[0].is_player = true
	if net:
		hud.live = true
		net.got.connect(_net_got)
		_net_adopt()
	var crew := _crew_looks()
	var others := []
	for i in range(1, crew.size()):
		others.append({"look": crew[i], "mate": _is_mate(i)})
	if others.size() > 1:
		hud.set_players(others)
		_crew_n = others.size()
		_refresh_crew()
	hud.show_goal(_goal_text())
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
## Kameranın baktığı nokta (oyuncuya göre). Parkurda ileriye bakar: oyuncu ekranın altında, önü açık.
func _camera_look() -> Vector3: return Vector3.UP * 0.5
## Oyuncunun çevirdiği kamera bıraktığı yerde kalsın mı? Kamerası kendi dönen oyunlarda hayır.
func _look_stays() -> bool: return true
func _time_up() -> void: end_game(false)
func _goal_text() -> String: return MiniGames.GOALS.get(game_id, "")


## Yarışlarda biri çizgiyi geçti: sağ üstte adı çıkar, süre son 10 saniyeye iner (geri sayım).
func line_crossed(who: String) -> void:
	_rush = true
	time_left = minf(time_left, RUSH_SECS)
	hud.finish_note(Tr.t("%s bitirdi!") % who)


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
	if net:
		_net_frame(delta)
		if not is_inside_tree():
			return
	if _crew_n > 0 and Engine.get_physics_frames() % 10 == 0:
		_refresh_crew()
	if Engine.get_physics_frames() % 30 == 0:   # yeniden doğan karakter de "oyuncu" sayılsın
		var mine := _net_bodies()
		if not mine.is_empty() and is_instance_valid(mine[0]) and mine[0] is Fighter:
			mine[0].is_player = true
	match phase:
		Phase.INTRO:
			if net and not _net_go:
				phase_time = 0.0   # geri sayım herkes gelince başlar
			var c := int(phase_time - 0.8)   # oyunun adı, sonra gerçek saniyeyle 3-2-1
			if phase_time > 0.8 and c != _count_shown and c < 3:
				_count_shown = c
				hud.show_banner(str(3 - c))
				Sfx.play("beep")
			if phase_time > 3.8:
				phase = Phase.PLAY
				hud.hide_goal()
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
				if _rush:
					time_left = minf(time_left, RUSH_SECS)   # başın haberi gelene kadar eski süre dönmesin
					hud.show_rush(time_left)
				hud.set_timer(time_left)
				if net:
					if is_boss() and (time_left <= 0.0 or _net_over()):
						_net_close()
				elif time_left <= 0.0:
					_time_up()
		Phase.OVER:
			_tick(0.0)


func _process(delta: float) -> void:
	_update_camera(delta, false)


func end_game(won: bool, text := "") -> void:
	if phase == Phase.OVER or (net and _net_final.is_empty()):
		return   # ortak maçı yalnız herkese giden sonuç bitirir
	phase = Phase.OVER
	hud.show_rush(0.0)
	Profile.record_game(won)
	Sfx.play("win" if won else "lose")
	Sfx.buzz(60)
	hud.show_banner(text if text != "" else ("KAZANDIN!" if won else "KAYBETTİN"), HUD.ACCENT)
	medal = _medal_tier(won)
	hud.show_hint(Medals.grant(game_id, medal, won))
	if not party:
		var ht := Profile.settle_heart(medal >= 0)
		if ht != "":
			hud.show_hint(Tr.t(hud._hint.text) + "   ·   " + Tr.t(ht))
	if not (net and net.broken) and Quests.on_game(game_id, won, medal):
		hud.show_hint(Tr.t(hud._hint.text) + "   ·   " + Tr.t("Görev tamam!"))
	hud.refresh_shop()
	if party:
		hud.show_hint(Tr.t(hud._hint.text) + "   ·   " + Tr.t("Sıradaki oyun geliyor..."))
		get_tree().create_timer(3.0).timeout.connect(func(): finished.emit(won))
	else:
		hud.show_end(true)


## Oyunun madalyası: alt sınıflar kendi koşullarıyla ezer (Medals.tier).
func _medal_tier(won: bool) -> int:
	return 0 if won else -1


## Oyunun başından beri geçen süre; elenen oyuncu için elendiği an (madalya süresi).
func elapsed() -> float:
	return _spec_at if spectating else time_limit - time_left


# --- İzleme: oyuncu elenince oyun bitmez, kalanlar sürer; oyuncu izler.
var spectating := false
var _spec_at := 0.0
const SPECTATE_MAX := 25.0   ## izleme en çok bu kadar sürer, sonra sonuç gelir


func spectate(text: String) -> void:
	if spectating or phase == Phase.OVER:
		return
	_spec_at = time_limit - time_left
	spectating = true
	Sfx.play("lose", -8.0)
	hud.toast(Tr.t(text) + "  ·  " + Tr.t("İzliyorsun, oyun sürüyor"))
	hud._controls.visible = false
	get_tree().create_timer(SPECTATE_MAX, false).timeout.connect(func():
		if phase != Phase.OVER:
			end_game(false, text))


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
	# Kamera kalıcı çevrildiyse yukarı = ekranın yukarısı. Kendi geri dönen kamerada
	# (kısa bakış) karakter gittiği yöne gitmeye devam eder.
	var face := cam.global_basis if hud.look.stay else cam.global_basis.rotated(Vector3.UP, -hud.look.yaw)
	var fwd := -face.z
	fwd.y = 0
	var right := face.x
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
	if a >= 0.3:
		hitstop(0.05 + a * 0.08)


var _cam_pos := Vector3.ZERO   ## etrafa bakma eklenmeden kameranın yeri
var _lead := Vector3.ZERO
var _cam_near := 1.0           ## çevrilen kameranın duvar yüzünden yaklaşma payı
var _cam_walls := true         ## çevrilen kamera duvara çarpınca yaklaşsın


## Büyük anlarda (patlama, eleme) çok kısa ağır çekim: vuruş hissedilsin.
## Ortak maçta zaman akışını bozmamak için yalnız tek telefonda.
func hitstop(secs := 0.08) -> void:
	if net != null or Engine.time_scale < 1.0:
		return
	Engine.time_scale = 0.15
	get_tree().create_timer(secs, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


## Karakterden kameraya giden yolun duvara kadar açık olan kısmı (1 = hepsi açık).
func _cam_room(c: Vector3, eye: Vector3) -> float:
	if not _cam_walls:
		return 1.0
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c, eye, Fighter.LAYER_WORLD))
	if hit.is_empty():
		return 1.0
	var far := c.distance_to(eye)
	return clampf((c.distance_to(hit.position) - 0.5) / far, minf(3.0 / far, 1.0), 1.0)


func _update_camera(delta: float, snap: bool) -> void:
	var t := _camera_target()
	# İleriye bakış: oyuncu koşarken kamera gittiği yöne hafifçe kayar
	var all0 := _net_bodies()
	if not all0.is_empty() and is_instance_valid(all0[0]) and all0[0].alive and not spectating:
		var v: Vector3 = all0[0].torso.linear_velocity * Vector3(1, 0, 1)
		_lead = _lead.lerp(v.limit_length(8.0) * 0.22, 1.0 - exp(-delta * 2.5))
	else:
		_lead = _lead.lerp(Vector3.ZERO, 1.0 - exp(-delta * 2.5))
	t += _lead
	var k: float = 1.0 if snap else 1.0 - exp(-delta * 3.2)
	_cam_pos = _cam_pos.lerp(t + _camera_offset(), k)
	var look := t + _camera_look()
	cam.global_position = _cam_pos
	if hud.look.yaw != 0.0 or hud.look.pitch != 0.0:
		# Oyuncunun etrafında; elenince izlenenin (düşen beden boşlukta kalır)
		var c := t
		if not spectating and not all0.is_empty() and is_instance_valid(all0[0]):
			c = all0[0].center()
		var r: Array[Vector3] = hud.look.tilt(c + (_cam_pos - c).rotated(Vector3.UP, hud.look.yaw),
				c + (look - c).rotated(Vector3.UP, hud.look.yaw), c)
		# Araya duvar girerse kamera yaklaşır; bakılan nokta da aynı oranda, karakter ekranda kaymaz
		var room := _cam_room(c, r[0])
		_cam_near = room if snap else lerpf(_cam_near, room, 1.0 - exp(-delta * (14.0 if room < _cam_near else 3.0)))
		cam.global_position = c + (r[0] - c) * _cam_near
		look = c + (r[1] - c) * _cam_near
	else:
		_cam_near = 1.0
	cam.look_at(look, Vector3.UP)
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
	f.hurt = 1.0
	f.shove(dir.normalized() * power + Vector3.UP * power * 0.3, 0.8)
	burst(f.center(), f.look.color, 10, 4.0)


func other_looks(n: int) -> Array:
	if net:
		# Kadro + oyunun kendi peluşları (avcı, şüpheliler); herkeste aynı sırada
		var all := net.looks()
		for l in Plush.LOOKS:
			if all.size() < n and not net.roster.any(func(p): return p.look.name == l.name or p.look.color == l.color):
				all.append(l)
		return all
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
	root.add_child(body)
	Plush.build_body(body, look)
	Plush.build_display_limbs(body, look)
	body.position.y = -Plush.low_y(body)   # ayakkabının tabanı tam zeminde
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
		return Fighter.mark_me(f.tag(Tr.t("SEN"), Fighter.ME_COLOR))
	return f.tag(f.look.name, color)


# ---------------------------------------------------------------- Ortak maç

## Kuralları (puan, eleme, top, botlar) bu telefon mu yönetiyor?
func is_boss() -> bool:
	return net == null or net.is_boss()


## Herkeste aynı olan sıra: doğuş yeri ve şerit buna göre seçilir.
func seat(i: int) -> int:
	return net.seat(i) if net else i


## Oyuncu sayısı: ortak maçta odadakiler, yoksa oyunun kendi sayısı.
func crowd(n: int) -> int:
	return net.roster.size() if net else n


func _human(i: int) -> bool:
	return not net.is_bot(net.seat(i)) if net else i == 0


func _mine(i: int) -> bool:
	return net == null or net.mine(i)


# --- Alt sınıfların ortak maç kancaları
func _net_bodies() -> Array: return get("fighters") if get("fighters") is Array else []
func _net_world() -> Variant: return null            ## baş: oyunun durumu
func _net_apply(_w: Variant) -> void: pass           ## diğerleri: gelen durum
func _net_own() -> Variant: return null              ## herkes: kendi oynattığı ek parçalar
func _net_own_in(_r: int, _u: Variant) -> void: pass
func _net_event(_r: int, _ev: String, _d: Dictionary) -> void: pass
func _net_over() -> bool: return crowd(4) - (get("_out") as Array).size() <= 1 if get("_out") is Array else false
func _net_rank(_rank: int) -> void: pass
func _net_respawned(_i: int) -> void: pass


## Yerel sıraya göre puan; büyük olan önde. 0 = hiç başaramadı.
## Varsayılan: hayatta kalma oyunu, geç elenen önde.
func _net_scores() -> Array:
	var out: Array = get("_out") if get("_out") is Array else []
	var all := _net_bodies()
	return range(crowd(4)).map(func(i): return out.find(all[i]) + 1.0 if out.has(all[i]) else 100.0)


## Yerel sıradaki listeyi ortak sıraya (ve tersine) çevirir.
func _by_seat(list: Array) -> Array:
	var out := list.duplicate()
	for i in list.size():
		out[seat(i)] = list[i]
	return out


func _by_slot(list: Array) -> Array:
	var out := list.duplicate()
	for i in list.size():
		out[i] = list[seat(i)]
	return out


## Yeni doğan karakterleri sahiplerine bağlar.
func _net_adopt() -> void:
	var all := _net_bodies()
	while _net_rows.size() < all.size():
		_net_rows.append(0)
	for i in all.size():
		var f = all[i]
		if not is_instance_valid(f) or f.get_instance_id() == _net_rows[i]:
			continue
		if _net_rows[i] != 0 and is_boss():
			net.gens[seat(i)] = int(net.gens.get(seat(i), 0)) + 1
		_net_rows[i] = f.get_instance_id()
		f.set_puppet(not net.mine(i))
		f.shoved.connect(func(imp: Vector3, secs: float):
			net.say("imp", {"r": seat(i), "v": net.v_out(imp), "s": secs}))
		if f._tag == null:
			name_tag(f, (Fighter.ME_COLOR if _is_mate(i) else Fighter.RIVAL_COLOR) if net.teams else Color.WHITE)


func _net_frame(delta: float) -> void:
	var all := _net_bodies()
	if not _net_go:
		_net_wait += delta
		if int(_net_wait * 2.0) != int((_net_wait - delta) * 2.0):
			hud.show_hint("Oyuncular bekleniyor...")
			net.say("ready")
		if is_boss():
			var all_in := true
			for r in net.roster.size():
				if r != net.me and not net.is_bot(r) and not _net_ready.has(r):
					all_in = false
			if all_in or _net_wait > NetMatch.READY_WAIT:
				_net_go = true
				net.say("go")
	_net_adopt()
	for f in all:
		if is_instance_valid(f) and f.alive and f.center().y < -30.0:
			f.torso.freeze = true   # elenen karakter sonsuza dek düşmesin
	if net.due(delta):
		var m := {"p": net.pack(all)}
		var u: Variant = _net_own()
		if u != null:
			m["u"] = u
		if is_boss():
			m["t"] = snappedf(time_left, 0.01)
			m["h"] = _net_health(all)
			if get("_out") is Array:
				var plain := []   # silinmiş karakter türlü listede aranamaz
				plain.assign(all)
				m["o"] = (get("_out") as Array).map(func(f): return seat(plain.find(f)))
			m["w"] = _net_world()
			if not _net_final.is_empty():
				m["e"] = _net_final
		net.say("s", m)
	if phase == Phase.OVER:
		return
	for r in net.roster.size():
		if r != net.me and not net.is_bot(r) and net.silent(r) > Net.GONE_AFTER + (NetMatch.READY_WAIT if not _net_go else 0.0):
			_net_gone(r)
			return


func _net_health(all: Array) -> Array:
	var rows := []
	for i in all.size():
		var f = all[i]
		if is_instance_valid(f):
			rows.append([seat(i), f.hp, (1 if f.alive else 0) | (2 if f.popped else 0), net.gens.get(seat(i), 0)] + net.v_out(f.spawn))
	return rows


func _net_health_in(rows: Variant) -> void:
	if not (rows is Array):
		return
	var all := _net_bodies()
	for row in rows:
		if not (row is Array) or row.size() < 7:
			continue
		var i := net.local(int(row[0]))
		if i < 0 or i >= all.size():
			continue
		if int(row[3]) != int(net.gens.get(int(row[0]), 0)):
			net.gens[int(row[0])] = int(row[3])
			_net_respawn(i, net.v_in(row, 4))
			all = _net_bodies()
		var f = all[i]
		if not is_instance_valid(f):
			continue
		if int(row[1]) < f.hp:
			f.hurt = 1.0
			if i == 0:
				shake(0.3)
		f.hp = int(row[1])
		var fl := int(row[2])
		if fl & 2 and not f.popped:
			_net_pop(f)
		elif not (fl & 1) and f.alive:
			burst(f.center(), f.look.color, 18, 5.0)
			f.knock_out(Vector3(randf_range(-1, 1), 0.3, randf_range(-1, 1)).normalized())


func _net_pop(f: Fighter) -> void:
	var at := f.center()
	Sfx.play("pop", -3.0)
	f.pop()
	burst(at, f.look.color, 60, 9.0)
	burst(at, Color(0.98, 0.97, 0.94), 36, 7.0)
	shake(0.5 if f == _net_bodies()[0] else 0.15)


## Baş telefonda yeniden doğan karakter burada da aynı yerde doğar.
func _net_respawn(i: int, pos: Vector3) -> void:
	var all := _net_bodies()
	var old: Fighter = all[i]
	var f := spawn_fighter(old.look, pos, old.face_dir, old.weapon if old.armed else "")
	all[i] = f
	var ai: Variant = get("_ai")
	if ai is Dictionary and ai.has(old):
		ai[f] = ai[old]
		ai.erase(old)
	old.queue_free()
	burst(pos + Vector3.UP, f.look.color, 16)
	_net_adopt()
	_net_respawned(i)


## Baş telefon birini eledi.
func _net_out(f: Fighter) -> void:
	(get("_out") as Array).append(f)
	var me: bool = f == _net_bodies()[0]
	if is_instance_valid(f) and _drops:
		burst(f.center() + Vector3.UP * 2.0, f.look.color, 24)
	if me:
		hud.toast("Elendin! Maçı izliyorsun")
		Sfx.play("lose", -6.0)
	else:
		hud.toast(Tr.t("%s elendi!") % f.look.name)
		if _drops:
			f.queue_free()
	if has_method("_update_score"):
		call("_update_score")


func _net_got(r: int, ev: String, d: Dictionary) -> void:
	var all := _net_bodies()
	var i := net.local(r)
	match ev:
		"ready":
			_net_ready[r] = true
			if is_boss() and _net_go:
				net.say("go")
		"go":
			if r == net.boss:
				_net_go = true
		"s":
			if is_boss() and net.is_bot(r):
				net.say("kick", {"r": r})
				return
			net.apply(d.get("p"), all)
			if d.has("u"):
				_net_own_in(r, d.u)
			if r == net.boss and r != net.me:
				_net_go = _net_go or float(d.get("t", time_limit)) < time_limit
				time_left = float(d.get("t", time_left))
				_net_health_in(d.get("h"))
				if d.get("o") is Array and get("_out") is Array:
					all = _net_bodies()
					for s in d.o:
						var k := net.local(int(s))
						if k >= 0 and k < all.size() and is_instance_valid(all[k]) and not (get("_out") as Array).has(all[k]):
							_net_out(all[k])
				if d.get("w") != null:
					_net_apply(d.w)
				if d.get("e") is Array and d.e.size() == net.roster.size():
					_net_result(d.e)
		"imp":
			if int(d.get("r", -1)) == net.me and all.size() > 0 and is_instance_valid(all[0]) and all[0].alive:
				all[0].hurt = 1.0
				all[0].shove(net.v_in(d.get("v")).limit_length(60.0), clampf(float(d.get("s", 0.0)), 0.0, 1.5))
		"emo":
			if i < all.size() and is_instance_valid(all[i]) and all[i].alive and Pixel.has_emote(str(d.get("e", ""))):
				all[i].show_emote(str(d.e))
		"kick":
			if r == net.boss and int(d.get("r", -1)) == net.me and phase != Phase.OVER:
				net.broken = true   # biz yokken yerimize bot geçti
				_net_final = [0]
				end_game(false, "BAĞLANTI KOPTU")
		_:
			_net_event(r, ev, d)


## Biri ayrıldı ya da bağlantısı koptu. İki kişilik maçta kalan kazanır; kalabalıkta yerine bot geçer.
func _net_gone(r: int) -> void:
	if net.is_bot(r) or phase == Phase.OVER:
		return
	if not net.linked.call():
		net.broken = true
		_net_final = [0]
		end_game(false, "BAĞLANTI KOPTU")
		return
	var nm: String = net.roster[r].look.name
	net.roster[r].bot = true
	var left := range(net.roster.size()).filter(func(k): return not net.is_bot(k))
	if left.size() == 1 and net.roster.size() == 2:
		_net_final = range(net.roster.size()).map(func(k): return 1 if k == net.me else 0)
		_net_rank(1)
		end_game(true, "RAKİP AYRILDI, KAZANDIN!")
		return
	if r == net.boss:
		net.boss = left[0]
	if is_boss():
		_net_go = true
		var all := _net_bodies()
		for i in all.size():
			if is_instance_valid(all[i]) and all[i].alive:
				all[i].set_puppet(not net.mine(i))
	hud.toast(Tr.t("%s ayrıldı, yerine bot geçti") % nm)


func _net_close() -> void:
	if not _net_final.is_empty():
		return
	var s := _by_seat(_net_scores())
	net.say("s", {"p": [], "t": time_left, "w": _net_world(), "e": s})
	_net_result(s)


func _net_result(s: Array) -> void:
	if not _net_final.is_empty():
		return
	_net_final = s
	var mine := float(s[net.me])
	var rank := 1
	var tie := false
	var best := net.me
	for r in s.size():
		if r == net.me or (net.teams and net.team(r) == net.team(net.me)):
			continue
		if float(s[r]) > mine:
			rank += 1
		tie = tie or is_equal_approx(float(s[r]), mine)
		if float(s[r]) > float(s[best]):
			best = r
	if net.teams:
		rank = mini(rank, 2)
	_net_rank(rank)
	var won := rank == 1 and mine > 0.0 and (_tie_wins or not tie)
	var text := "KAZANDIN!"
	if not won:
		if rank == 1 and tie and mine > 0.0:
			text = "BERABERE"
		elif s.size() == 2 or net.teams or mine <= 0.0:
			text = "KAYBETTİN"
		else:
			text = Tr.t("%d. OLDUN") % rank
		if best != net.me and not net.teams:
			hud.toast(Tr.t("%s kazandı!") % net.roster[best].look.name)
	end_game(won, text)
