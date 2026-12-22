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
	# Mağazada satılan yeni karakterler
	{"name": "Lokum", "species": "ayi", "color": Color(1.0, 0.78, 0.86), "hat": "tac", "hat_color": Color.WHITE, "locked": true},
	{"name": "Gece", "species": "kedi", "color": Color(0.2, 0.22, 0.42), "hat": "bere", "hat_color": Color(0.95, 0.6, 0.2), "locked": true},
	{"name": "Karamel", "species": "tilki", "color": Color(0.78, 0.5, 0.28), "hat": "bere", "hat_color": Color(0.96, 0.95, 0.9), "locked": true},
	{"name": "Nane", "species": "kurbaga", "color": Color(0.55, 0.9, 0.78), "hat": "tac", "hat_color": Color.WHITE, "locked": true},
	{"name": "Lavanta", "species": "tavsan", "color": Color(0.72, 0.6, 0.92), "hat": "sapka", "hat_color": Color(0.98, 0.85, 0.3), "locked": true},
	{"name": "Zeytin", "species": "ayi", "color": Color(0.45, 0.5, 0.28), "hat": "sapka", "hat_color": Color(0.17, 0.17, 0.2), "locked": true},
	# Yalnız Plus üyelerinin
	{"name": "Yıldız", "species": "tilki", "color": Color(1.0, 0.77, 0.2), "hat": "tac", "hat_color": Color.WHITE, "locked": true, "plus": true},
	{"name": "Safir", "species": "kedi", "color": Color(0.16, 0.36, 0.86), "hat": "bere", "hat_color": Color(1.0, 0.79, 0.24), "locked": true, "plus": true},
	{"name": "Yakut", "species": "ayi", "color": Color(0.76, 0.1, 0.26), "hat": "tac", "hat_color": Color.WHITE, "locked": true, "plus": true},
	{"name": "Ametist", "species": "tavsan", "color": Color(0.52, 0.28, 0.86), "hat": "tac", "hat_color": Color.WHITE, "locked": true, "plus": true},
	{"name": "Zümrüt", "species": "kurbaga", "color": Color(0.06, 0.6, 0.4), "hat": "sapka", "hat_color": Color(1.0, 0.79, 0.24), "locked": true, "plus": true},
	{"name": "Kristal", "species": "tilki", "color": Color(0.74, 0.94, 1.0), "hat": "sapka", "hat_color": Color(0.4, 0.3, 0.85), "locked": true, "plus": true},
]


static var _wools := {}


## Ortak yün malzemesi: aynı ayarı isteyen herkes aynısını paylaşır. Sonradan rengi
## değişecekse own_wool kullan, yoksa paylaşan her şeyin rengi değişir.
static func wool(color: Color, scale := 10.0, fuzz := 0.25, contrast := 0.5) -> ShaderMaterial:
	var key := [color, scale, fuzz, contrast]
	if not _wools.has(key):
		if _wools.size() > 600:
			_wools.clear()
		_wools[key] = own_wool(color, scale, fuzz, contrast)
	return _wools[key]


static func own_wool(color: Color, scale := 10.0, fuzz := 0.25, contrast := 0.5) -> ShaderMaterial:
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
	mi.mesh = Lod.of(m)
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	_cull(mi, m.get_aabb().size * scl)
	parent.add_child(mi)
	return mi


## Küçük parça (göz parıltısı, dikiş) bir pikselin altına inince çizilmez; gölgesi de seçilmez.
## Zemine yapışık ince desenin gölgesi görünmez.
static func _cull(mi: MeshInstance3D, size: Vector3) -> void:
	var r := maxf(size.x, maxf(size.y, size.z)) / 2.0
	if r < 0.12:
		mi.visibility_range_end = r * 900.0
	if r < 0.16 or (size.y < 0.06 and size.x > 0.5 and size.z > 0.5):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Uzak süs (bulut, değirmen, ağaç): gölgesi sahaya düşmez, boşuna çizilmesin.
static func no_shadow(n: Node) -> void:
	if n is GeometryInstance3D:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		no_shadow(c)


## Aynı parçadan çok sayıda (boncuk dizisi): 12'şerli kümeler tek seferde çizilir.
## Kümeler ayrı olduğu için ekran dışındakiler yine atlanır. Noktalar sıralı verilmeli.
static func many(parent: Node3D, m: Mesh, mat: Material, at: PackedVector3Array) -> void:
	for s in range(0, at.size(), 12):
		var part := at.slice(s, s + 12)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Lod.of(m)
		mm.instance_count = part.size()
		for i in part.size():
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, part[i]))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)


