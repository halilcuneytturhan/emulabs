class_name Fighter
extends Node3D
## Aktif ragdoll yün dövüşçü.
## Gövde bir RigidBody3D; yay kuvveti onu yerden belli yükseklikte tutar,
## tork onu dik ve rakibe dönük tutar. Bacaklar ve boştaki kol menteşeli,
## sallanan fizik parçalarıdır. Nakavt olunca kuvvetler bırakılır ve
## karakter bez bebek gibi yere yığılır.

signal hit_landed(attacker: Fighter, victim: Fighter, head: bool, point: Vector3)
## Mızrak elden çıktığı an (duel.gd mermiyi oluşturur)
signal threw(thrower: Fighter, origin: Vector3)

const MAX_HP := 2
const STAND_HEIGHT := 1.32
const MOVE_SPEED := 5.5
var pace := 1.0   ## bot zorluğu: yürüyüş hızı katsayısı
const WINDUP := 0.22   ## kolu geri çekme
const THROW_AT := 0.3  ## mızrak elden çıkar
const ATTACK_LEN := 0.55
const RELOAD := 1.0    ## yeni mızrak elde belirene kadar

const LAYER_WORLD := 1
const LAYER_TORSO := 2
const LAYER_LIMB := 4
const LAYER_STEP := 32    ## yalnız ayak tabanının gördüğü kabartma (halı, çizgi, düğme); gövdeyi etkilemez
const LAYER_FENCE := 16   ## yalnız karakterleri durduran görünmez sınır (top ve mermi geçer)

var look: Dictionary
var spawn := Vector3.ZERO
var face_dir := Vector3.FORWARD
var enemy: Fighter

var hp := MAX_HP
var alive := true
var move_input := Vector3.ZERO ## dünya düzleminde (y yok sayılır)
var jump_requested := false
var attack_time := -1.0
var hit_done := false
var cooldown := 0.0
var hurt := 0.0
var grounded := false
var armed := true ## mızraksız mini oyunlarda false
var weapon := "spear" ## spear | blaster
var reload := 0.0
var popped := false
var stun := 0.0 ## >0 iken kontrol zayıf (savrulma)

# Ortak maçta başka telefondaki oyuncu: gövdeyi gelen konum sürer, fizik değil
signal shoved(imp: Vector3, secs: float)
var puppet := false
var _net_pos := Vector3.ZERO
var _net_vel := Vector3.ZERO
var _net_face := Vector3.FORWARD
var _net_ground := true
var _net_age := 0.0

var torso: RigidBody3D
var spear_pivot: Node3D
var tip: Area3D
var limbs: Array[RigidBody3D] = []
var _body_mat: ShaderMaterial
var _eyes: Node3D
var _ko_eyes: Node3D
var _walk := 0.0
var _spear_vis: Node3D
var _move_amt := 0.0 ## 0..1, yürüyüş animasyonunun ne kadar açık olduğu
var _air_t := 0.0
var _tag: Label3D

const ME_COLOR := Color(0.55, 0.82, 1.0)    ## oyuncu ve takımı mavi
const RIVAL_COLOR := Color(1.0, 0.6, 0.6)   ## rakip kırmızı


## Baş üstü yazısı. İkinci çağrı aynı yazıyı değiştirir.
func tag(text: String, color := Color.WHITE) -> Label3D:
	if _tag == null:
		_tag = make_tag(text, color)
		_tag.position = Vector3(0, 1.55, 0)
		torso.add_child(_tag)
	_tag.text = text
	_tag.modulate = color
	return gild(_tag, look)


const GOLD := Color(1.0, 0.8, 0.25)

## Plus üyesinin adı altın yazılır. Takım renginde (mavi/kırmızı) ise renk kalır, kenarı altın olur.
static func gild(l: Label3D, p_look: Dictionary) -> Label3D:
	if p_look.get("plus", false):
		if l.modulate == Color.WHITE:
			l.modulate = GOLD
		else:
			l.outline_modulate = GOLD.darkened(0.45)
	return l


## Oyuncunun kendi etiketi: yazının altında karakteri gösteren yarı saydam, küçük ok.
## Kamera ne kadar uzakta olursa olsun ekranda aynı boyda kalır, duvarın arkasından da görünür.
const ARROW_PX := 0.00085   ## 720 boyunda ekranda ok yaklaşık 34 piksel
static var _arrow_tex := {}   ## üye mi -> resim

