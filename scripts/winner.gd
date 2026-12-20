extends Node3D
## ŞAMPİYON EKRANI: parti sonunda birinci olan peluş kürsünün tepesinde
## dans eder; konfeti, havai fişek yumakları, dönen spot ışıkları.
## Altta tur sonuçları ve YENİ PARTİ / MENÜ.

signal again
signal to_menu

var champion: Dictionary
var second: Dictionary
var third: Dictionary
var player_place := 1          ## oyuncunun sırası (1, 2, 3)
var party_ids: Array = []
var party_results: Array = []
var bonus := 0
var trophy_delta := 0
const REWARD_OTHER := Ads.FREE_GEMS       ## birinci olmayana ödüllü reklamın verdiği elmas
const RoundTrack := preload("res://scripts/round_track.gd")

var _t := 0.0
var _dancer: Dictionary = {}   ## {root, arms:[L,R], legs:[L,R], crown}
var _fans: Array = []          ## kürsüdeki diğer iki peluş
var _cam: Camera3D
var _spots: Array = []
var _title: Label
var _next_fw := 0.6


func _ready() -> void:
	_environment()
	_stage()
	_dancer = _make_plush(champion, Vector3(0, 3.05, 0), true)
	_fans.append(_make_plush(second, Vector3(-3.0, 2.05, 0.4), false))
	if not third.is_empty():   # iki kişilik maçta üçüncü yok
		_fans.append(_make_plush(third, Vector3(3.0, 1.45, 0.4), false))
	_confetti()
	_cam = Camera3D.new()
	_cam.fov = 45
	add_child(_cam)
	_ui()
	Sfx.play("win", -2.0)
	Sfx.buzz(120)


func _environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("2a2a6e")
	sm.sky_horizon_color = Color("d46ab0")
	sm.ground_horizon_color = Color("d46ab0")
	sm.ground_bottom_color = Color("2a2a5e")
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.7, 0.9)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 25, 0)
	sun.light_energy = 0.7
	sun.shadow_enabled = true
	add_child(sun)
	# Dönen renkli spot ışıklar
	var cols := [UI.PINK, UI.SKY, Color("f7b733"), UI.GREEN]
	for i in 4:
		var sp := SpotLight3D.new()
		sp.light_color = cols[i]
		sp.light_energy = 9.0
		sp.spot_range = 22.0
		sp.spot_angle = 16.0
		sp.position = Vector3(-6 + i * 4, 9, 4)
		add_child(sp)
		_spots.append(sp)
	# Şampiyona sabit beyaz spot
	var key := SpotLight3D.new()
	key.position = Vector3(0, 10, 3)
	key.light_energy = 6.0
	key.spot_range = 20
	key.spot_angle = 14
	key.shadow_enabled = true
	add_child(key)
	key.look_at(Vector3(0, 3.5, 0))


func _stage() -> void:
	# Zemin: örgü sahne halısı
	Plush.add_mesh(self, Plush.cylinder(12.0, 0.4), Plush.wool(Color("3b3570"), 4.0, 0.3, 0.4), Vector3(0, -0.2, 0))
	var ring := TorusMesh.new()
	ring.inner_radius = 11.6
	ring.outer_radius = 12.3
	Plush.add_mesh(self, ring, Plush.wool(UI.PINK, 10.0, 0.4), Vector3(0, 0.02, 0))
	# Kürsüler: 1. ortada (altın), 2. solda (gümüş), 3. sağda (bronz)
	var data := [[Vector3(0, 0, 0), 1.6, Color("f7b733"), "1"], [Vector3(-3.0, 0, 0.4), 0.6, Color("9fd8ea"), "2"],
		[Vector3(3.0, 0, 0.4), 0.0, Color("e0864a"), "3"]]
	for d in data:
		var h: float = 1.4 + d[1]
		var col: Color = d[2]
		Plush.add_mesh(self, Plush.box(Vector3(2.7, h, 2.4)), Plush.wool(col, 5.0, 0.35, 0.5), d[0] + Vector3(0, h / 2.0, 0))
		Plush.add_mesh(self, Plush.box(Vector3(2.85, 0.16, 2.55)), Plush.wool(col.lightened(0.35), 8.0, 0.4),
			d[0] + Vector3(0, h, 0))
		var l := Label3D.new()
		l.text = d[3]
		l.font = UI.font_bold()
		l.font_size = 200
		l.outline_size = 40
		l.outline_modulate = col.darkened(0.45)
		l.pixel_size = 0.006
		l.position = d[0] + Vector3(0, h * 0.5, 1.22)
		add_child(l)
	# Arkada dev yumaklar
	var cols := [UI.PINK, UI.SKY, UI.GREEN, UI.ORANGE, Color("8b6cf0")]
	for i in 9:
		var a := lerpf(-1.25, 1.25, i / 8.0)
		var r := 1.2 + (i % 3) * 0.6
		Plush.add_mesh(self, Plush.sphere(r), Plush.wool(cols[i % cols.size()], 4.0, 0.5),
			Vector3(sin(a) * 10.5, r - 0.2, -cos(a) * 7.5 - 2.0))


