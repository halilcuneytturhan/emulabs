class_name Arena
extends RefCounted
## Yün arena: örgü halı zeminli yuvarlak "havuz", şişme pembe kenar,
## keçe ağaçlar, dev yumaklar ve oyuncak zarlar.

const RADIUS := 16.0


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
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.8, 0.92, 0.95)
	env.fog_density = 0.0025
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-55), deg_to_rad(-30), 0)
	sun.light_energy = 1.0
	sun.light_color = Color(1.0, 0.97, 0.9)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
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
	rim.rings = 64
	rim.ring_segments = 18
	Plush.add_mesh(root, rim, Plush.wool(Color(0.93, 0.4, 0.62), 3.5), Vector3(0, 0.35, 0), Vector3.ZERO,
		Vector3(1, 1.2, 1))
	var rim2 := TorusMesh.new()
	rim2.inner_radius = RADIUS + 0.9
	rim2.outer_radius = RADIUS + 2.1
	rim2.rings = 64
	rim2.ring_segments = 14
	Plush.add_mesh(root, rim2, Plush.wool(Color(0.98, 0.62, 0.24), 3.5), Vector3(0, -0.45, 0))
	# Kenar boncukları
	var bead := Plush.flat(Color(1.0, 0.95, 0.82), 0.4)
	for i in 36:
		var a := TAU * i / 36.0
		Plush.add_mesh(root, Plush.sphere(0.16), bead,
			Vector3(sin(a) * (RADIUS + 2.05), -0.35, cos(a) * (RADIUS + 2.05)))
	# Görünmez duvarlar
	var walls := StaticBody3D.new()
	walls.collision_layer = 1
	for i in 56:
		var a := TAU * i / 56.0
		var ws := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(2.2, 4.0, 0.8)
		ws.shape = bs
		ws.position = Vector3(sin(a) * (RADIUS + 0.7), 1.5, cos(a) * (RADIUS + 0.7))
		ws.rotation = Vector3(0, a, 0)
		walls.add_child(ws)
	root.add_child(walls)

	# Dış zemin
	var outside := PlaneMesh.new()
	outside.size = Vector2(160, 160)
	Plush.add_mesh(root, outside, Plush.wool(Color(0.5, 0.72, 0.42), 1.0, 0.0, 0.25), Vector3(0, -1.0, 0))

	_build_ramps(root)
	_decorate(root)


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


## Dört köşede rampalı yükseltilmiş platform + ortada siper blokları.
static func _build_ramps(root: Node3D) -> void:
	var colors := [Color(0.98, 0.78, 0.35), Color(0.55, 0.7, 0.98), Color(0.98, 0.6, 0.72), Color(0.7, 0.58, 0.95)]
	const PLAT_D := 11.5   # platform merkezinin uzaklığı
	const PLAT := 5.0      # platform kenarı
	const H := 1.4         # platform yüksekliği
	for i in 4:
		var ang := TAU * i / 4.0 + PI / 4.0
		var dir := Vector3(sin(ang), 0, cos(ang))
		var face := Basis.looking_at(dir, Vector3.UP)
		var col: Color = colors[i]
		# Platform (yumuşak minder)
		_block(root, dir * PLAT_D + Vector3.UP * (H / 2.0), Vector3(PLAT, H, PLAT), face, col)
		Plush.add_mesh(root, Plush.cylinder(0.35, 0.3), Plush.wool(col.darkened(0.25), 8.0),
			dir * PLAT_D + Vector3.UP * (H + 0.15))
		# Rampa: platform iç kenarından zemine iner
		var run := 5.0
		var inner := PLAT_D - PLAT / 2.0
		var slope := atan2(H, run)
		var length := sqrt(run * run + H * H)
		var center := dir * (inner - run / 2.0) + Vector3.UP * (H / 2.0 - 0.2)
		var rb := face * Basis(Vector3.RIGHT, slope)
		_block(root, center, Vector3(PLAT * 0.7, 0.4, length + 0.3), rb, col.lightened(0.15))
		# Rampanın kenar dikişleri
		for sx in [-1.0, 1.0]:
			var edge: Vector3 = center + face.x * sx * PLAT * 0.35 + Vector3.UP * 0.22
			var bar := Plush.add_mesh(root, Plush.box(Vector3(0.12, 0.08, length)), Plush.flat(col.darkened(0.4), 0.9), edge)
			bar.global_basis = rb
	# Siper blokları (ortanın etrafında)
	for i in 6:
		var ang := TAU * i / 6.0
		var d := 6.5 if i % 2 == 0 else 8.0
		var pos := Vector3(sin(ang) * d, 0.6, cos(ang) * d)
		if absf(pos.x) < 1.5:
			continue  # başlangıç noktalarını kapatma
		_block(root, pos, Vector3(1.4, 1.2, 1.4), Basis(Vector3.UP, ang * 1.7), Color(0.95, 0.95, 0.97), 4.0)


static func _decorate(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var trunk := Plush.wool(Color(0.55, 0.36, 0.2), 6.0)
	var greens := [Color(0.36, 0.62, 0.38), Color(0.5, 0.74, 0.42), Color(0.3, 0.55, 0.42)]
	# Keçe ağaçlar
	for i in 26:
		var a := rng.randf() * TAU
		var d := rng.randf_range(24.0, 44.0)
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
		var d := rng.randf_range(21.0, 26.0)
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
		var d := rng.randf_range(27.0, 32.0)
		var sz := rng.randf_range(2.5, 4.0)
		var die := Plush.add_mesh(root, Plush.box(Vector3.ONE * sz), Plush.wool(Color(0.95, 0.95, 0.97), 2.0, 0.1),
			Vector3(sin(a) * d, -1.0 + sz / 2.0, cos(a) * d), Vector3(0, rng.randf() * TAU, 0))
		for p in [Vector2(-0.25, -0.25), Vector2(0.25, 0.25), Vector2(0, 0)]:
			Plush.add_mesh(die, Plush.sphere(sz * 0.08), dot,
				Vector3(p.x * sz, p.y * sz, -sz / 2.0), Vector3.ZERO, Vector3(1, 1, 0.3))