static func mark_me(l: Label3D) -> Label3D:
	if l.has_node("Ok"):
		return l
	var gold := Profile.plus
	if not _arrow_tex.has(gold):
		var img := Image.new()
		img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="52"><path d="M9 9H55L32 43Z" fill="%s" stroke="#ffffff" stroke-width="7" stroke-linejoin="round"/></svg>' % ("#ffc93c" if gold else "#8cd1ff"))
		img.generate_mipmaps()
		_arrow_tex[gold] = ImageTexture.create_from_image(img)
	var s := Sprite3D.new()
	s.name = "Ok"
	s.texture = _arrow_tex[gold]
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.fixed_size = true
	s.no_depth_test = true
	s.pixel_size = ARROW_PX
	s.offset = Vector2(0, 26)
	s.modulate = Color(1, 1, 1, 0.75)
	s.render_priority = 3
	l.add_child(s)
	l.fixed_size = true
	l.pixel_size = ARROW_PX * 0.85
	l.offset = Vector2(0, 88)
	return l


static func make_tag(text: String, color: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = UI.font()
	l.font_size = 44
	l.outline_size = 16
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.pixel_size = 0.006
	return l


func setup(p_look: Dictionary, p_spawn: Vector3, p_face: Vector3) -> Fighter:
	look = p_look
	spawn = p_spawn
	face_dir = p_face.normalized()
	return self


func _ready() -> void:
	torso = RigidBody3D.new()
	torso.mass = 5.0
	torso.collision_layer = LAYER_TORSO
	torso.collision_mask = LAYER_WORLD | LAYER_TORSO | LAYER_FENCE
	torso.angular_damp = 1.5
	torso.linear_damp = 0.2
	torso.can_sleep = false
	var pm := PhysicsMaterial.new()
	pm.friction = 0.6
	pm.bounce = 0.15
	torso.physics_material_override = pm
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.6
	cap.height = 1.7
	cs.shape = cap
	torso.add_child(cs)
	add_child(torso)
	torso.global_transform = Transform3D(Basis.looking_at(face_dir, Vector3.UP), spawn + Vector3.UP * STAND_HEIGHT)

	var parts := Plush.build_body(torso, look)
	_body_mat = parts.mat
	_eyes = parts.eyes
	_ko_eyes = parts.ko_eyes

	var limb_mat := Plush.wool(look.color, 12.0)
	for side in [-1.0, 1.0]:
		# Kısa, tombul bacak (fasulye bedenin altından çıkar)
		var leg := _make_limb(0.15, 0.42, 0.5, limb_mat, Vector3(side * 0.27, -0.85, 0), true)
		# Ayak düğümü: bacak sallansa da ayakkabı yere paralel kalır
		var foot := Node3D.new()
		foot.position = Vector3(0, -0.25, 0)
		leg.add_child(foot)
		leg.set_meta("foot", foot)
		Plush.shoe(foot, Vector3(0, -0.05, -0.06), look.get("outfit", {}).get("shoes", ""))
		leg.set_meta("sole", minf(Plush.low_y(leg), Plush.low_y(foot) + foot.position.y))
	# Boştaki (sol) kol
	# Kısa, kalın, ucu yuvarlak kollar
	var larm := _make_limb(0.135, 0.44, 0.3, limb_mat, Vector3(-0.6, 0.0, 0), false)
	var wid: String = look.get("outfit", {}).get("watch", "")
	if wid != "":
		Plush.watch(larm, Vector3(0, -0.12, 0), wid, -1.0)
	if armed:
		_build_spear(limb_mat)
	else:
		_make_limb(0.135, 0.44, 0.3, limb_mat, Vector3(0.6, 0.0, 0), false)


func _make_limb(r: float, h: float, mass: float, mat: Material, pin_local: Vector3, is_leg: bool) -> RigidBody3D:
	var b := RigidBody3D.new()
	b.mass = mass
	b.collision_layer = LAYER_LIMB
	# Ayaktayken uzuvlar zemine takılmaz (pozu PD tork verir); nakavtta çarpışma açılır.
	b.collision_mask = 0
	b.angular_damp = 2.0
	b.linear_damp = 0.3
	# Ayaktayken uzuv animasyonla sürülür (kinematik); nakavtta serbest kalır.
	b.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	b.freeze = true
	b.can_sleep = false
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = r
	cap.height = h
	cs.shape = cap
	b.add_child(cs)
	Plush.add_mesh(b, Plush.capsule(r, h), mat)
	add_child(b)
	var offset := Vector3(0, -(h * 0.5 - r * 0.6), 0)
	b.global_transform = Transform3D(torso.global_basis, torso.to_global(pin_local) + torso.global_basis * offset)
	b.set_meta("pin", pin_local)
	b.set_meta("offset", offset)
	b.set_meta("is_leg", is_leg)
	b.set_meta("side", signf(pin_local.x))
	b.set_meta("inertia", mass * (h * h / 12.0 + r * r / 4.0) * 2.2)
	if not is_leg:
		# El: kolun ucunda yuvarlak ponpon
		Plush.add_mesh(b, Plush.sphere(r * 1.25), mat, Vector3(0, -h * 0.5 - r * 0.2, 0))
	limbs.append(b)
	return b


func _build_spear(arm_mat: Material) -> void:
	spear_pivot = Node3D.new()
	spear_pivot.position = Vector3(0.62, 0.05, -0.05)
	torso.add_child(spear_pivot)
	# Kol: omuzdan ele
	Plush.add_mesh(spear_pivot, Plush.capsule(0.135, 0.44), arm_mat, Vector3(0, 0, -0.16), Vector3(PI / 2, 0, 0))
	Plush.add_mesh(spear_pivot, Plush.sphere(0.145), arm_mat, Vector3(0, 0, -0.36))
	_spear_vis = Node3D.new()
	spear_pivot.add_child(_spear_vis)
	if weapon == "blaster":
		# Ponpon tabancası: yün sarılı namlu + renkli hazne
		Plush.add_mesh(_spear_vis, Plush.cylinder(0.14, 0.9), Plush.wool(look.color.darkened(0.25), 14.0), Vector3(0, 0.05, -0.75), Vector3(PI / 2, 0, 0))
		Plush.add_mesh(_spear_vis, Plush.sphere(0.24), Plush.wool(Color(1, 0.85, 0.3), 12.0), Vector3(0, 0.22, -0.45))
		Plush.add_mesh(_spear_vis, Plush.cylinder(0.17, 0.12), Plush.flat(Color(0.25, 0.22, 0.3), 0.5), Vector3(0, 0.05, -1.22), Vector3(PI / 2, 0, 0))
		return
	# Sap
	var wood := Plush.flat(Color(0.82, 0.6, 0.32), 0.7)
	Plush.add_mesh(_spear_vis, Plush.cylinder(0.045, 2.5), wood, Vector3(0, 0, -0.8), Vector3(PI / 2, 0, 0))
	var wrap := Plush.wool(Color(0.96, 0.95, 0.9), 30.0)
	for z in [-0.25, -0.6, -1.5]:
		Plush.add_mesh(_spear_vis, Plush.cylinder(0.06, 0.1), wrap, Vector3(0, 0, z), Vector3(PI / 2, 0, 0))
	# Keçe uç
	Plush.add_mesh(_spear_vis, Plush.cone(0.12, 0.4), Plush.flat(Color(0.75, 0.78, 0.84), 0.35),
		Vector3(0, 0, -2.23), Vector3(-PI / 2, 0, 0))


## Mızrağın ucu (mermi buradan çıkar)
func tip_position() -> Vector3:
	return spear_pivot.to_global(Vector3(0, 0, -1.6)) if spear_pivot else center()


func request_attack() -> void:
	if not alive or not armed or attack_time >= 0.0 or reload > 0.0:
		return
	if weapon == "blaster":
		reload = 0.32
		threw.emit(self, spear_pivot.global_position + face_dir * 1.3 + Vector3.UP * 0.05)
		spear_pivot.position.z = 0.25   # geri tepme
		return
	attack_time = 0.0
	hit_done = false


func take_hit(dir: Vector3, _head: bool) -> void:
	hp = max(0, hp - 1)
	hurt = 1.0
	if hp > 0:
		stun = 0.35
		shove(dir * 12.0 + Vector3.UP * 3.0, 0.35)
		if not puppet:
			torso.apply_torque_impulse(dir.cross(Vector3.UP) * -1.5)
	else:
		knock_out(dir)


func knock_out(dir: Vector3) -> void:
	set_puppet(false)
	alive = false
	attack_time = -1.0
	torso.collision_mask = LAYER_WORLD | LAYER_TORSO
	torso.angular_damp = 0.4
	_release_limbs()
	torso.apply_central_impulse(dir * 16.0 + Vector3.UP * 9.0)
	torso.apply_torque_impulse(dir.cross(Vector3.UP) * -9.0 + Vector3(randf() - 0.5, randf() - 0.5, 0) * 4.0)
	_eyes.visible = false
	_ko_eyes.visible = true


## Yün patlaması: beden yerde kalır (sönmüş, yatar), içinden yün taşar.
## Efekti (parçacıklar) duel.gd / mini oyun çizer.
func pop() -> void:
	set_puppet(false)
	alive = false
	popped = true
	attack_time = -1.0
	_release_limbs()
	_eyes.visible = false
	_ko_eyes.visible = true
	# Yere devril: oyuncuları engellemesin, sadece zeminle çarpışsın
	torso.collision_layer = 0
	torso.collision_mask = LAYER_WORLD
	torso.angular_damp = 2.5
	torso.linear_damp = 1.0
	torso.apply_central_impulse(Vector3.UP * 3.0)
	torso.apply_torque_impulse(Vector3(randf_range(-1.0, 1.0), 0, randf_range(-1.0, 1.0)).normalized() * 6.0)
	for b in limbs:
		b.collision_layer = 0
		b.angular_damp = 3.0
	var e := get_node_or_null("Emote")
	if e:
		e.visible = false
	if _tag:
		_tag.visible = false
	_stuff_wool()
	# Yere yattıktan sonra donsun (fizik yükü kalmasın)
	get_tree().create_timer(1.6).timeout.connect(func():
		if is_instance_valid(self) and popped:
			for n in [torso] + limbs:
				n.freeze = true)


## Patlamış bedenin yanına dökülen yün yumakları ve iplikler.
func _stuff_wool() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var cream := Plush.wool(Color(0.98, 0.96, 0.9), 14.0)
	var col := Plush.wool(look.color, 14.0)
	var base := torso.global_position
	var ground := base
	ground.y = 0.0
	var q := PhysicsRayQueryParameters3D.create(base, base + Vector3.DOWN * 6.0, LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		ground = hit.position
	for i in 9:
		var puff := MeshInstance3D.new()
		puff.mesh = Lod.of(Plush.sphere(rng.randf_range(0.14, 0.32)))
		puff.material_override = cream if i % 3 else col
		add_child(puff)
		puff.global_position = ground + Vector3(rng.randf_range(-1.1, 1.1), 0.12, rng.randf_range(-1.1, 1.1))
		puff.scale = Vector3.ZERO
		create_tween().tween_property(puff, "scale", Vector3(1, 0.7, 1), 0.35).set_delay(rng.randf() * 0.25)
	for i in 6:
		var strand := MeshInstance3D.new()
		strand.mesh = Lod.of(Plush.capsule(0.05, rng.randf_range(0.5, 0.9)))
		strand.material_override = col
		add_child(strand)
		strand.global_position = ground + Vector3(rng.randf_range(-1.0, 1.0), 0.06, rng.randf_range(-1.0, 1.0))
		strand.rotation = Vector3(PI / 2, rng.randf() * TAU, 0)


## Başın üstünde piksel emote balonu.
func show_emote(name: String) -> void:
	var old := get_node_or_null("Emote")
	if old:
		old.free()
	var s := Sprite3D.new()
	s.name = "Emote"
	s.texture = Pixel.emote(name)
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.pixel_size = 0.055
	s.no_depth_test = true
	s.render_priority = 10
	add_child(s)
	s.global_position = torso.global_position + Vector3.UP * 1.9
	s.scale = Vector3.ONE * 0.2
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.6)
	tw.tween_property(s, "scale", Vector3.ZERO, 0.2)
	tw.tween_callback(s.queue_free)


func _process(_delta: float) -> void:
	var s := get_node_or_null("Emote") as Sprite3D
	if s:
		s.global_position = torso.global_position + Vector3.UP * 1.9


## İtme. Başka telefondaki karakter itilince haber oraya gider, o savrulur.
func shove(imp: Vector3, secs := 0.0) -> void:
	if secs > 0.0:
		stun = secs
	if puppet:
		shoved.emit(imp, secs)
	else:
		torso.apply_central_impulse(imp)


func velocity() -> Vector3:
	return _net_vel if puppet else torso.linear_velocity


func set_puppet(on: bool) -> void:
	if puppet == on:
		return
	puppet = on
	_net_pos = center()
	_net_vel = Vector3.ZERO
	_net_face = face_dir
	torso.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	torso.freeze = on
	if not on:
		torso.linear_velocity = Vector3.ZERO
		torso.angular_velocity = Vector3.ZERO


func net_feed(pos: Vector3, vel: Vector3, face: Vector3, flags: int) -> void:
	_net_pos = pos
	_net_vel = vel
	_net_face = face
	_net_ground = flags & 1 == 1
	stun = 0.2 if flags & 2 == 2 else 0.0
	_net_age = 0.0


## Gelen son konumdan ileriyi tahmin edip yumuşakça oraya gider.
func _puppet_step(delta: float) -> void:
	_net_age += delta
	var want := _net_pos + _net_vel * minf(_net_age, 0.25) * (Vector3.ONE if not _net_ground else Vector3(1, 0, 1))
	var at := torso.global_position
	at = want if at.distance_to(want) > 5.0 else at.lerp(want, 1.0 - exp(-delta * 14.0))
	face_dir = _turn_toward(face_dir, _net_face, minf(1.0, delta * 12.0))
	grounded = _net_ground
	jump_requested = false
	var hv := _net_vel * Vector3(1, 0, 1)
	move_input = hv.limit_length(1.0) if hv.length() > 0.6 else Vector3.ZERO
	var moving := grounded and hv.length() > 0.6
	_move_amt = move_toward(_move_amt, 1.0 if moving else 0.0, delta * 5.0)
	if moving:
		_walk += delta * (7.0 + hv.length())
	_air_t = 0.0 if grounded else _air_t + delta
	var waddle := Basis(Vector3.FORWARD, sin(_walk) * 0.16 * _move_amt) * Basis(Vector3.RIGHT, -0.14 * _move_amt)
	torso.global_transform = Transform3D(Basis.looking_at(face_dir, Vector3.UP) * waddle, at)
	_pose_limbs(delta)


func center() -> Vector3:
	return torso.global_position


func _physics_process(delta: float) -> void:
	hurt = max(0.0, hurt - delta * 3.0)
	_body_mat.set_shader_parameter("flash", hurt)
	cooldown = max(0.0, cooldown - delta)
	if popped:
		return
	if armed:
		_update_spear(delta)
	if not alive:
		return
	if puppet:
		_puppet_step(delta)
		return

	# Yerden yükseklik
	var from := torso.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 2.6, LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	grounded = false
	if hit:
		var dist: float = from.y - hit.position.y
		grounded = dist < STAND_HEIGHT + 0.3
		if dist < STAND_HEIGHT + 0.5:
			var err := STAND_HEIGHT + absf(sin(_walk)) * 0.15 * _move_amt - dist
			# İnişte daha sert söner: yaylanır ama gövde yere vurmaz; geri kalkış yumuşak kalır
			var vy := torso.linear_velocity.y
			var f := err * 320.0 - vy * (44.0 if vy < 0.0 else 38.0) + torso.mass * 9.8
			torso.apply_central_force(Vector3.UP * max(f, 0.0))

	# Girdi yumuşatma: bot ve joystick ani yön kırmaz, hızlanıp yavaşlar
	var raw := Vector3(move_input.x, 0, move_input.z).limit_length(1.0)
	_mi_s = _mi_s.lerp(raw, 1.0 - exp(-delta * (16.0 if raw.length() > _mi_s.length() else 10.0)))
	# İniş: toz ve ses (zıplama tamponu da burada)
	if grounded and _air_t > 0.28:
		_land_fx(clampf(_air_t, 0.3, 1.2))
	_jump_buf = maxf(0.0, _jump_buf - delta)
	_coyote = 0.12 if grounded else maxf(0.0, _coyote - delta)

	# Rakibe dön
	var mv := _mi_s
	if (enemy == null or not armed) and mv.length() > 0.1:
		face_dir = _turn_toward(face_dir, mv.normalized())
	elif enemy and attack_time < 0.0:
		var d := enemy.center() - from
		d.y = 0
		if d.length() > 14.0 and mv.length() > 0.1:
			face_dir = _turn_toward(face_dir, mv.normalized())  # uzaktaysa yürüdüğü yöne bak
		elif d.length() > 0.2:
			face_dir = d.normalized()

	# Dik dur + yön: PD tork
	# Yürürken sağa-sola yalpalama (waddle) ve hafif öne eğilme
	var waddle := Basis(Vector3.FORWARD, sin(_walk) * 0.22 * _move_amt) * Basis(Vector3.RIGHT, -0.2 * _move_amt)
	if _dive > 0.0:
		waddle = Basis(Vector3.RIGHT, -1.25 * _dive)   # karnının üstüne uçar
	var target := (Basis.looking_at(face_dir, Vector3.UP) * waddle).get_rotation_quaternion()
	var cur := torso.global_basis.get_rotation_quaternion()
	var qe := target * cur.inverse()
	if qe.w < 0.0:
		qe = -qe
	var angle := 2.0 * acos(clamp(qe.w, -1.0, 1.0))
	var axis := Vector3(qe.x, qe.y, qe.z)
	if axis.length() > 0.0001:
		axis = axis.normalized()
	# Eğim arttıkça toparlanma kuvveti artar: yalpalar ama kolay devrilmez
	var tilt := torso.global_basis.y.angle_to(Vector3.UP)
	var kp := 90.0 + tilt * 160.0
	var torque := axis * angle * kp - torso.angular_velocity * 11.0
	torso.apply_torque(torque)

	# Hareket (kuvveti gövdenin üstüne uygulayınca yürürken öne yalpalar)
	var v := torso.linear_velocity
	var hv := Vector3(v.x, 0, v.z)
	var mi := _mi_s
	var desired := mi * MOVE_SPEED * pace
	stun = maxf(0.0, stun - delta)
	var acc := (desired - hv) * (9.0 if grounded else 2.0) * (0.06 if stun > 0.0 else 1.0)
	if diving or _dive_rest > 0.0:
		acc *= 0.08 if diving else 0.25   # dalışta yön verilmez; inince kısa toparlanma
	torso.apply_force(acc * torso.mass, torso.global_basis.y * 0.2)

	# Yürüyüş ritmi: hız arttıkça adım sıklaşır
	var moving := grounded and hv.length() > 0.6
	_move_amt = move_toward(_move_amt, 1.0 if moving else 0.0, delta * 5.0)
	if moving:
		var was := sin(_walk)
		_walk += delta * (8.5 + hv.length() * 1.1)   # kısa, sık adımlar
		if signf(sin(_walk)) != signf(was) and hv.length() > 3.5 and randf() < 0.35:
			_dust(0.5, 3)   # koşarken ayaktan küçük toz
	_air_t = 0.0 if grounded else _air_t + delta
	_pose_limbs(delta)

	# Zıplama: basılan an kaçmasın (tampon) ve kenardan az önce düşse de zıplasın (coyote)
	if jump_requested:
		jump_requested = false
		if can_dive and not grounded and _coyote <= 0.0 and _air_t > 0.12 and not diving:
			_start_dive()
		else:
			_jump_buf = 0.14
	_update_dive(delta)
	if _jump_buf > 0.0 and (grounded or _coyote > 0.0) and torso.linear_velocity.y < 3.0:
		_jump_buf = 0.0
		_coyote = 0.0
		torso.linear_velocity.y = 7.5
		_air_t = 0.01
		_dust(0.6, 5)
		if is_player:
			Sfx.play("hop", -16.0)


var _mi_s := Vector3.ZERO   ## yumuşatılmış hareket girdisi
# --- Dalış: havadayken tekrar ZIPLA → ileri atılır, karnının üstüne düşer
var can_dive := true
var diving := false
var _dive := 0.0          ## 0..1 dalış pozu
var _dive_rest := 0.0     ## yere indikten sonra toparlanma
# --- Tekme pozu (futbol)
var kick_t := -1.0


func play_kick() -> void:
	kick_t = 0.0


func _start_dive() -> void:
	diving = true
	var fw := face_dir
	fw.y = 0
	fw = fw.normalized() if fw.length() > 0.1 else Vector3.FORWARD
	var hv := torso.linear_velocity * Vector3(1, 0, 1)
	torso.linear_velocity = fw * maxf(9.5, hv.length() + 3.0) + Vector3.UP * maxf(2.5, torso.linear_velocity.y * 0.5 + 1.5)
	if is_player:
		Sfx.play("whoosh", -12.0, 1.3)


func _update_dive(delta: float) -> void:
	if kick_t >= 0.0:
		kick_t += delta
		if kick_t > 0.45:
			kick_t = -1.0
	if diving and grounded and _air_t <= 0.0:
		diving = false
		_dive_rest = 0.4
		_dust(0.9, 9)
		if is_player:
			Sfx.play("land", -10.0, 0.8)
	_dive_rest = maxf(0.0, _dive_rest - delta)
	_dive = move_toward(_dive, 1.0 if diving or _dive_rest > 0.15 else 0.0, delta * 7.0)
var _jump_buf := 0.0
var _coyote := 0.0
var is_player := false      ## yalnız oyuncunun ayak sesleri çalar (gürültü olmasın)


func _land_fx(power: float) -> void:
	_dust(0.6 + power * 0.5, int(5 + power * 8))
	if is_player:
		Sfx.play("land", -18.0 + power * 6.0)


## Ayak altında küçük yün tozu bulutu.
func _dust(size: float, amount: int) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = maxi(2, amount)
	p.lifetime = 0.45
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 0.8 * size
	p.initial_velocity_max = 2.2 * size
	p.gravity = Vector3(0, -2.0, 0)
	p.damping_min = 3.0
	p.damping_max = 5.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var c := Curve.new()
	c.add_point(Vector2(0, 0.6))
	c.add_point(Vector2(0.3, 1.0))
	c.add_point(Vector2(1, 0))
	p.scale_amount_curve = c
	var m := SphereMesh.new()
	m.radius = 0.09 * size
	m.height = 0.18 * size
	m.radial_segments = 6
	m.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.98, 0.95, 0.9)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	p.mesh = m
	get_parent().add_child(p)
	p.global_position = torso.global_position - Vector3(0, STAND_HEIGHT - 0.1, 0)
	p.emitting = true
	get_tree().create_timer(1.0, false).timeout.connect(p.queue_free)