## Dans edebilen peluş: kol ve bacaklar ayrı eklem düğümlerinde.
func _make_plush(look: Dictionary, pos: Vector3, champ: bool) -> Dictionary:
	var root := Node3D.new()
	root.position = pos + Vector3(0, 1.45, 0)
	root.rotation.y = PI
	add_child(root)
	Plush.build_body(root, look)
	var mat := Plush.wool(look.color, 12.0)
	var arms: Array = []
	var legs: Array = []
	for side in [-1.0, 1.0]:
		var sh := Node3D.new()
		sh.position = Vector3(side * 0.62, 0.1, 0)
		root.add_child(sh)
		# Omuzdan aşağı düz kol + yuvarlak el; poz omuz düğümünü döndürerek verilir
		Plush.add_mesh(sh, Plush.capsule(0.11, 0.55), mat, Vector3(0, -0.21, 0))
		Plush.add_mesh(sh, Plush.sphere(0.14), mat, Vector3(0, -0.5, 0))
		sh.rotation.z = side * 0.5
		var wid: String = look.get("outfit", {}).get("watch", "")
		if side < 0.0 and wid != "":
			Plush.watch(sh, Vector3(0, -0.36, 0), wid, side)
		arms.append(sh)
		var hip := Node3D.new()
		hip.position = Vector3(side * 0.26, -0.75, 0)
		root.add_child(hip)
		Plush.add_mesh(hip, Plush.capsule(0.13, 0.6), mat, Vector3(0, -0.25, 0))
		Plush.shoe(hip, Vector3(0, -0.55, -0.06), look.get("outfit", {}).get("shoes", ""))
		hip.set_meta("sole", Plush.low_y(hip))
		legs.append(hip)
	var crown: Node3D = null
	if champ:
		crown = Node3D.new()
		crown.position = Vector3(0, 1.3, 0)
		root.add_child(crown)
		var gold := Plush.flat(Color("ffc93c"), 0.25)
		gold.metallic = 0.7
		gold.emission_enabled = true
		gold.emission = Color("ffb000")
		gold.emission_energy_multiplier = 0.4
		Plush.add_mesh(crown, Plush.cylinder(0.42, 0.22), gold)
		for k in 6:
			var a := TAU * k / 6.0
			Plush.add_mesh(crown, Plush.cone(0.09, 0.3), gold, Vector3(cos(a) * 0.36, 0.24, sin(a) * 0.36))
			Plush.add_mesh(crown, Plush.sphere(0.06), Plush.flat([UI.PINK, UI.SKY, UI.GREEN][k % 3], 0.2),
				Vector3(cos(a) * 0.36, 0.42, sin(a) * 0.36))
		# Taç yukarıdan iner
		crown.position.y = 4.5
		var tw := crown.create_tween()
		tw.tween_interval(0.8)
		tw.tween_property(crown, "position:y", 1.3, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	return {"root": root, "arms": arms, "legs": legs, "crown": crown, "base": root.position}


func _confetti() -> void:
	var p := CPUParticles3D.new()
	p.amount = 260
	p.lifetime = 5.0
	p.preprocess = 2.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(9, 0.3, 4)
	p.position = Vector3(0, 11, 0)
	p.direction = Vector3(0, -1, 0)
	p.spread = 25
	p.gravity = Vector3(0, -2.2, 0)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 2.0
	p.angular_velocity_min = -360
	p.angular_velocity_max = 360
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.24)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = m
	p.mesh = q
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	g.colors = PackedColorArray([UI.PINK, UI.SKY, Color("f7b733"), UI.GREEN, Color("8b6cf0")])
	p.color_initial_ramp = g
	add_child(p)


