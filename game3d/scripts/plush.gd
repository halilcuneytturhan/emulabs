class_name Plush
extends RefCounted
## Yün pelüş karakterleri koddan üretir (model dosyası gerekmez).
## Gövde = kafa + gövde tek parça kapsül; ön yüz -Z yönündedir.

const WOOL_SHADER := preload("res://scripts/wool.gdshader")

const DARK := Color(0.12, 0.1, 0.14)
const PINK := Color(0.97, 0.55, 0.66)

## Mağazadaki karakterlerden esinlenen kadro.
const LOOKS := [
	{"name": "Pamuk", "species": "tavsan", "color": Color(0.96, 0.94, 0.91), "hat": "sapka", "hat_color": Color(0.17, 0.17, 0.2)},
	{"name": "Bal", "species": "ayi", "color": Color(0.85, 0.6, 0.36), "hat": "tac", "hat_color": Color.WHITE},
	{"name": "Duman", "species": "kedi", "color": Color(0.66, 0.68, 0.72), "hat": "bere", "hat_color": Color(0.18, 0.48, 0.33)},
	{"name": "Ateş", "species": "tilki", "color": Color(0.94, 0.48, 0.23), "hat": "sapka", "hat_color": Color(0.17, 0.17, 0.2)},
	{"name": "Fıstık", "species": "kurbaga", "color": Color(0.42, 0.8, 0.42), "hat": "sapka", "hat_color": Color(0.82, 0.23, 0.23)},
	{"name": "Pembiş", "species": "tavsan", "color": Color(0.96, 0.65, 0.78), "hat": "tac", "hat_color": Color.WHITE},
	{"name": "Bulut", "species": "ayi", "color": Color(0.56, 0.78, 0.95), "hat": "sapka", "hat_color": Color(0.82, 0.23, 0.23)},
	{"name": "Kiraz", "species": "kedi", "color": Color(0.9, 0.28, 0.3), "hat": "bere", "hat_color": Color(0.18, 0.48, 0.33)},
]


static func wool(color: Color, scale := 10.0, fuzz := 0.25, contrast := 0.5) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WOOL_SHADER
	m.set_shader_parameter("base_color", color)
	m.set_shader_parameter("stitch_scale", scale)
	m.set_shader_parameter("fuzz_strength", fuzz)
	m.set_shader_parameter("contrast", contrast)
	return m