## Nakavt: uzuvlar menteşeye bağlanıp bez bebek gibi serbest kalır.
var _released := false


func _release_limbs() -> void:
	if _released:
		return
	_released = true
	for b in limbs:
		# Menteşe ancak şimdi kurulur (tek gövdeli menteşe gövdeyi dünyaya çiviler)
		var j := PinJoint3D.new()
		add_child(j)
		j.global_position = torso.to_global(b.get_meta("pin"))
		j.node_a = j.get_path_to(torso)
		j.node_b = j.get_path_to(b)
		b.freeze = false
		b.collision_mask = LAYER_WORLD
		b.linear_velocity = torso.linear_velocity
		b.angular_velocity = torso.angular_velocity


## Aktif ragdoll pozlama: her kol/bacak, gövdeye göre hedef açıya PD tork
## ile çekilir. Yürürken bacaklar adım atar, kollar ters yönde sallanır;
## havadayken kollar yukarı savrulur. Darbede kazançlar düşer, uzuvlar gevşer.
var _spring := {}   ## uzuv -> [salınım, hız, yan açı, hız]: kollar jöle gibi geç gelir ve sallanır


func _pose_limbs(_delta: float) -> void:
	var tb := torso.global_basis
	var t := Time.get_ticks_msec() * 0.001
	var air := maxf(clampf(_air_t * 6.0, 0.0, 1.0), 0.8 if stun > 0.0 else 0.0)
	var leg_i := 0
	for b in limbs:
		var side: float = b.get_meta("side")
		var is_leg: bool = b.get_meta("is_leg")
		var swing := 0.0
		var roll := 0.0
		var step := 0.0
		var foot: Node3D = b.get_meta("foot") if b.has_meta("foot") else null
		if is_leg:
			var ph := _walk + PI * leg_i
			# Kısa, tontiş adımlar: bacak az açılır, öne giderken ayak kalkar
			swing = sin(ph) * 0.5 * _move_amt
			step = maxf(0.0, cos(ph)) * 0.09 * _move_amt * (1.0 - air)
			roll = side * 0.05
			swing = lerpf(swing, 0.45 + sin(t * 18.0 + leg_i) * 0.2, air)
			if _dive > 0.0:
				swing = lerpf(swing, -0.35, _dive)   # bacaklar geride, düz
			if kick_t >= 0.0 and leg_i == 0:
				# Tekme: önce geri çek, sonra hızla öne savur
				var k := kick_t / 0.45
				swing = lerpf(0.0, -0.8, k / 0.3) if k < 0.3 else lerpf(-0.8, 1.6, minf(1.0, (k - 0.3) / 0.25)) * (1.0 - maxf(0.0, k - 0.7) / 0.3)
			leg_i += 1
			if foot:
				# Taban yere paralel; adım bitişinde burun hafif kalkar
				foot.rotation.x = -swing * 0.95 + maxf(0.0, -sin(ph)) * 0.12 * _move_amt * (1.0 - air)
		else:
			# Kol, aynı taraftaki bacağın tersine sallanır
			var ph2 := _walk + (0.0 if side > 0.0 else PI)
			# Dururken hafif yana sarkar ve nefes alır gibi sallanır; koşarken kollar
			# yana açılıp geriye savrulur, adımla zıplar (peluş, kemiksiz his)
			swing = lerpf(sin(t * 1.7 + side) * 0.08, -0.55 + sin(ph2) * 0.55, _move_amt)
			roll = side * lerpf(0.42 + sin(t * 2.0) * 0.04, 0.95 + absf(sin(_walk)) * 0.35, _move_amt)
			var flail := side * (2.2 + sin(t * 16.0 + side) * 0.35)
			roll = lerpf(roll, flail, air)
			swing = lerpf(swing, 0.3, air)
			if _dive > 0.0:   # Süpermen: kollar öne uzanır
				swing = lerpf(swing, 2.7, _dive)
				roll = lerpf(roll, side * 0.35, _dive)
		if not is_leg and _delta > 0.0:
			# Yay: hedefe geç ve sekerek gelir
			var sp: Array = _spring.get(b, [swing, 0.0, roll, 0.0])
			var dt := minf(_delta, 0.05)
			sp[1] += ((swing - sp[0]) * 170.0 - sp[1] * 11.0) * dt
			sp[0] += sp[1] * dt
			sp[3] += ((roll - sp[2]) * 170.0 - sp[3] * 11.0) * dt
			sp[2] += sp[3] * dt
			_spring[b] = sp
			swing = sp[0]
			roll = sp[2]
		var bas := tb * Basis(Vector3.RIGHT, swing) * Basis(Vector3.BACK, roll)
		var off: Vector3 = b.get_meta("offset")
		var pin: Vector3 = b.get_meta("pin")
		var at := Transform3D(bas, torso.to_global(pin + Vector3(0, step, 0)) + bas * off)
		if is_leg:
			var ft := at * foot.transform if foot else at
			var sole: float = b.get_meta("sole") - (foot.position.y if foot else 0.0)
			at.origin.y += _foot_lift(ft, sole)
		b.global_transform = at