## Havai fişek: renkli yün ponponları her yöne saçılır.
func _firework() -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 60
	p.lifetime = 1.6
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 180
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 7.0
	p.gravity = Vector3(0, -4, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var s := SphereMesh.new()
	s.radius = 0.09
	s.height = 0.18
	var col: Color = [UI.PINK, UI.SKY, Color("f7b733"), UI.GREEN].pick_random()
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 1.5
	s.material = m
	p.mesh = s
	p.position = Vector3(randf_range(-8, 8), randf_range(7, 10), randf_range(-5, -1))
	add_child(p)
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)
	Sfx.play("pop", -12.0, randf_range(0.8, 1.2))


func _process(delta: float) -> void:
	_t += delta
	_dance(_dancer, _t)
	for i in _fans.size():
		_clap(_fans[i], _t + i * 0.3)
	# Spotlar sallanır
	for i in _spots.size():
		var sp: SpotLight3D = _spots[i]
		var target := Vector3(sin(_t * 0.9 + i * 1.7) * 4.0, 2.5, cos(_t * 0.7 + i) * 2.0)
		sp.look_at(target)
	# Kamera: genişten şampiyona yavaşça yaklaşır, hafifçe döner
	var k := clampf(_t / 3.0, 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 3.0)
	var dist := lerpf(17.0, 11.5, k)
	var ang := sin(_t * 0.25) * 0.25
	_cam.position = Vector3(sin(ang) * dist, lerpf(4.5, 3.6, k), cos(ang) * dist)
	_cam.look_at(Vector3(0, lerpf(3.6, 4.4, k), 0))
	_next_fw -= delta
	if _next_fw <= 0.0:
		_next_fw = randf_range(0.35, 0.9)
		_firework()
	if _title:
		_title.rotation = sin(_t * 3.0) * 0.04
		_title.label_settings.font_color = Color("ffd34d").lerp(Color("fff6c2"), 0.5 + 0.5 * sin(_t * 5.0))
		_title.scale = Vector2.ONE * (1.0 + sin(_t * 6.0) * 0.03)


## Dans: 8 saniyelik döngüde zıplama, kol sallama, dönme ve "kollar havada".
func _dance(d: Dictionary, t: float) -> void:
	var root: Node3D = d.root
	var beat := t * TAU * 1.1
	var phase := fmod(t, 8.0)
	var bounce := absf(sin(beat)) * 0.28
	var arms: Array = d.arms
	var legs: Array = d.legs
	root.rotation.z = sin(beat) * 0.12
	if phase < 2.0:
		# Kollar sırayla havada
		arms[0].rotation.z = -2.4 + sin(beat) * 0.5
		arms[1].rotation.z = 2.4 + sin(beat + PI) * 0.5
		root.rotation.y = PI
	elif phase < 3.2:
		# Kendi etrafında dönüş
		var k := (phase - 2.0) / 1.2
		root.rotation.y = PI + smoothstep(0.0, 1.0, k) * TAU
		arms[0].rotation.z = -1.4
		arms[1].rotation.z = 1.4
	elif phase < 5.5:
		# Yanlara sallanma, kollar dalga
		root.rotation.y = PI + sin(beat * 0.5) * 0.5
		arms[0].rotation.z = -1.2 + sin(beat * 2.0) * 0.8
		arms[1].rotation.z = 1.2 + sin(beat * 2.0 + PI) * 0.8
	elif phase < 6.6:
		# Büyük zıplama, kollar yukarı
		var k2 := (phase - 5.5) / 1.1
		bounce = sin(k2 * PI) * 1.3
		root.rotation.y = PI
		arms[0].rotation.z = -2.8
		arms[1].rotation.z = 2.8
	else:
		# Selam: eğilip kalkma
		var k3 := (phase - 6.6) / 1.4
		root.rotation.x = -sin(k3 * PI) * 0.45
		root.rotation.y = PI
		arms[0].rotation.z = -0.5
		arms[1].rotation.z = 0.5
	if phase < 6.6:
		root.rotation.x = 0.0
	legs[0].rotation.x = sin(beat) * 0.5
	legs[1].rotation.x = -sin(beat) * 0.5
	root.position = d.base + Vector3(0, bounce, 0)
	_on_podium(d)
	if d.crown:
		(d.crown as Node3D).rotation.y = sin(t * 2.0) * 0.2