## Gövdeyi, yüzü, kulakları ve şapkayı [root] altına kurar.
## Döner: {"mat": gövde materyali, "eyes": Node3D, "ko_eyes": Node3D}
static func build_body(root: Node3D, look: Dictionary) -> Dictionary:
	var base: Color = look.color
	var body_mat := own_wool(base)   # vurulunca parlar, paylaşılmaz
	add_mesh(root, capsule(0.6, 1.7), body_mat)
	# Fasulye beden: alt taraf hafif dolgun (armut), üst yuvarlak
	add_mesh(root, sphere(0.64), body_mat, Vector3(0, -0.34, 0.02), Vector3.ZERO, Vector3(1.05, 0.92, 1.0))
	# Karın
	add_mesh(root, sphere(0.42), wool(base.lightened(0.3), 14.0), Vector3(0, -0.3, -0.48),
		Vector3.ZERO, Vector3(1, 1, 0.55))
	_build_ears(root, look.species, base)
	var faces := _build_face(root)
	_build_stitches(root, base)
	var outfit: Dictionary = look.get("outfit", {})
	if outfit.get("hat", "") != "":
		# Şapka türe göre oturtulur (kurbağanın gözleri, tilkinin kulakları)
		var hat_root := Node3D.new()
		hat_root.position.y = {"kurbaga": 0.2, "tilki": 0.06, "ayi": 0.03}.get(look.species, 0.0)
		root.add_child(hat_root)
		fashion_hat(hat_root, Shop.item(outfit.hat))
	else:
		_build_hat(root, look)
	if outfit.get("glasses", "") != "":
		glasses(root, Shop.item(outfit.glasses))
	if outfit.get("necklace", "") != "":
		necklace(root, Shop.item(outfit.necklace))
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


static func shoe(parent: Node3D, pos: Vector3, style := "") -> void:
	var it := Shop.item(style) if style != "" else {}
	if it.is_empty():
		add_mesh(parent, sphere(0.19), wool(Color(0.97, 0.97, 0.95), 18.0), pos, Vector3.ZERO, Vector3(0.95, 0.62, 1.3))
		add_mesh(parent, cylinder(0.5, 1.0), flat(Color(0.85, 0.22, 0.22), 0.6), pos + Vector3(0, -0.07, 0), Vector3.ZERO, Vector3(0.3, 0.04, 0.44))
		return
	var c1: Color = it.c1
	var c2: Color = it.c2
	match Shop.kind(it):
		"bot":
			add_mesh(parent, sphere(0.18), flat(c1, 0.5), pos, Vector3.ZERO, Vector3(0.95, 0.65, 1.4))
			add_mesh(parent, cylinder(0.15, 0.26), flat(c1, 0.5), pos + Vector3(0, 0.14, 0.03))
			add_mesh(parent, cylinder(0.16, 0.06), wool(c2, 16.0), pos + Vector3(0, 0.28, 0.03))
			add_mesh(parent, cylinder(0.5, 1.0), flat(c1.darkened(0.55), 0.7), pos + Vector3(0, -0.08, 0), Vector3.ZERO, Vector3(0.32, 0.07, 0.48))
		"altinspor", "kanat":
			add_mesh(parent, sphere(0.18), wool(c1, 20.0), pos, Vector3.ZERO, Vector3(0.95, 0.65, 1.4))
			add_mesh(parent, cylinder(0.5, 1.0), flat(Color(0.96, 0.95, 0.9), 0.6), pos + Vector3(0, -0.08, 0), Vector3.ZERO, Vector3(0.32, 0.07, 0.48))
			var g := shiny(c2)
			add_mesh(parent, cylinder(0.5, 1.0), g, pos + Vector3(0, -0.01, 0.02), Vector3.ZERO, Vector3(0.335, 0.03, 0.3))
			for z in [-0.12, 0.0]:
				add_mesh(parent, box(Vector3(0.2, 0.02, 0.02)), g, pos + Vector3(0, 0.1, z - 0.05), Vector3(0, 0.6, 0))
				add_mesh(parent, box(Vector3(0.2, 0.02, 0.02)), g, pos + Vector3(0, 0.1, z - 0.05), Vector3(0, -0.6, 0))
			if Shop.kind(it) == "kanat":   # topuktan geriye açılan tüyler
				for side in [-1.0, 1.0]:
					for k in 3:
						var a := 0.45 + k * 0.42
						var ln := 0.3 - k * 0.06
						add_mesh(parent, capsule(0.04, ln), flat(c2 if k == 1 else Color.WHITE, 0.4), pos + Vector3(side * 0.19, 0.03 + cos(a) * ln * 0.5, 0.06 + sin(a) * ln * 0.5), Vector3(a, 0, -side * 0.2), Vector3(0.6, 1, 1.3))
		"paten":
			# Bilekli paten: üstte örgü bot, altta tekerlekler
			add_mesh(parent, sphere(0.18), wool(c1, 18.0), pos + Vector3(0, 0.06, 0), Vector3.ZERO, Vector3(0.95, 0.7, 1.35))
			add_mesh(parent, cylinder(0.15, 0.22), wool(c1, 18.0), pos + Vector3(0, 0.18, 0.04))
			add_mesh(parent, cylinder(0.155, 0.05), wool(c2, 16.0), pos + Vector3(0, 0.29, 0.04))
			add_mesh(parent, cylinder(0.5, 1.0), flat(c2, 0.5), pos + Vector3(0, -0.04, 0), Vector3.ZERO, Vector3(0.3, 0.05, 0.46))
			var wh := flat(Color(0.98, 0.85, 0.3) if c1.get_luminance() < 0.4 else Color(0.25, 0.25, 0.3), 0.3)
			for z in [-0.14, 0.14]:
				for x in [-0.09, 0.09]:
					add_mesh(parent, cylinder(0.06, 0.05), wh, pos + Vector3(x, -0.11, z), Vector3(0, 0, PI / 2))
		"terlik":
			# Yassı oval taban, üstte kalın örgü bant; burun açık
			add_mesh(parent, cylinder(0.5, 1.0), flat(c2, 0.6), pos + Vector3(0, -0.07, 0), Vector3.ZERO, Vector3(0.32, 0.07, 0.48))
			add_mesh(parent, cylinder(0.5, 1.0), flat(c1, 0.6), pos + Vector3(0, -0.035, 0), Vector3.ZERO, Vector3(0.3, 0.025, 0.45))
			add_mesh(parent, capsule(0.07, 0.36), wool(c1, 16.0), pos + Vector3(0, 0.0, -0.06), Vector3(0, 0, PI / 2), Vector3(1, 1, 1.6))
			add_mesh(parent, sphere(0.16), wool(Color(0.97, 0.95, 0.92), 18.0), pos + Vector3(0, -0.01, 0.04), Vector3.ZERO, Vector3(0.85, 0.45, 1.1))
		"loafer":
			add_mesh(parent, sphere(0.17), flat(c1, 0.35), pos, Vector3.ZERO, Vector3(0.9, 0.55, 1.45))
			add_mesh(parent, cylinder(0.5, 1.0), flat(c1.darkened(0.5), 0.6), pos + Vector3(0, -0.07, 0), Vector3.ZERO, Vector3(0.3, 0.05, 0.46))
			add_mesh(parent, box(Vector3(0.16, 0.05, 0.05)), shiny(c2), pos + Vector3(0, 0.07, -0.13))
		_:
			add_mesh(parent, sphere(0.17), wool(c1, 18.0), pos + Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(0.9, 0.6, 1.35))
			add_mesh(parent, cylinder(0.5, 1.0), flat(c2, 0.6), pos + Vector3(0, -0.07, 0), Vector3.ZERO, Vector3(0.32, 0.16, 0.46))