## Zeminden kabarık duran süs: ayak içine gömülmesin, üstüne bassın. Yürüyüşü ve fiziği değiştirmez.
static func step_on(mi: MeshInstance3D) -> void:
	var faces := mi.mesh.get_faces()
	for i in faces.size():
		faces[i] = mi.transform * faces[i]
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(faces)
	var cs := CollisionShape3D.new()
	cs.shape = sh
	var b := StaticBody3D.new()
	b.collision_layer = LAYER_STEP
	b.collision_mask = 0
	b.add_child(cs)
	mi.get_parent().add_child(b)


## Ayak zeminin altında kalacaksa ne kadar kaldırılacağı: gövde çökünce bacak gövdeye doğru
## kısalır, taban yerde kalır. Her ayak kendi altına bakar (basamak, rampa).
func _foot_lift(leg: Transform3D, sole: float) -> float:
	var c := leg * Vector3(0, sole, -0.06)
	var from := Vector3(c.x, torso.global_position.y, c.z)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (STAND_HEIGHT + 0.6), LAYER_WORLD | LAYER_STEP)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return 0.0
	# Tabanın burun, topuk ve yanları: eğik basınca en alttaki köşe zemine değer.
	# Rampada köşelerin altındaki zemin de eğimlidir.
	var n: Vector3 = hit.normal
	var lift := 0.0
	for k in [Vector3(0.16, 0, -0.24), Vector3(-0.16, 0, -0.24), Vector3(0.16, 0, 0.24), Vector3(-0.16, 0, 0.24)]:
		var p: Vector3 = c + leg.basis * k
		var ground: float = hit.position.y
		if n.y > 0.5:
			ground -= (n.x * (p.x - hit.position.x) + n.z * (p.z - hit.position.z)) / n.y
		lift = maxf(lift, ground + 0.01 - p.y)
	return minf(lift, 0.75)