## Eğilip sallanırken ayak kürsünün içine girmesin: en alttaki taban köşesi kürsünün üstünde kalır.
func _on_podium(d: Dictionary) -> void:
	var root: Node3D = d.root
	var low := INF
	for leg: Node3D in d.legs:
		for x in [-0.16, 0.16]:
			for z in [-0.3, 0.18]:
				low = minf(low, (root.transform * (leg.transform * Vector3(x, leg.get_meta("sole"), z))).y)
	root.position.y += maxf(0.0, d.base.y - 1.45 + 0.09 - low)


## Alkış: kollar içe-dışa, hafif zıplama.
func _clap(d: Dictionary, t: float) -> void:
	var root: Node3D = d.root
	var c := sin(t * 14.0)
	var arms: Array = d.arms
	arms[0].rotation.z = -0.9
	arms[1].rotation.z = 0.9
	arms[0].rotation.y = 0.9 + c * 0.5
	arms[1].rotation.y = -0.9 - c * 0.5
	root.position = d.base + Vector3(0, absf(sin(t * 5.0)) * 0.12, 0)
	root.rotation.y = PI + sin(t * 1.3) * 0.25
	_on_podium(d)


func _ui() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(root)
	var ins := UI.safe_insets(get_viewport())
	# Başlık
	_title = UI.label("ŞAMPİYON!", 80, Color("ffd34d"))
	_title.add_theme_color_override("font_outline_color", UI.NAVY)
	_title.add_theme_constant_override("outline_size", 26)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_title.position = Vector2(-450, 8 + ins.y)
	_title.size = Vector2(900, 100)
	_title.pivot_offset = Vector2(450, 50)
	root.add_child(_title)
	_title.scale = Vector2.ZERO
	var tw := _title.create_tween()
	tw.tween_property(_title, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Kurdele: şampiyonun adı
	var who: String = Tr.up(champion.name) + ("  ·  " + Tr.t("SEN") if player_place == 1 else "")
	var rib := _Ribbon.new()
	rib.text = who
	rib.set_anchors_preset(Control.PRESET_CENTER_TOP)
	rib.position = Vector2(-230, 116 + ins.y)
	rib.size = Vector2(460, 64)
	rib.pivot_offset = rib.size / 2.0
	root.add_child(rib)
	rib.scale = Vector2(0.0, 1.0)
	var rt := rib.create_tween()
	rt.tween_interval(0.35)
	rt.tween_property(rib, "scale:x", 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Alt şerit: turlar | rütbe | butonlar
	var bar := PanelContainer.new()
	var bs := UI.box(Color(0.1, 0.08, 0.22, 0.82), 36, 0)
	bs.set_border_width_all(3)
	bs.border_color = Color(1.0, 0.82, 0.35, 0.6)
	bs.content_margin_left = 22
	bs.content_margin_right = 22
	bs.content_margin_top = 10
	bs.content_margin_bottom = 10
	bar.add_theme_stylebox_override("panel", bs)
	bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.offset_bottom = -16 - ins.w
	root.add_child(bar)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	bar.add_child(h)
	var track := RoundTrack.new()
	track.custom_minimum_size = Vector2(480, 128)
	track.n = party_ids.size()
	track.current = -1
	track.ids = party_ids.duplicate()
	track.results = party_results.duplicate()
	h.add_child(track)
	h.add_child(_vsep())
	# Rütbe kartı
	var rk := HBoxContainer.new()
	rk.add_theme_constant_override("separation", 12)
	var badge := Rank.Badge.new(Profile.trophies, 84)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rk.add_child(badge)
	var rv := VBoxContainer.new()
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.add_theme_constant_override("separation", 0)
	var tier: Dictionary = Rank.tier(Profile.trophies)
	rv.add_child(UI.label(Tr.t("%d. OLDUN") % player_place, 26, Color("ffd34d")))
	rv.add_child(UI.label(tier.name, 22, tier.color.lightened(0.3), false))
	var tl := UI.label("", 22, Color.WHITE, false)
	rv.add_child(tl)
	var pb := _Progress.new()
	pb.custom_minimum_size = Vector2(170, 12)
	pb.col = tier.color
	rv.add_child(pb)
	rk.add_child(rv)
	h.add_child(rk)
	var sign := "+" if trophy_delta >= 0 else ""
	var extra := (Tr.t("   +%d elmas") % bonus) if bonus > 0 else ""
	var tw2 := create_tween()
	var from := Profile.trophies - trophy_delta
	tw2.tween_interval(0.8)
	tw2.tween_method(func(x: float):
		tl.text = Tr.t("%d kupa  (%s%d)%s") % [int(x), sign, trophy_delta, extra]
		pb.value = Rank.progress(int(x))
		pb.queue_redraw(), float(from), float(Profile.trophies), 1.2)
	tl.text = Tr.t("%d kupa") % from
	pb.value = Rank.progress(from)
	h.add_child(_vsep())
	var btns := VBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 8)
	var a := UI.button("YENİ PARTİ", UI.GREEN, Color.WHITE, "", "play", 26)
	a.custom_minimum_size = Vector2(210, 64)
	a.pressed.connect(func(): again.emit())
	btns.add_child(a)
	var m := UI.button("Ana Menü", UI.PAPER, UI.NAVY, "", "home", 20)
	m.custom_minimum_size = Vector2(210, 48)
	m.pressed.connect(func(): to_menu.emit())
	btns.add_child(m)
	h.add_child(btns)
	_reward_button(root, ins)


## Ödüllü reklam: birinci partinin elmasını ikiye katlar, diğerleri REWARD_OTHER alır. Bir kez.
func _reward_button(root: Control, ins: Vector4) -> void:
	var n := bonus if bonus > 0 else REWARD_OTHER
	var b := UI.button(Tr.t("+%d ELMAS") % n, UI.ORANGE, Color.WHITE, "Plus hediyen" if Profile.plus else "Reklam izle", "gem", 26)
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	b.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	b.grow_vertical = Control.GROW_DIRECTION_BEGIN
	b.offset_right = -24 - ins.z
	b.offset_bottom = -190 - ins.w
	b.set_meta("reward", true)
	root.add_child(b)
	b.visible = Ads.reward_ready()
	# Reklam bu ekran açıkken de hazır olabilir
	var tm := Timer.new()
	tm.wait_time = 0.5
	tm.autostart = true
	b.add_child(tm)
	tm.timeout.connect(func(): b.visible = Ads.reward_ready())
	b.pressed.connect(func():
		tm.stop()
		b.disabled = true
		Ads.reward(func(won: bool):
			if won:
				Profile.add_diamonds(n)
			if not is_instance_valid(b):
				return
			if won:
				Sfx.play("coin")
				UI.toast(root, Tr.t("+%d elmas kazandın!") % n)
				b.queue_free()
			else:
				b.disabled = false
				tm.start()))


func _vsep() -> Control:
	var r := ColorRect.new()
	r.color = Color(1, 1, 1, 0.15)
	r.custom_minimum_size = Vector2(2, 100)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r


## Kurdele şerit: ortada isim, iki yanda katlanmış uçlar.
class _Ribbon extends Control:
	var text := ""

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var pink := UI.PINK
		var dk := pink.darkened(0.35)
		# Uçlar (arkada)
		for sgn in [-1.0, 1.0]:
			var x0: float = w / 2.0 + sgn * (w / 2.0 - 30)
			var x1: float = x0 + sgn * 60
			draw_colored_polygon(PackedVector2Array([Vector2(x0, 14), Vector2(x1, 14), Vector2(x1 - sgn * 18, h / 2.0 + 7), Vector2(x1, h), Vector2(x0, h)]), dk)
			draw_colored_polygon(PackedVector2Array([Vector2(x0, h - 6), Vector2(x0 - sgn * 18, h - 6), Vector2(x0, h + 6)]), dk.darkened(0.3))
		draw_rect(Rect2(Vector2(14, 4), Vector2(w - 28, h - 10)), UI.NAVY)
		draw_rect(Rect2(Vector2(18, 0), Vector2(w - 36, h - 10)), pink)
		draw_rect(Rect2(Vector2(18, 4), Vector2(w - 36, 4)), Color(1, 1, 1, 0.35))
		var f := UI.font_bold()
		var fs := 34
		while fs > 18 and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w - 70:
			fs -= 2
		var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p := Vector2((w - tw) / 2.0, (h - 10) / 2.0 + fs * 0.36)
		draw_string_outline(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, UI.NAVY)
		draw_string(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


class _Progress extends Control:
	var value := 0.0
	var col := Color.WHITE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.15)
		sb.set_corner_radius_all(int(size.y / 2))
		draw_style_box(sb, r)
		if value > 0.01:
			var sb2 := sb.duplicate()
			sb2.bg_color = col
			draw_style_box(sb2, Rect2(Vector2.ZERO, Vector2(maxf(size.y, size.x * value), size.y)))
