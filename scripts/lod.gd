class_name Lod
extends RefCounted
## Hazır şekilleri (küre, kapsül, silindir, halka) uzaklığa göre sadeleşen modele çevirir.
## Uzaktaki parça daha az üçgenle çizilir; hangisinin seçileceğine Godot ekrandaki hataya
## bakarak karar verir (project.godot: rendering/mesh_lod). Aynı ölçüdeki şekiller tek modeli paylaşır.

const STEPS := [1, 2, 3, 4, 6]
const BASE_ERROR := 0.002   ## en yakın hâlin gerçek şekilden sapması (metre); göz fark etmez
const CACHE_MAX := 900

static var _cache := {}


static func of(m: Mesh) -> Mesh:
	var key := _key(m)
	if key.is_empty():
		return m
	if _cache.has(key):
		return _cache[key]
	if _cache.size() >= CACHE_MAX:
		_cache.clear()   # kullanılan modeller sahnede yaşamaya devam eder
	var out := m if m is BoxMesh else _build(m)
	_cache[key] = out
	return out


static func _key(m: Mesh) -> Array:
	if m is PrimitiveMesh and m.material != null:
		return []
	if m is BoxMesh:
		return ["b", m.size, m.subdivide_width, m.subdivide_height, m.subdivide_depth]
	if m is SphereMesh and not m.is_hemisphere:
		return ["s", m.radius, m.height, m.radial_segments, m.rings]
	if m is CapsuleMesh:
		return ["c", m.radius, m.height, m.radial_segments, m.rings]
	if m is CylinderMesh:
		return ["y", m.top_radius, m.bottom_radius, m.height, m.radial_segments, m.rings, m.cap_top, m.cap_bottom]
	if m is TorusMesh:
		return ["t", m.inner_radius, m.outer_radius, m.rings, m.ring_segments]
	return []


## Şeklin köşe düzeni: [şeritler, kapaklar, köşe sayısı].
## Şerit = [ilk köşe, satır, sütun, ters mi]; kapak = [merkez, çevre köşe sayısı, ters mi].
static func _layout(m: Mesh) -> Array:
	var strips := []
	var caps := []
	var n := 0
	if m is TorusMesh:
		strips = [[0, m.rings + 1, m.ring_segments + 1, true]]
		n = (m.rings + 1) * (m.ring_segments + 1)
	else:
		var cols: int = m.radial_segments + 1
		var rows: int = m.rings + 2
		for i in (3 if m is CapsuleMesh else 1):
			strips.append([n, rows, cols, false])
			n += rows * cols
		if m is CylinderMesh:
			for c in [[m.cap_top and m.top_radius > 0.0, true], [m.cap_bottom and m.bottom_radius > 0.0, false]]:
				if c[0]:
					caps.append([n, cols, c[1]])
					n += cols + 1
	return [strips, caps, n]


static func _picks(count: int, step: int) -> PackedInt32Array:
	var p := PackedInt32Array()
	for i in range(0, count - 1, step):
		p.append(i)
	p.append(count - 1)
	return p


## Atlanan köşelerin, yerine gelen düz çizgiye en büyük uzaklığı.
static func _sag(v: PackedVector3Array, first: int, stride: int, picks: PackedInt32Array) -> float:
	var e := 0.0
	for k in picks.size() - 1:
		var a := v[first + picks[k] * stride]
		var b := v[first + picks[k + 1] * stride]
		for i in range(picks[k] + 1, picks[k + 1]):
			var p := v[first + i * stride]
			e = maxf(e, p.distance_to(Geometry3D.get_closest_point_to_segment(p, a, b)))
	return e


## Sadeleşen hâller, ayrıntılıdan kabaya: [[hata, üçgen dizini], ...]
static func variants(m: Mesh, v: PackedVector3Array) -> Array:
	var lay := _layout(m)
	var out := []
	if lay[2] != v.size():
		return out
	for step in STEPS:
		var ix := PackedInt32Array()
		var err := 0.0
		for s in lay[0]:
			var first: int = s[0]
			var cols: int = s[2]
			var cp := _picks(cols, step)
			var rp := _picks(s[1], step)
			if _sag(v, first, cols, _picks(s[1], s[1])) < 0.0001:
				rp = _picks(s[1], s[1])   # düz yan yüz: ara satır gereksiz
			if cp.size() < 5:
				return out
			var ec := 0.0
			for r in s[1]:
				ec = maxf(ec, _sag(v, first + r * cols, 1, cp))
			var er := 0.0
			for c in cols:
				er = maxf(er, _sag(v, first + c, cols, rp))
			err = maxf(err, ec + er)
			for j in rp.size() - 1:
				for i in cp.size() - 1:
					var a := first + rp[j] * cols + cp[i]
					var b := first + rp[j] * cols + cp[i + 1]
					var c := first + rp[j + 1] * cols + cp[i]
					var d := first + rp[j + 1] * cols + cp[i + 1]
					ix.append_array([c, b, a, c, d, b] if s[3] else [a, b, c, b, d, c])
		for cap in lay[1]:
			var cp := _picks(cap[1], step)
			for i in cp.size() - 1:
				var a: int = cap[0] + 1 + cp[i]
				var b: int = cap[0] + 1 + cp[i + 1]
				ix.append_array([cap[0], b, a] if cap[2] else [cap[0], a, b])
		out.append([err, ix])
	return out


static func _build(m: Mesh) -> Mesh:
	var src := (m as PrimitiveMesh).get_mesh_arrays()
	var all := variants(m, src[Mesh.ARRAY_VERTEX])
	if all.is_empty():
		return m
	while all.size() > 1 and all[1][0] < BASE_ERROR:
		all.pop_front()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = src[Mesh.ARRAY_VERTEX]
	arr[Mesh.ARRAY_NORMAL] = src[Mesh.ARRAY_NORMAL]
	arr[Mesh.ARRAY_INDEX] = all[0][1]
	var lods := {}
	var info := []
	for i in range(1, all.size()):
		lods[all[i][0]] = all[i][1]
		info.append([all[i][0], all[i][1].size() / 3])
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], lods)
	out.set_meta("lods", info)   # yalnız ölçüm ve test için
	return out