## Düğümün altındaki parçaların en alçak noktası (düğümün kendi ekseninde): taban yüksekliği.
static func low_y(n: Node3D) -> float:
	var y := INF
	for c in n.get_children():
		if c is MeshInstance3D and c.mesh:
			y = minf(y, (c.transform * c.mesh.get_aabb()).position.y)
	return y


## Parlak metal malzeme (altın, çelik).
static func shiny(c: Color) -> StandardMaterial3D:
	var m := flat(c.lightened(0.08), 0.28)
	m.metallic = 0.4
	m.metallic_specular = 0.8
	return m


## Mağaza şapkaları (karakterin kendi şapkasının yerine geçer).
static func fashion_hat(root: Node3D, it: Dictionary) -> void:
	if it.is_empty():
		return
	var c1: Color = it.c1
	var c2: Color = it.c2
	match Shop.kind(it):
		"beyzbol":
			var cap := sphere(0.64)
			cap.is_hemisphere = true
			cap.height = 0.5
			add_mesh(root, cap, wool(c1, 12.0), Vector3(0, 0.52, 0), Vector3.ZERO, Vector3(1.02, 0.9, 1.02))
			add_mesh(root, cylinder(0.36, 0.04), flat(c1.darkened(0.1), 0.5), Vector3(0, 0.56, -0.66), Vector3(0.12, 0, 0), Vector3(1.0, 1, 1.25))
			add_mesh(root, sphere(0.06), flat(c2, 0.5), Vector3(0, 0.98, 0))
			add_mesh(root, cylinder(0.14, 0.02), flat(c2, 0.5), Vector3(0, 0.78, -0.55), Vector3(PI / 2 - 0.5, 0, 0))
		"tac":
			var g := shiny(c1)
			add_mesh(root, cylinder(0.42, 0.42, 0.16), g, Vector3(0, 0.66, 0))
			add_mesh(root, sphere(0.38), wool(c2, 12.0), Vector3(0, 0.74, 0), Vector3.ZERO, Vector3(1, 0.55, 1))
			for k in 6:
				var a := TAU * k / 6.0
				add_mesh(root, cone(0.08, 0.24), g, Vector3(sin(a) * 0.4, 0.84, cos(a) * 0.4))
				if it.get("plus", false):   # Plus tacı: kapalı taç, tepesinde büyük altın küre
					add_mesh(root, capsule(0.035, 0.5), g, Vector3(sin(a) * 0.2, 1.06, cos(a) * 0.2), Vector3(-0.95 * cos(a), 0, 0.95 * sin(a)))
					if k == 0:
						add_mesh(root, sphere(0.12), g, Vector3(0, 1.26, 0))
				add_mesh(root, sphere(0.05), shiny(Color("ff4f7a") if k % 2 == 0 else Color("6fd3ff")), Vector3(sin(a) * 0.43, 0.68, cos(a) * 0.43))
		"fotr":
			add_mesh(root, cylinder(0.82, 0.05), wool(c1, 14.0), Vector3(0, 0.66, 0), Vector3(0.08, 0, 0))
			add_mesh(root, cylinder(0.44, 0.44, 0.36), wool(c1, 14.0), Vector3(0, 0.9, 0))
			add_mesh(root, cylinder(0.45, 0.1, 0.44), shiny(c2), Vector3(0, 0.74, 0))
			add_mesh(root, box(Vector3(0.5, 0.04, 0.6)), wool(c1.darkened(0.15), 14.0), Vector3(0, 1.11, 0))
		"kasket":
			var dome := sphere(0.64)
			dome.is_hemisphere = true
			dome.height = 0.5
			add_mesh(root, dome, wool(c1, 10.0, 0.3, 0.8), Vector3(0, 0.55, 0), Vector3(-0.08, 0, 0), Vector3(1.02, 0.85, 1.05))
			add_mesh(root, cylinder(0.4, 0.05), wool(c1.darkened(0.1), 10.0), Vector3(0, 0.6, -0.62), Vector3(0.1, 0, 0), Vector3(1.1, 1, 0.8))
			add_mesh(root, sphere(0.07), wool(c2, 12.0), Vector3(0, 1.0, 0))
		"sihir":
			add_mesh(root, cylinder(0.8, 0.05), wool(c1, 14.0), Vector3(0, 0.66, 0), Vector3(0.08, 0, 0))
			add_mesh(root, cone(0.46, 0.72), wool(c1, 14.0), Vector3(0, 1.015, 0))
			add_mesh(root, cylinder(0.45, 0.11, 0.41), shiny(c2), Vector3(0, 0.74, 0))
			for q in [[PI, 0.26], [PI - 0.7, 0.37], [PI + 0.8, 0.39], [0.0, 0.3], [PI, 0.52]]:
				var rr: float = 0.46 * (1.0 - q[1] / 0.72)
				add_mesh(root, sphere(0.045), shiny(c2), Vector3(sin(q[0]) * rr, 0.655 + q[1], cos(q[0]) * rr))
			add_mesh(root, sphere(0.065), shiny(c2), Vector3(0, 1.36, 0))
		"silindir":
			add_mesh(root, cylinder(0.76, 0.05), wool(c1, 14.0), Vector3(0, 0.66, 0), Vector3(0.05, 0, 0))
			add_mesh(root, cylinder(0.42, 0.66, 0.48), wool(c1, 14.0), Vector3(0, 0.99, 0))
			add_mesh(root, cylinder(0.435, 0.14, 0.445), flat(c2, 0.4), Vector3(0, 0.77, 0))
			add_mesh(root, sphere(0.07), shiny(Color("ffc93c")), Vector3(0, 0.77, -0.45))
		"boynuz":
			var helm := sphere(0.64)
			helm.is_hemisphere = true
			helm.height = 0.56
			add_mesh(root, helm, shiny(c1), Vector3(0, 0.5, 0), Vector3.ZERO, Vector3(1.02, 0.95, 1.02))
			add_mesh(root, cylinder(0.665, 0.13), shiny(Color("ffc93c")), Vector3(0, 0.55, 0))
			for side in [-1.0, 1.0]:
				for k in 9:   # yana çıkıp yukarı kıvrılan boynuz
					var u := k / 8.0
					add_mesh(root, sphere(0.15 * (1.0 - u * 0.75)), flat(c2, 0.4), Vector3(side * (0.55 + 0.36 * sin(u * PI * 0.5)), 0.74 + 0.6 * u * u + 0.05 * u, 0))
		"kulaklik":
			# Başın üstünden geçen yay ve yanlarda yastıklı kulaklar
			for k in 29:   # sık diz: düz bir yay gibi görünsün
				var a := -PI / 2 + PI * k / 28.0
				add_mesh(root, sphere(0.07), shiny(c1) if it.id == "altinkulaklik" else flat(c1, 0.4), Vector3(sin(a) * 0.68, 0.3 + cos(a) * 0.62, 0.05))
			for side in [-1.0, 1.0]:
				add_mesh(root, cylinder(0.24, 0.16), flat(c1, 0.4), Vector3(side * 0.66, 0.24, 0.02), Vector3(0, 0, PI / 2))
				add_mesh(root, cylinder(0.19, 0.06), wool(c2, 14.0), Vector3(side * 0.58, 0.24, 0.02), Vector3(0, 0, PI / 2))
				add_mesh(root, sphere(0.06), flat(c2, 0.3), Vector3(side * 0.75, 0.24, 0.02))
		"cicek":
			# Örgü sap halkası, üstünde çiçekler
			var ring := TorusMesh.new()
			# Başa oturur (havada hale gibi durmasın): halka kafa çevresine sarılır
			ring.inner_radius = 0.47
			ring.outer_radius = 0.55
			add_mesh(root, ring, wool(Color("4caf6a"), 16.0), Vector3(0, 0.55, 0), Vector3(0.05, 0, 0))
			for k in 9:
				var a := TAU * k / 9.0
				var c := Vector3(sin(a) * 0.52, 0.6, cos(a) * 0.52)
				for q in 5:
					var b := TAU * q / 5.0
					add_mesh(root, sphere(0.07), wool(c1, 18.0), c + Vector3(cos(b) * 0.08, 0.02, sin(b) * 0.08), Vector3.ZERO, Vector3(1, 0.6, 1))
				add_mesh(root, sphere(0.05), flat(c2, 0.4), c + Vector3(0, 0.05, 0))
		"ponbere":
			var dome := sphere(0.65)
			dome.is_hemisphere = true
			dome.height = 0.66
			add_mesh(root, dome, wool(c1, 12.0), Vector3(0, 0.48, 0), Vector3.ZERO, Vector3(1, 1.08, 1))
			add_mesh(root, cylinder(0.655, 0.18), wool(c1.darkened(0.12), 16.0), Vector3(0, 0.52, 0))
			add_mesh(root, sphere(0.2), shiny(c2), Vector3(0, 1.22, 0))