static func flat(color: Color, rough := 0.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m


static func sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 24
	s.rings = 12
	return s


static func capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 24
	c.rings = 8
	return c


static func cone(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 16
	return c


static func cylinder(r: float, h: float, top := -1.0) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r if top < 0.0 else top
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 24
	return c


static func box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func add_mesh(parent: Node3D, m: Mesh, mat: Material, pos := Vector3.ZERO,
		rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


## Gövdeyi, yüzü, kulakları ve şapkayı [root] altına kurar.
## Döner: {"mat": gövde materyali, "eyes": Node3D, "ko_eyes": Node3D}
static func build_body(root: Node3D, look: Dictionary) -> Dictionary:
	var base: Color = look.color
	var body_mat := wool(base)
	add_mesh(root, capsule(0.6, 1.7), body_mat)
	# Karın
	add_mesh(root, sphere(0.42), wool(base.lightened(0.3), 14.0), Vector3(0, -0.28, -0.42),
		Vector3.ZERO, Vector3(1, 1, 0.55))
	_build_ears(root, look.species, base)
	var faces := _build_face(root)
	_build_stitches(root, base)
	_build_hat(root, look)
	return {"mat": body_mat, "eyes": faces[0], "ko_eyes": faces[1]}


static func _build_face(root: Node3D) -> Array:
	var eyes := Node3D.new()
	root.add_child(eyes)
	var ko := Node3D.new()
	ko.visible = false
	root.add_child(ko)
	var white := flat(Color.WHITE, 0.3)
	var dark := flat(DARK, 0.2)
	for side in [-1.0, 1.0]:
		var x: float = side * 0.21
		# Düğme gözler
		add_mesh(eyes, sphere(0.14), white, Vector3(x, 0.3, -0.53), Vector3.ZERO, Vector3(1, 1.1, 0.55))
		add_mesh(eyes, sphere(0.085), dark, Vector3(x, 0.29, -0.6), Vector3.ZERO, Vector3(1, 1, 0.5))
		add_mesh(eyes, sphere(0.028), white, Vector3(x - 0.03, 0.33, -0.645))
		# Nakavt gözleri (X)
		for a in [PI / 4, -PI / 4]:
			add_mesh(ko, box(Vector3(0.24, 0.045, 0.03)), dark, Vector3(x, 0.3, -0.6), Vector3(0, 0, a))
		# Yanaklar
		add_mesh(root, sphere(0.09), flat(PINK, 0.8), Vector3(side * 0.38, 0.12, -0.45),
			Vector3.ZERO, Vector3(1, 0.55, 0.3))
	# Ağız
	add_mesh(root, capsule(0.018, 0.13), dark, Vector3(0, 0.12, -0.597), Vector3(0, 0, PI / 2))
	return [eyes, ko]


static func _build_stitches(root: Node3D, base: Color) -> void:
	var anchor := Node3D.new()
	anchor.position = Vector3(0.585, -0.2, -0.1)
	anchor.rotation = Vector3(0, PI / 2, 0)
	root.add_child(anchor)
	var thread := flat(base.darkened(0.45), 0.9)
	for i in 2:
		for a in [PI / 4, -PI / 4]:
			add_mesh(anchor, box(Vector3(0.18, 0.03, 0.03)), thread, Vector3(0, i * -0.22, 0), Vector3(0, 0, a))


static func _build_ears(root: Node3D, species: String, base: Color) -> void:
	var mat := wool(base, 12.0)
	var inner := flat(PINK, 0.9)
	for side in [-1.0, 1.0]:
		match species:
			"tavsan":
				var ear := Node3D.new()
				ear.position = Vector3(side * 0.22, 0.95, 0.05)
				ear.rotation = Vector3(0.1, 0, -side * 0.15)
				root.add_child(ear)
				add_mesh(ear, capsule(0.13, 0.8), mat, Vector3(0, 0.3, 0))
				add_mesh(ear, capsule(0.06, 0.55), inner, Vector3(0, 0.3, -0.09))
			"ayi":
				add_mesh(root, sphere(0.19), mat, Vector3(side * 0.4, 0.72, 0.05))
				add_mesh(root, sphere(0.1), inner, Vector3(side * 0.42, 0.74, -0.08), Vector3.ZERO, Vector3(1, 1, 0.5))
			"kedi", "tilki":
				var big := 1.25 if species == "tilki" else 1.0
				add_mesh(root, cone(0.2 * big, 0.42 * big), mat, Vector3(side * 0.33, 0.83, 0.02),
					Vector3(0, 0, -side * 0.35))
				add_mesh(root, cone(0.1 * big, 0.26 * big),
					flat(DARK if species == "tilki" else PINK, 0.9),
					Vector3(side * 0.34, 0.82, -0.1), Vector3(0, 0, -side * 0.35))
			"kurbaga":
				add_mesh(root, sphere(0.22), mat, Vector3(side * 0.28, 0.75, -0.05))


static func _build_hat(root: Node3D, look: Dictionary) -> void:
	var hc: Color = look.hat_color
	var gold := flat(Color(0.98, 0.78, 0.2), 0.35)
	gold.metallic = 0.4
	match look.hat:
		"sapka":
			var dome := sphere(0.63)
			dome.is_hemisphere = true
			dome.height = 0.63
			add_mesh(root, dome, wool(hc, 14.0), Vector3(0, 0.5, 0), Vector3.ZERO, Vector3(1, 0.8, 1))
			add_mesh(root, cylinder(0.36, 0.05), wool(hc.darkened(0.1), 16.0), Vector3(0, 0.52, -0.6),
				Vector3.ZERO, Vector3(1.1, 1, 1.15))
			add_mesh(root, sphere(0.07), gold, Vector3(0, 0.78, -0.43), Vector3.ZERO, Vector3(1, 1, 0.4))
		"bere":
			var dome := sphere(0.64)
			dome.is_hemisphere = true
			dome.height = 0.64
			add_mesh(root, dome, wool(hc, 12.0), Vector3(0, 0.48, 0), Vector3.ZERO, Vector3(1, 1.05, 1))
			add_mesh(root, cylinder(0.645, 0.16), wool(hc.darkened(0.12), 16.0), Vector3(0, 0.52, 0))
			add_mesh(root, sphere(0.15), wool(Color(0.96, 0.95, 0.9), 16.0), Vector3(0, 1.17, 0))
		"tac":
			add_mesh(root, cylinder(0.34, 0.2, 0.36), gold, Vector3(0, 0.86, 0))
			for i in 6:
				var a := TAU * i / 6.0
				var pos := Vector3(sin(a) * 0.33, 1.04, cos(a) * 0.33)
				add_mesh(root, cone(0.07, 0.18), gold, pos)
			var gems := [Color(0.9, 0.2, 0.25), Color(0.2, 0.45, 0.95), Color(0.2, 0.75, 0.35)]
			for i in 3:
				var a := PI + (i - 1) * 0.6
				add_mesh(root, sphere(0.05), flat(gems[i], 0.2), Vector3(sin(a) * 0.36, 0.86, cos(a) * 0.36))


static func shoe(parent: Node3D, pos: Vector3) -> void:
	add_mesh(parent, sphere(0.17), wool(Color(0.97, 0.97, 0.95), 18.0), pos, Vector3.ZERO, Vector3(0.9, 0.6, 1.35))
	add_mesh(parent, box(Vector3(0.3, 0.04, 0.44)), flat(Color(0.85, 0.22, 0.22), 0.6), pos + Vector3(0, -0.07, 0))


## Menüde duran karakter için sabit kol/bacaklar.
static func build_display_limbs(root: Node3D, look: Dictionary) -> void:
	var mat := wool(look.color, 12.0)
	for side in [-1.0, 1.0]:
		add_mesh(root, capsule(0.13, 0.6), mat, Vector3(side * 0.26, -1.0, 0))
		shoe(root, Vector3(side * 0.26, -1.3, -0.06))
		add_mesh(root, capsule(0.11, 0.6), mat, Vector3(side * 0.68, -0.15, 0), Vector3(0, 0, side * 0.4))
