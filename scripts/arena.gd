class_name Arena
extends RefCounted
## Yün arena: örgü halı zeminli yuvarlak "havuz", şişme pembe kenar,
## keçe ağaçlar, dev yumaklar ve oyuncak zarlar.

const RADIUS := 40.0


static func build_environment(parent: Node3D) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.42, 0.7, 0.95)
	sky_mat.sky_horizon_color = Color(0.84, 0.94, 0.92)
	sky_mat.ground_horizon_color = Color(0.7, 0.85, 0.7)
	sky_mat.ground_bottom_color = Color(0.45, 0.65, 0.45)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.82
	# Beyaza yanmasın, renkler canlı kalsın
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.35
	env.adjustment_contrast = 1.1
	env.fog_enabled = true
	env.fog_light_color = Color(0.8, 0.92, 0.95)
	env.fog_density = 0.0008
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-55), deg_to_rad(-30), 0)
	sun.light_energy = 0.85
	sun.light_color = Color(1.0, 0.97, 0.9)
	sun.shadow_enabled = true
	# İki bölmeli gölge: dört bölmelinin yarı çizim yükü
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.4
	sun.directional_shadow_max_distance = 70.0
	parent.add_child(sun)


static func build(parent: Node3D) -> void:
	build_environment(parent)
	var root := Node3D.new()
	root.name = "Arena"
	parent.add_child(root)

	# Zemin (fizik)
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var fs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = RADIUS + 0.5
	cyl.height = 1.0
	fs.shape = cyl
	fs.position = Vector3(0, -0.5, 0)
	floor_body.add_child(fs)
	root.add_child(floor_body)
	Plush.add_mesh(root, Plush.cylinder(RADIUS + 0.5, 1.0), Plush.wool(Color(0.3, 0.66, 0.34), 2.2, 0.05, 0.3),
		Vector3(0, -0.5, 0))
	# Orta çizgi ve daire (dikiş)
	var line := Plush.flat(Color(0.95, 0.97, 0.9), 0.9)
	Plush.add_mesh(root, Plush.box(Vector3(0.12, 0.02, RADIUS * 2.0)), line, Vector3(0, 0.01, 0))
	var ring := TorusMesh.new()
	ring.inner_radius = 3.3
	ring.outer_radius = 3.45
	ring.rings = 48
	Plush.add_mesh(root, ring, line, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1, 0.15, 1))

	# Şişme kenar
	var rim := TorusMesh.new()
	rim.inner_radius = RADIUS
	rim.outer_radius = RADIUS + 1.5
	rim.rings = 96
	rim.ring_segments = 18
	Plush.add_mesh(root, rim, Plush.wool(Color(0.93, 0.4, 0.62), 3.5), Vector3(0, 0.35, 0), Vector3.ZERO,
		Vector3(1, 1.2, 1))
	var rim2 := TorusMesh.new()
	rim2.inner_radius = RADIUS + 0.9
	rim2.outer_radius = RADIUS + 2.1
	rim2.rings = 96
	rim2.ring_segments = 14
	Plush.add_mesh(root, rim2, Plush.wool(Color(0.98, 0.62, 0.24), 3.5), Vector3(0, -0.45, 0))
	# Kenar boncukları
	var bead := Plush.flat(Color(1.0, 0.95, 0.82), 0.4)
	var ring_pts := PackedVector3Array()
	for i in 90:
		var a := TAU * i / 90.0
		ring_pts.append(Vector3(sin(a) * (RADIUS + 2.05), -0.35, cos(a) * (RADIUS + 2.05)))
	Plush.many(root, Plush.sphere(0.16), bead, ring_pts)
	# Görünmez duvarlar
	var walls := StaticBody3D.new()
	walls.collision_layer = 1
	for i in 130:
		var a := TAU * i / 130.0
		var ws := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(2.2, 4.0, 0.8)
		ws.shape = bs
		ws.position = Vector3(sin(a) * (RADIUS + 0.7), 1.5, cos(a) * (RADIUS + 0.7))
		ws.rotation = Vector3(0, a, 0)
		walls.add_child(ws)
	root.add_child(walls)
	fence_ring(root, RADIUS - 0.1)

	# Dış zemin
	var outside := PlaneMesh.new()
	outside.size = Vector2(400, 400)
	Plush.add_mesh(root, outside, Plush.wool(Color(0.5, 0.72, 0.42), 1.0, 0.0, 0.25), Vector3(0, -1.0, 0))

	_build_ramps(root)
	var decor := Node3D.new()
	root.add_child(decor)
	_decorate(decor)
	Plush.no_shadow(decor)