## Gözlükler: gözlerin önünde çerçeve + cam.
static func glasses(root: Node3D, it: Dictionary) -> void:
	if it.is_empty():
		return
	var c1: Color = it.c1
	var c2: Color = it.c2
	var gk := Shop.kind(it)
	var frame := shiny(c1) if gk in ["riviera", "yildiz"] or gk == "kalp" and it.id != "kalp" else flat(c1, 0.3)
	var lens := StandardMaterial3D.new()
	lens.albedo_color = Color(c2, 0.82 if gk != "kalin" else 0.35)
	lens.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lens.roughness = 0.1
	lens.metallic = 0.3
	if gk == "kayak":   # kar gözlüğü: geniş bant, tek parça yuvarlak cam
		add_mesh(root, cylinder(0.615, 0.12), wool(c1, 14.0), Vector3(0, 0.31, 0))
		add_mesh(root, capsule(0.19, 0.74), flat(c1, 0.4), Vector3(0, 0.31, -0.63), Vector3(0, 0, PI / 2), Vector3(1, 1, 0.45))
		var gl := flat(c2, 0.08)
		gl.metallic = 0.6
		gl.emission_enabled = true
		gl.emission = c2
		gl.emission_energy_multiplier = 0.25
		add_mesh(root, capsule(0.155, 0.66), gl, Vector3(0, 0.31, -0.69), Vector3(0, 0, PI / 2), Vector3(1, 1, 0.3))
		return
	if gk == "vizor":   # tek parça parlak cam, başı saran bant
		var glow := flat(c2, 0.15)
		glow.emission_enabled = true
		glow.emission = c2
		glow.emission_energy_multiplier = 0.45
		add_mesh(root, cylinder(0.615, 0.09), flat(c1, 0.5), Vector3(0, 0.31, 0))
		for k in 9:
			var a := (k - 4) * 0.2
			var at := Vector3(sin(a) * 0.68, 0.31, -cos(a) * 0.68)
			add_mesh(root, box(Vector3(0.145, 0.2, 0.05)), glow, at, Vector3(0, -a, 0))
			for dy in [-0.115, 0.115]:
				add_mesh(root, box(Vector3(0.15, 0.04, 0.07)), frame, at + Vector3(0, dy, 0), Vector3(0, -a, 0))
		return
	for side in [-1.0, 1.0]:
		var p := Vector3(side * 0.22, 0.31, -0.66)
		match gk:
			"kalin":
				add_mesh(root, box(Vector3(0.32, 0.26, 0.05)), frame, p)
				add_mesh(root, box(Vector3(0.24, 0.18, 0.02)), lens, p + Vector3(0, 0, -0.03))
			"kalp":
				for k in [-1.0, 1.0]:
					add_mesh(root, sphere(0.1), lens, p + Vector3(k * 0.065, 0.04, -0.01), Vector3.ZERO, Vector3(1, 1, 0.3))
				add_mesh(root, cone(0.13, 0.17), lens, p + Vector3(0, -0.08, -0.01), Vector3(PI, 0, 0), Vector3(1.05, 1, 0.3))
				var t := TorusMesh.new()
				t.inner_radius = 0.15
				t.outer_radius = 0.18
				add_mesh(root, t, frame, p, Vector3(PI / 2, 0, 0))
			"yildiz":
				var star := flat(c2, 0.15)
				for q in [[frame, 1.0, 0.0], [star, 0.72, -0.035]]:   # çerçeve, önünde renkli cam
					add_mesh(root, cylinder(0.105 * q[1], 0.03), q[0], p + Vector3(0, 0, q[2]), Vector3(PI / 2, 0, 0))
					for k in 5:
						var a := TAU * k / 5.0
						add_mesh(root, cone(0.075 * q[1], 0.14 * q[1]), q[0], p + Vector3(-sin(a) * 0.14 * q[1], cos(a) * 0.14 * q[1], q[2]), Vector3(0, 0, a), Vector3(1, 1, 0.22))
			_:
				var tor := TorusMesh.new()
				tor.inner_radius = 0.14
				tor.outer_radius = 0.175
				add_mesh(root, tor, frame, p, Vector3(PI / 2, 0, 0))
				add_mesh(root, cylinder(0.145, 0.02), lens, p, Vector3(PI / 2, 0, 0))
		# Saplar
		add_mesh(root, box(Vector3(0.03, 0.03, 0.4)), frame, Vector3(side * 0.42, 0.33, -0.48), Vector3(0, side * 0.35, 0))
	add_mesh(root, box(Vector3(0.14, 0.03, 0.03)), frame, Vector3(0, 0.34, -0.68))


