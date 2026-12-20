extends MiniGame
## PASTA YIĞMA: her oyuncunun kendi kulesi var. Sallanan yün blok tek dokunuşla
## bırakılır ve gerçek fizikle düşer; kayarsa kule yıkılır. Süre dolunca
## ayakta duran en yüksek kule kazanır.

const BLOCK := Vector3(2.0, 0.5, 1.8)
const MAX_BLOCKS := 12
const SPACING := 5.2
const SWING := 1.5
const CRANE_GAP := 3.2

class Tower:
	var x := 0.0
	var look: Dictionary
	var blocks: Array[RigidBody3D] = []
	var crane: Node3D
	var wait := 0.8
	var dropped := 0
	var height := 0.0
	var best := 0.0
	var phase := 0.0
	var skill := 0.4
	var label: Label3D
	var color_i := 0
	var low_t := 0.0     ## ölçülen kule ne zamandır daha kısa (sallanırken kat düşmesin)
	var show_h := 0.0    ## vinç ve kameranın izlediği yumuşak yükseklik
	var count := 0       ## başka telefondaki kulenin bildirilen katı
	var done := false
	var aim_x := 0.0
	var err := 0.0   ## bırakışlardaki toplam kayma (eşit katta beraberlik bozucu)

var towers: Array[Tower] = []
var _t := 0.0
var _cam_h := 0.0
var _arrow: Node3D
var _mat_cache := {}
const PALETTE := [Color(1.0, 0.5, 0.65), Color(0.4, 0.7, 1.0), Color(1.0, 0.8, 0.3), Color(0.45, 0.85, 0.55), Color(0.7, 0.55, 1.0)]


func _init() -> void:
	title = "Pasta Yığma"
	hint = "Blok sallanırken dokun, tam üstüne bırak! Kayarsa kule yıkılır."
	time_limit = 75.0


func _build_world() -> void:
	Plush.add_mesh(self, Plush.cylinder(90.0, 1.0), Plush.wool(Color(0.45, 0.78, 0.45), 3.0, 0.2, 0.3), Vector3(0, -1.5, 0))
	for i in 4:
		windmill(Vector3(-27 + i * 18.0, -1.0, -26), [Color(1, 0.6, 0.7), Color(0.6, 0.8, 1)][i % 2], 1.5)
	clouds(10, 45.0, 14.0)


func _start() -> void:
	var looks := other_looks(4)
	# 0 = oyuncu (yalnız otomatik oynarken kullanılır: orta seviye bot)
	var skills := [0.4, 0.38, 0.55, 0.75]
	var n := crowd(4)
	var mid := (n - 1) / 2   # kendi kulen hep ortada
	for i in n:
		var t := Tower.new()
		t.x = ((mid if i == 0 else (i - 1 if i <= mid else i)) - (n - 1) / 2.0) * SPACING
		t.look = looks[i]
		t.skill = skills[i]
		t.phase = _rng.randf() * TAU
		t.color_i = i
		_build_pedestal(t)
		towers.append(t)
	_mark_mine(towers[0])
	hud.set_action("BIRAK", "stack")
	hud.set_sides("SEN", "EN İYİ")
	hud.set_jump_visible(false)
	_update_hud()