## Yalnız karakterleri durduran görünmez kutu.
static func fence(root: Node3D, pos: Vector3, size: Vector3, yaw := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = Fighter.LAYER_FENCE
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	root.add_child(b)
	b.position = pos
	b.rotation.y = yaw
	return b


## Yuvarlak alanın çevresi; r = iç yüzün merkeze uzaklığı.
static func fence_ring(root: Node3D, r: float) -> void:
	var n := maxi(32, int(r * 2.5))
	for i in n:
		var a := TAU * i / n
		fence(root, Vector3(sin(a) * (r + 1.0), 6, cos(a) * (r + 1.0)), Vector3(TAU * (r + 2.0) / n + 0.3, 16, 2), a)


## Statik yün blok (fizikli). rot: dünya dönüşü (Basis).
static func _block(root: Node3D, pos: Vector3, size: Vector3, basis: Basis, color: Color, scale := 3.0) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = Plush.wool(color, scale)
	body.add_child(m)
	root.add_child(body)
	body.global_transform = Transform3D(basis, pos)


## Rampalı yükseltilmiş platform. ang: merkezden yön, dist: platform merkezi.
static func _platform(root: Node3D, ang: float, dist: float, size: float, h: float, col: Color) -> void:
	var dir := Vector3(sin(ang), 0, cos(ang))
	var face := Basis.looking_at(dir, Vector3.UP)
	_block(root, dir * dist + Vector3.UP * (h / 2.0), Vector3(size, h, size), face, col)
	Plush.add_mesh(root, Plush.cylinder(0.4, 0.3), Plush.wool(col.darkened(0.25), 8.0),
		dir * dist + Vector3.UP * (h + 0.15))
	# Rampa: eğim ~15 derece, platformun merkeze bakan kenarından iner
	var run := h / tan(deg_to_rad(15.0))
	var inner := dist - size / 2.0
	var slope := atan2(h, run)
	var length := sqrt(run * run + h * h)
	var center := dir * (inner - run / 2.0) + Vector3.UP * (h / 2.0 - 0.2)
	var rb := face * Basis(Vector3.RIGHT, slope)
	_block(root, center, Vector3(size * 0.6, 0.4, length + 0.3), rb, col.lightened(0.15))
	for sx in [-1.0, 1.0]:
		var edge: Vector3 = center + face.x * sx * size * 0.3 + Vector3.UP * 0.22
		var bar := Plush.add_mesh(root, Plush.box(Vector3(0.14, 0.08, length)), Plush.flat(col.darkened(0.4), 0.9), edge)
		bar.global_basis = rb


## İç halkada alçak, dış halkada yüksek platformlar; aralarda siper blokları.
static func _build_ramps(root: Node3D) -> void:
	var colors := [Color(0.98, 0.78, 0.35), Color(0.55, 0.7, 0.98), Color(0.98, 0.6, 0.72),
		Color(0.7, 0.58, 0.95), Color(0.55, 0.85, 0.7), Color(0.98, 0.68, 0.45)]
	# İç halka: 4 alçak platform
	for i in 4:
		_platform(root, TAU * i / 4.0 + PI / 4.0, 14.0, 6.0, 1.4, colors[i])
	# Dış halka: 6 yüksek platform (uzun rampalar)
	for i in 6:
		_platform(root, TAU * i / 6.0, 31.0, 8.0, 3.0, colors[(i + 2) % colors.size()])
	# Siper blokları
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 26:
		var ang := rng.randf() * TAU
		var d := rng.randf_range(7.0, 36.0)
		var pos := Vector3(sin(ang) * d, 0, cos(ang) * d)
		if absf(pos.x) < 2.0 and absf(pos.z) < 8.0:
			continue  # başlangıç noktalarını kapatma
		var sz := rng.randf_range(1.2, 2.6)
		var hh := rng.randf_range(1.0, 2.2)
		_block(root, pos + Vector3.UP * hh / 2.0, Vector3(sz, hh, sz), Basis(Vector3.UP, rng.randf() * TAU),
			Color(0.95, 0.95, 0.97), 4.0)


static func _decorate(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var trunk := Plush.wool(Color(0.55, 0.36, 0.2), 6.0)
	var greens := [Color(0.36, 0.62, 0.38), Color(0.5, 0.74, 0.42), Color(0.3, 0.55, 0.42)]
	# Keçe ağaçlar
	for i in 60:
		var a := rng.randf() * TAU
		var d := rng.randf_range(50.0, 90.0)
		var t := Node3D.new()
		t.position = Vector3(sin(a) * d, -1.0, cos(a) * d)
		var s := rng.randf_range(0.8, 1.6)
		t.scale = Vector3.ONE * s
		root.add_child(t)
		Plush.add_mesh(t, Plush.cylinder(0.3, 2.0), trunk, Vector3(0, 1.0, 0))
		var g: Color = greens[rng.randi() % greens.size()]
		var gm := Plush.wool(g, 3.0)
		Plush.add_mesh(t, Plush.sphere(1.5), gm, Vector3(0, 2.6, 0), Vector3.ZERO, Vector3(1, 0.7, 1))
		Plush.add_mesh(t, Plush.sphere(1.15), gm, Vector3(0, 3.6, 0), Vector3.ZERO, Vector3(1, 0.7, 1))
		Plush.add_mesh(t, Plush.sphere(0.75), gm, Vector3(0, 4.4, 0), Vector3.ZERO, Vector3(1, 0.8, 1))
	# Dev yumaklar
	var yarn_cols := [Color(0.95, 0.45, 0.6), Color(0.45, 0.62, 0.95), Color(0.98, 0.8, 0.3), Color(0.6, 0.45, 0.85)]
	for i in 7:
		var a := TAU * i / 7.0 + 0.3
		var d := rng.randf_range(47.0, 55.0)
		var r := rng.randf_range(1.2, 2.2)
		var ball := Plush.add_mesh(root, Plush.sphere(r), Plush.wool(yarn_cols[i % yarn_cols.size()], 2.5),
			Vector3(sin(a) * d, -1.0 + r * 0.9, cos(a) * d), Vector3(rng.randf(), rng.randf(), 0))
		# Sarılı ip halkaları
		for k in 3:
			var tor := TorusMesh.new()
			tor.inner_radius = r * 0.98
			tor.outer_radius = r * 1.04
			Plush.add_mesh(ball, tor, Plush.wool(yarn_cols[i % yarn_cols.size()].lightened(0.15), 6.0),
				Vector3.ZERO, Vector3(k * 1.0, k * 0.7, 0.4 * k))
	# Oyuncak zarlar
	var dot := Plush.flat(Color(0.15, 0.15, 0.2), 0.4)
	for i in 4:
		var a := TAU * i / 4.0 + 0.8
		var d := rng.randf_range(56.0, 66.0)
		var sz := rng.randf_range(2.5, 4.0)
		var die := Plush.add_mesh(root, Plush.box(Vector3.ONE * sz), Plush.wool(Color(0.95, 0.95, 0.97), 2.0, 0.1),
			Vector3(sin(a) * d, -1.0 + sz / 2.0, cos(a) * d), Vector3(0, rng.randf() * TAU, 0))
		for p in [Vector2(-0.25, -0.25), Vector2(0.25, 0.25), Vector2(0, 0)]:
			Plush.add_mesh(die, Plush.sphere(sz * 0.08), dot,
				Vector3(p.x * sz, p.y * sz, -sz / 2.0), Vector3.ZERO, Vector3(1, 1, 0.3))