## Kolyeler: boyun çevresinde, önde sarkan.
static func necklace(root: Node3D, it: Dictionary) -> void:
	if it.is_empty():
		return
	var c1: Color = it.c1
	var c2: Color = it.c2
	var n := Node3D.new()
	# Ağız 0.12'de: halka önde onun altına iner, arkada ensede yükselir
	n.position = Vector3(0, -0.04, -0.02)
	n.rotation.x = -0.24
	n.scale = Vector3(1.06, 1, 1.08)
	root.add_child(n)
	match Shop.kind(it):
		"gerdanlik":
			var t0 := TorusMesh.new()
			t0.inner_radius = 0.56
			t0.outer_radius = 0.64
			add_mesh(n, t0, flat(c1, 0.6), Vector3(0, 0.08, 0))
			add_mesh(n, sphere(0.09), shiny(c2), Vector3(0, 0.02, -0.66), Vector3.ZERO, Vector3(1, 1.3, 0.6))
		"zincir":
			var g := shiny(c1)
			for i in 22:
				var a := TAU * i / 22.0
				add_mesh(n, sphere(0.06), g, Vector3(sin(a) * 0.62, 0, cos(a) * 0.62), Vector3.ZERO, Vector3(1.4, 0.8, 0.9))
			add_mesh(n, cylinder(0.12, 0.04), g, Vector3(0, -0.11, -0.69), Vector3(PI / 2 - 0.3, 0, 0))
		"inci":
			var pm := flat(c1, 0.15)
			pm.metallic = 0.2
			pm.clearcoat_enabled = true
			for i in 30:
				var a := TAU * i / 30.0
				add_mesh(n, sphere(0.055), pm, Vector3(sin(a) * 0.62, 0, cos(a) * 0.62))
		"papyon":
			var tb := TorusMesh.new()
			tb.inner_radius = 0.59
			tb.outer_radius = 0.64
			add_mesh(n, tb, flat(c1, 0.6))
			for side in [-1.0, 1.0]:
				add_mesh(n, cone(0.17, 0.3), wool(c1, 14.0), Vector3(side * 0.15, -0.04, -0.7), Vector3(0, 0, side * PI / 2), Vector3(1, 1, 0.5))
			add_mesh(n, sphere(0.075), shiny(c2), Vector3(0, -0.04, -0.72))
		"atki":
			var ts := TorusMesh.new()
			ts.inner_radius = 0.52
			ts.outer_radius = 0.74
			add_mesh(n, ts, wool(c1, 14.0), Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1, 1.1, 1))
			var stripe := TorusMesh.new()
			stripe.inner_radius = 0.09
			stripe.outer_radius = 0.127
			for k in 12:
				var a := TAU * (k + 0.5) / 12.0
				add_mesh(n, stripe, wool(c2, 14.0), Vector3(sin(a) * 0.63, 0.02, cos(a) * 0.63), Vector3(0, a, PI / 2))
			var tail := Node3D.new()   # halkanın eğimini geri al: uç dik sarksın
			tail.position = Vector3(0.2, -0.04, -0.7)
			tail.rotation.x = 0.24
			n.add_child(tail)
			add_mesh(tail, box(Vector3(0.22, 0.44, 0.08)), wool(c1, 14.0), Vector3(0, -0.22, 0))
			for y in [-0.17, -0.27, -0.37]:
				add_mesh(tail, box(Vector3(0.225, 0.045, 0.09)), wool(c2, 14.0), Vector3(0, y, 0))
			for k in 4:
				add_mesh(tail, capsule(0.022, 0.1), wool(c2, 14.0), Vector3(-0.08 + k * 0.053, -0.47, 0))
		"lei":
			for i in 18:
				var a := TAU * i / 18.0
				var c := Vector3(sin(a) * 0.63, 0, cos(a) * 0.63)
				var col: Color = c1 if i % 3 != 2 else c2
				for q in 5:
					var b := TAU * q / 5.0 + a
					add_mesh(n, sphere(0.06), wool(col, 18.0), c + Vector3(cos(b) * 0.06, sin(b) * 0.06, 0), Vector3.ZERO, Vector3(1, 1, 0.6))
				add_mesh(n, sphere(0.035), flat(Color("ffe27a") if col != c2 else Color.WHITE, 0.4), c)
		"madalyon":
			var g2 := shiny(c1)
			var t := TorusMesh.new()
			t.inner_radius = 0.6
			t.outer_radius = 0.635
			add_mesh(n, t, g2)
			add_mesh(n, cylinder(0.16, 0.05), g2, Vector3(0, -0.14, -0.7), Vector3(PI / 2 - 0.3, 0, 0))
			add_mesh(n, cylinder(0.1, 0.055), flat(c2, 0.4), Vector3(0, -0.14, -0.705), Vector3(PI / 2 - 0.3, 0, 0))
			for k in 4:
				var a2 := TAU * k / 4.0 + PI / 4
				add_mesh(n, cylinder(0.018, 0.06), g2, Vector3(cos(a2) * 0.04, -0.14 + sin(a2) * 0.04, -0.73), Vector3(PI / 2 - 0.3, 0, 0))