## Kendi kulen bir bakışta bulunsun: yerde parlayan sarı halka, üstünde zıplayan ok ve SEN.
func _mark_mine(t: Tower) -> void:
	var gold := Plush.flat(Color(1.0, 0.82, 0.2), 0.4)
	gold.emission_enabled = true
	gold.emission = Color(1.0, 0.75, 0.15)
	gold.emission_energy_multiplier = 0.8
	var ring := TorusMesh.new()
	ring.inner_radius = 2.0
	ring.outer_radius = 2.4
	Plush.add_mesh(self, ring, gold, Vector3(t.x, -0.95, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
	_arrow = Node3D.new()
	add_child(_arrow)
	Plush.add_mesh(_arrow, Plush.cone(0.42, 0.75), gold, Vector3.ZERO, Vector3(PI, 0, 0))
	var tag := Fighter.make_tag(Tr.t("SEN"), Fighter.ME_COLOR)
	tag.pixel_size = 0.018
	tag.position = Vector3(0, 1.0, 0)
	_arrow.add_child(tag)


func _build_pedestal(t: Tower) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = Fighter.LAYER_WORLD
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 1.75
	sh.height = 1.0
	cs.shape = sh
	b.add_child(cs)
	var col: Color = t.look.color
	Plush.add_mesh(b, Plush.cylinder(1.75, 1.0), Plush.wool(col, 10.0, 0.3, 0.45))
	Plush.add_mesh(b, Plush.cylinder(1.8, 0.12), Plush.wool(Color(1.0, 0.8, 0.4), 10.0), Vector3(0, 0.44, 0))
	add_child(b)
	b.position = Vector3(t.x, -0.5, 0)
	t.label = floor_label("", Vector3(t.x, -1.6, 1.0), Color(1.0, 0.85, 0.25) if towers.is_empty() else Color.WHITE, 64 if towers.is_empty() else 44)
	t.label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var av := avatar(t.look, Vector3(t.x - 2.9, -1.0, 2.2), 0.5, 0.55)
	av.name = "Av%d" % towers.size()
	t.crane = _block_visual(t)
	add_child(t.crane)
	t.crane.visible = false


func _block_mat(t: Tower, k: int) -> ShaderMaterial:
	var key := "%d_%d" % [t.color_i, k % PALETTE.size()]
	if not _mat_cache.has(key):
		var c: Color = PALETTE[(t.color_i + k) % PALETTE.size()]
		_mat_cache[key] = Plush.wool(c, 9.0, 0.3, 0.45)
	return _mat_cache[key]


func _block_visual(t: Tower) -> Node3D:
	var n := Node3D.new()
	Plush.add_mesh(n, Plush.box(BLOCK), _block_mat(t, t.dropped))
	Plush.add_mesh(n, Plush.box(BLOCK + Vector3(0.05, -0.34, 0.05)), Plush.wool(Color(1.0, 0.82, 0.55), 12.0), Vector3(0, 0.0, 0))
	# Askı ipi
	Plush.add_mesh(n, Plush.cylinder(0.04, 3.0), Plush.flat(Color(0.9, 0.85, 0.75), 0.9), Vector3(0, 1.75, 0))
	return n


func _on_action() -> void:
	_drop(towers[0])


func _on_jump() -> void:
	_drop(towers[0])


func _emote(_e: String) -> void:
	pass


# Ortak maç: herkes kendi kulesini kendi telefonunda dizer, blokların yerini yollar
func _net_own() -> Variant:
	var rows := []
	for i in towers.size():
		if not _mine(i):
			continue
		var t := towers[i]
		var bl := []
		for b in t.blocks:
			var q := b.quaternion
			bl.append([snappedf(b.position.x - t.x, 0.01), snappedf(b.position.y, 0.01), snappedf(b.position.z, 0.01),
				snappedf(q.x, 0.01), snappedf(q.y, 0.01), snappedf(q.z, 0.01), snappedf(q.w, 0.01)])
		rows.append([seat(i), 1 if t.crane.visible else 0, snappedf(t.crane.position.x - t.x, 0.01), t.dropped,
			_blocks_of(t.height), snappedf(t.err, 0.01), 1 if _tower_done(t) else 0, bl])
	return rows


func _net_own_in(_r: int, u: Variant) -> void:
	for row in u:
		var i := net.local(int(row[0]))
		if i < 0 or i >= towers.size() or _mine(i):
			continue
		var t := towers[i]
		t.aim_x = t.x + clampf(float(row[2]), -SWING, SWING)
		if int(row[1]) == 1 and not t.crane.visible:
			t.crane.position.x = t.aim_x
		t.crane.visible = int(row[1]) == 1
		t.dropped = int(row[3])
		t.count = int(row[4])
		t.height = t.count * BLOCK.y
		t.err = float(row[5])
		t.done = int(row[6]) == 1
		while t.blocks.size() < mini(row[7].size(), MAX_BLOCKS):
			var b := _new_block(t, t.blocks.size())
			b.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
			b.freeze = true
			add_child(b)
			b.position = t.crane.position
			t.blocks.append(b)
		for k in t.blocks.size():
			if k < row[7].size():
				var p: Array = row[7][k]
				t.blocks[k].set_meta("to", Transform3D(Basis(Quaternion(p[3], p[4], p[5], p[6]).normalized()), Vector3(t.x + p[0], p[1], p[2])))


func _tower_done(t: Tower) -> bool:
	return t.dropped >= MAX_BLOCKS and t.wait <= 0.0 and not t.crane.visible and _still(t)


func _net_over() -> bool:
	return range(towers.size()).all(func(i): return _tower_done(towers[i]) if _mine(i) else towers[i].done)


## Kat sayısı; eşitse daha düzgün dizen önde.
func _net_scores() -> Array:
	return towers.map(func(t):
		var n := _blocks_of(t.height)
		return n + 0.5 / (1.0 + t.err) if n > 0 else 0.0)


func _tower_top(t: Tower) -> float:
	return maxf(t.height, 0.0) + 0.1


func _crane_x(t: Tower) -> float:
	var speed := 1.5 + 0.1 * t.dropped
	return t.x + sin(_t * speed + t.phase) * SWING


func _drop(t: Tower) -> void:
	if phase != Phase.PLAY or t.wait > 0.0 or t.dropped >= MAX_BLOCKS or not t.crane.visible:
		return
	var b := _new_block(t, t.dropped)
	add_child(b)
	b.global_position = t.crane.global_position
	t.err += absf(t.crane.global_position.x - t.x)
	t.blocks.append(b)
	t.dropped += 1
	t.crane.visible = false
	t.wait = 1.0
	if t == towers[0]:
		Sfx.play("pop", -6.0, 0.9)
		hud.set_info(Tr.t("BLOK %d/%d") % [t.dropped, MAX_BLOCKS])


func _new_block(t: Tower, k: int) -> RigidBody3D:
	var b := RigidBody3D.new()
	b.mass = 1.0
	var pm := PhysicsMaterial.new()
	pm.friction = 2.0
	pm.bounce = 0.0
	b.physics_material_override = pm
	b.linear_damp = 0.15
	b.angular_damp = 2.5
	b.continuous_cd = false
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = BLOCK
	cs.shape = sh
	b.add_child(cs)
	Plush.add_mesh(b, Plush.box(BLOCK), _block_mat(t, k))
	Plush.add_mesh(b, Plush.box(BLOCK + Vector3(0.05, -0.34, 0.05)), Plush.wool(Color(1.0, 0.82, 0.55), 12.0))
	return b


## Kulenin yüksekliği. Blok sallanırken anlık düşüş sayılmaz; `now` (oyun sonu) beklemeden ölçer.
func _measure(t: Tower, delta := 0.0, now := false) -> void:
	var top := 0.0
	for b in t.blocks:
		if not is_instance_valid(b):
			continue
		var p := b.global_position
		if absf(p.x - t.x) > 2.4 or p.y < 0.1 or absf(p.z) > 1.6:
			continue
		if b.linear_velocity.length() > 0.7:
			continue
		top = maxf(top, p.y + 0.25)
	t.low_t = t.low_t + delta if top < t.height - 0.1 else 0.0
	if now or top >= t.height or t.low_t > 0.8:
		t.height = top
		t.low_t = 0.0
	t.best = maxf(t.best, top)


func _blocks_of(h: float) -> int:
	return int(round(h / BLOCK.y))


func _update_hud() -> void:
	var top := 0
	for i in range(1, towers.size()):
		top = maxi(top, _blocks_of(towers[i].height))
	hud.set_score(_blocks_of(towers[0].height), top)
	for t in towers:
		t.label.text = "%s  %d" % [Tr.t("SEN") if t == towers[0] else t.look.name, _blocks_of(t.height)]


func _max_top() -> float:
	var m := 0.0
	for t in towers:
		m = maxf(m, t.show_h)
	return m


# Kamera kendi kulene yakın durur ve yalnız yumuşak yüksekliği izler
func _camera_target() -> Vector3:
	return Vector3(towers[0].x * 0.6 if not towers.is_empty() else 0.0, -0.4 + _cam_h * 0.5, 0)


func _camera_offset() -> Vector3:
	return Vector3(0, 3.0 + _cam_h * 0.3, 12.5 + _cam_h * 0.8)


func _show_tower(t: Tower, delta: float) -> void:
	t.show_h = move_toward(t.show_h, maxf(t.height, 0.0), delta * 1.6)
	if t == towers[0] and _arrow:
		_arrow.position = Vector3(t.x, t.show_h + CRANE_GAP + 1.5 + sin(phase_time * 4.0) * 0.15, 0)


func _tick(delta: float) -> void:
	spin_decor(delta)
	_show_tower(towers[0], delta)
	if phase != Phase.PLAY:
		return
	_t += delta
	_cam_h = lerpf(_cam_h, _max_top(), minf(1.0, delta * 1.5))
	for i in towers.size():
		var t := towers[i]
		if i > 0:
			_show_tower(t, delta)
		if not _mine(i):
			t.crane.position = Vector3(lerpf(t.crane.position.x, t.aim_x, 1.0 - exp(-delta * 12.0)), t.show_h + CRANE_GAP, 0)
			for b in t.blocks:
				if b.has_meta("to"):
					b.transform = b.transform.interpolate_with(b.get_meta("to"), 1.0 - exp(-delta * 14.0))
			continue
		for b in t.blocks:
			b.freeze = false   # ayrılan oyuncunun kulesi botla sürer
		if t.wait > 0.0:
			t.wait -= delta
			if t.wait <= 0.0 and t.dropped < MAX_BLOCKS:
				t.crane.visible = true
				t.wait = 0.0
		if t.crane.visible:
			t.crane.global_position = Vector3(_crane_x(t), t.show_h + CRANE_GAP, 0)
			# Bot: bloğun kule üstünde olduğu anı kollar
			if t != towers[0] or autopilot:
				var off := absf(_crane_x(t) - t.x)
				var tol := (0.1 + t.skill * 0.55) * Profile.bot(1.5, 1.0, 0.65)
				if off < tol and _rng.randf() < 0.1:
					_drop(t)
	for i in towers.size():
		if _mine(i):
			_measure(towers[i], delta)
	if Engine.get_physics_frames() % 6 == 0:
		_update_hud()
	# Herkes bitti ve bloklar durdu mu?
	if net == null and towers.all(_tower_done):
		_finish()


func _still(t: Tower) -> bool:
	for b in t.blocks:
		if is_instance_valid(b) and b.linear_velocity.length() > 0.2 and b.global_position.y > -1.0:
			return false
	return true


func _finish() -> void:
	if phase == Phase.OVER:
		return
	for t in towers:
		_measure(t, 0.0, true)
	_update_hud()
	var me := _blocks_of(towers[0].height)
	var win := me > 0
	for i in range(1, towers.size()):
		var o := _blocks_of(towers[i].height)
		# Eşit katta daha düzgün (daha az kaydırarak) dizen kazanır
		if o > me or (o == me and towers[i].err < towers[0].err):
			win = false
	var tie := false
	for i in range(1, towers.size()):
		if _blocks_of(towers[i].height) == me:
			tie = true
	var text := Tr.t("KAYBETTİN  (%d kat)") % me
	if win:
		text = Tr.t("%d KAT!  EN DÜZGÜN KULE") % me if tie else Tr.t("%d KAT!") % me
	elif tie and me > 0:
		text = "AYNI KAT: DAHA DÜZGÜN DİZEN KAZANDI"
	end_game(win, text)


func _time_up() -> void:
	_finish()


## Madalya koşulları (minigames.gd INTRO).
func _medal_tier(won: bool) -> int:
	var me := _blocks_of(towers[0].height)
	return Medals.tier([won, me >= 6, me >= 3])


func _crew_looks() -> Array:
	return towers.map(func(t): return t.look)


func _crew_value(i: int) -> String:
	return str(_blocks_of(towers[i].height))


func _crew_out(_i: int) -> bool:
	return false