func _update_spear(delta: float) -> void:
	var rot_t := 0.65
	var z_t := 0.0
	var speed := 12.0
	if reload > 0.0:
		reload -= delta
		if reload <= 0.0 and weapon == "spear":
			_spear_vis.visible = true
			_spear_vis.scale = Vector3.ONE * 0.2
			create_tween().tween_property(_spear_vis, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not alive:
		rot_t = -1.3
		speed = 3.0
	elif attack_time >= 0.0:
		var prev := attack_time
		attack_time += delta
		if attack_time < WINDUP:
			rot_t = 1.6   # kol başın arkasına
			z_t = 0.5
			speed = 18.0
		elif attack_time < ATTACK_LEN:
			rot_t = -0.1
			z_t = -0.5
			speed = 30.0
			if prev < THROW_AT and attack_time >= THROW_AT:
				threw.emit(self, tip_position())
				_spear_vis.visible = false
				reload = RELOAD
				torso.apply_central_impulse(face_dir * 3.0)
		else:
			attack_time = -1.0
	else:
		rot_t = 0.65 + sin(Time.get_ticks_msec() * 0.003) * 0.04 + sin(_walk) * 0.35 * _move_amt
	if weapon == "blaster" and alive:
		rot_t = 0.02
	if alive and attack_time < 0.0 and _wall_ahead(2.4 if weapon == "spear" else 1.4):
		rot_t = 1.35   # duvara dayanınca silah yukarı kalkar, duvarın içine girmez
		speed = 18.0
	var k: float = min(1.0, delta * speed)
	spear_pivot.rotation.x = lerp(spear_pivot.rotation.x, rot_t, k)
	spear_pivot.position.z = lerp(spear_pivot.position.z, -0.05 + z_t, k)


func _wall_ahead(reach: float) -> bool:
	var a := spear_pivot.global_position
	var q := PhysicsRayQueryParameters3D.create(a, a + face_dir * reach, LAYER_WORLD)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Yatay düzlemde yumuşak dönüş (açıyla; zıt yönlerde de hata vermez).
func _turn_toward(from_dir: Vector3, to_dir: Vector3, t := 0.15) -> Vector3:
	var a := lerp_angle(atan2(from_dir.x, from_dir.z), atan2(to_dir.x, to_dir.z), t)
	return Vector3(sin(a), 0, cos(a))