## Kol saati: bileğe takılır. parent = kol düğümü, pos = bilek (kol yerel).
static func watch(parent: Node3D, pos: Vector3, id: String, side := -1.0) -> void:
	var it := Shop.item(id)
	if it.is_empty():
		return
	var c1: Color = it.c1
	var c2: Color = it.c2
	var band := TorusMesh.new()
	band.inner_radius = 0.108
	band.outer_radius = 0.142
	var strap_c: Color = it.get("strap", Color(0, 0, 0, 0))
	var band_m := shiny(c1) if strap_c.a == 0.0 else flat(strap_c, 0.7)
	add_mesh(parent, band, band_m, pos, Vector3.ZERO, Vector3(1, 2.2, 1))
	var face := Node3D.new()
	# Kadran bileğin üstünde, karakterin önüne (kameraya) bakar
	face.position = pos + Vector3(0, 0, -0.13)
	face.rotation.x = -PI / 2
	parent.add_child(face)
	face.scale = Vector3.ONE * 1.05
	var wk := Shop.kind(it)
	var ink := Color(0.1, 0.1, 0.12) if c2.get_luminance() > 0.45 else Color(0.95, 0.95, 0.92)
	if wk in ["krono", "pirlanta", "yastik"]:
		var c3: Color = it.get("c3", c2)
		if wk == "yastik":
			add_mesh(face, box(Vector3(0.24, 0.06, 0.23)), shiny(c1), Vector3.ZERO)
			add_mesh(face, box(Vector3(0.18, 0.065, 0.17)), flat(c2, 0.25), Vector3(0, 0.003, 0))
			for k in 6:
				add_mesh(face, box(Vector3(0.17, 0.068, 0.008)), flat(c3, 0.2), Vector3(0, 0.004, -0.07 + k * 0.028))
			for sx in [-1.0, 1.0]:
				add_mesh(face, box(Vector3(0.03, 0.05, 0.05)), shiny(c1), Vector3(sx * 0.13, 0, 0))
			if it.get("gems", false):
				var gm := shiny(Color("eaf6ff"))
				gm.emission_enabled = true
				gm.emission = Color(0.85, 0.93, 1.0)
				gm.emission_energy_multiplier = 0.6
				for k in 7:
					var t := -0.09 + k * 0.03
					for e in [Vector3(t, 0.04, -0.1), Vector3(t, 0.04, 0.1), Vector3(-0.105, 0.04, t), Vector3(0.105, 0.04, t)]:
						add_mesh(face, box(Vector3(0.022, 0.016, 0.014)), gm, e)
		else:
			add_mesh(face, cylinder(0.12, 0.06), shiny(c1), Vector3.ZERO)
			var bc: Color = it.get("bezel", c1)
			var bz := TorusMesh.new()
			bz.inner_radius = 0.09
			bz.outer_radius = 0.125
			add_mesh(face, bz, flat(bc, 0.3) if wk == "krono" else shiny(c1), Vector3(0, 0.03, 0))
			add_mesh(face, cylinder(0.09, 0.066), flat(c2, 0.25), Vector3(0, 0.004, 0))
			if wk == "pirlanta":
				var gem := shiny(c3)
				gem.emission_enabled = true
				gem.emission = Color(0.8, 0.9, 1.0)
				gem.emission_energy_multiplier = 0.6
				for k in 20:
					var a := TAU * k / 20.0
					add_mesh(face, box(Vector3(0.022, 0.02, 0.012)), gem, Vector3(sin(a) * 0.107, 0.05, cos(a) * 0.107), Vector3(0, a, 0))
				add_mesh(face, box(Vector3(0.05, 0.068, 0.02)), flat(Color.WHITE, 0.3), Vector3(0, 0.004, -0.055))
			else:
				for sd in [Vector3(-0.042, 0, 0), Vector3(0.042, 0, 0), Vector3(0, 0, 0.042)]:
					add_mesh(face, cylinder(0.024, 0.068), flat(c3, 0.3), Vector3(0, 0.004, 0) + sd)
				for pz in [-0.06, 0.06]:
					add_mesh(face, cylinder(0.016, 0.04), shiny(c1), Vector3(0.12, 0, pz), Vector3(0, 0, PI / 2))
			add_mesh(face, cylinder(0.018, 0.04), shiny(c1), Vector3(0.13, 0, 0), Vector3(0, 0, PI / 2))
		add_mesh(face, box(Vector3(0.008, 0.01, 0.07)), flat(ink), Vector3(0, 0.045, -0.025))
		add_mesh(face, box(Vector3(0.05, 0.01, 0.008)), flat(ink), Vector3(0.02, 0.045, 0))
		return
	if wk == "akilli":   # yuvarlak köşeli kasa, parlayan ekran
		add_mesh(face, cylinder(0.5, 1.0), shiny(c1), Vector3.ZERO, Vector3.ZERO, Vector3(0.2, 0.06, 0.23))
		var scr := flat(Color(0.05, 0.05, 0.08), 0.1)
		add_mesh(face, cylinder(0.5, 1.0), scr, Vector3(0, 0.004, 0), Vector3.ZERO, Vector3(0.16, 0.065, 0.19))
		var glow := flat(c2, 0.2)
		glow.emission_enabled = true
		glow.emission = c2
		glow.emission_energy_multiplier = 1.2
		var hr := TorusMesh.new()
		hr.inner_radius = 0.035
		hr.outer_radius = 0.05
		add_mesh(face, hr, glow, Vector3(0, 0.04, 0))
		add_mesh(face, cylinder(0.014, 0.04), shiny(c1), Vector3(0.105, 0, -0.03), Vector3(0, 0, PI / 2))
		return
	if wk == "kare":
		add_mesh(face, box(Vector3(0.19, 0.06, 0.21)), shiny(c1), Vector3.ZERO)
		add_mesh(face, box(Vector3(0.15, 0.065, 0.17)), flat(c2, 0.3), Vector3(0, 0.005, 0))
		add_mesh(face, box(Vector3(0.012, 0.01, 0.06)), flat(Color(0.9, 0.8, 0.4) if c2.get_luminance() < 0.4 else Color(0.1, 0.1, 0.12)), Vector3(0, 0.04, -0.02))
		return
	add_mesh(face, cylinder(0.1, 0.06), shiny(c1), Vector3.ZERO)
	if wk == "dalgic":
		var bz := TorusMesh.new()
		bz.inner_radius = 0.075
		bz.outer_radius = 0.11
		add_mesh(face, bz, flat(c2, 0.25), Vector3(0, 0.03, 0))
		add_mesh(face, sphere(0.012), flat(Color(0.95, 0.95, 0.9)), Vector3(0, 0.05, -0.095))
	var dial := flat(c2, 0.3)
	dial.emission_enabled = true
	dial.emission = c2
	dial.emission_energy_multiplier = 0.15
	add_mesh(face, cylinder(0.075, 0.065), dial, Vector3(0, 0.005, 0))
	if wk == "gunluk":
		add_mesh(face, box(Vector3(0.05, 0.07, 0.022)), flat(Color.WHITE, 0.3), Vector3(0.035, 0.004, 0))
	add_mesh(face, box(Vector3(0.012, 0.01, 0.06)), flat(Color(0.1, 0.1, 0.12)), Vector3(0, 0.04, -0.02))
	add_mesh(face, box(Vector3(0.045, 0.01, 0.012)), flat(Color(0.1, 0.1, 0.12)), Vector3(0.015, 0.04, 0))


## Maçlarda görünebilecek karakterler: yalnızca oyuncunun açtıkları.
## Satın alınmamış karakterler hiçbir maçta (rakip, seyirci, kürsü) çıkmaz.
static func unlocked_looks() -> Array:
	var out: Array = []
	for i in LOOKS.size():
		if Profile.look_unlocked(i):
			out.append(LOOKS[i])
	return out


## Oyuncu kıyafeti eklenmiş görünüm.
static func player_look(i: int) -> Dictionary:
	var l: Dictionary = (LOOKS[i] as Dictionary).duplicate()
	l["outfit"] = Profile.outfit.duplicate()
	l["plus"] = Profile.plus
	return l


## Menüde duran karakter için sabit kol/bacaklar.
static func build_display_limbs(root: Node3D, look: Dictionary) -> void:
	var mat := wool(look.color, 12.0)
	var outfit: Dictionary = look.get("outfit", {})
	for side in [-1.0, 1.0]:
		add_mesh(root, capsule(0.15, 0.42), mat, Vector3(side * 0.27, -1.06, 0))
		shoe(root, Vector3(side * 0.27, -1.3, -0.06), outfit.get("shoes", ""))
		var arm := Node3D.new()
		# Kollar gövdeden belirgin taşar (gövdenin içinde kaybolmasın)
		arm.position = Vector3(side * 0.66, 0.05, 0)
		arm.rotation.z = side * 0.5
		root.add_child(arm)
		add_mesh(arm, capsule(0.15, 0.62), mat, Vector3(0, -0.22, 0))
		add_mesh(arm, sphere(0.18), mat, Vector3(0, -0.5, 0))
		if side < 0.0 and outfit.get("watch", "") != "":
			watch(arm, Vector3(0, -0.4, 0), outfit.watch, side)
