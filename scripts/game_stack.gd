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
	var err := 0.0   ## bırakışlardaki toplam kayma (eşit katta beraberlik bozucu)

var towers: Array[Tower] = []
var _t := 0.0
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
	for i in 4:
		var t := Tower.new()
		t.x = (i - 1.5) * SPACING
		t.look = looks[i]
		t.skill = skills[i]
		t.phase = _rng.randf() * TAU
		t.color_i = i
		_build_pedestal(t)
		towers.append(t)
	hud.set_action("BIRAK", "stack")
	hud.set_sides("SEN", "EN İYİ")
	hud.set_jump_visible(false)
	_update_hud()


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
	t.label = floor_label("", Vector3(t.x, -1.6, 1.0), Color.WHITE, 44)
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


func _tower_top(t: Tower) -> float:
	return maxf(t.height, 0.0) + 0.1


func _crane_x(t: Tower) -> float:
	var speed := 1.5 + 0.1 * t.dropped
	return t.x + sin(_t * speed + t.phase) * SWING


func _drop(t: Tower) -> void:
	if phase != Phase.PLAY or t.wait > 0.0 or t.dropped >= MAX_BLOCKS or not t.crane.visible:
		return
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
	Plush.add_mesh(b, Plush.box(BLOCK), _block_mat(t, t.dropped))
	Plush.add_mesh(b, Plush.box(BLOCK + Vector3(0.05, -0.34, 0.05)), Plush.wool(Color(1.0, 0.82, 0.55), 12.0))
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


func _measure(t: Tower) -> void:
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
	t.height = top
	t.best = maxf(t.best, top)


func _blocks_of(h: float) -> int:
	return int(round(h / BLOCK.y))


func _update_hud() -> void:
	var top := 0
	for i in range(1, 4):
		top = maxi(top, _blocks_of(towers[i].height))
	hud.set_score(_blocks_of(towers[0].height), top)
	for t in towers:
		t.label.text = "%s  %d" % [Tr.t("SEN") if t == towers[0] else t.look.name, _blocks_of(t.height)]


func _max_top() -> float:
	var m := 0.0
	for t in towers:
		m = maxf(m, t.height)
	return m


func _camera_target() -> Vector3:
	return Vector3(0, -1.0 + _max_top() * 0.5, 0)


func _camera_offset() -> Vector3:
	return Vector3(0, 3.0 + _max_top() * 0.3, 12.5 + _max_top() * 0.8)


func _tick(delta: float) -> void:
	spin_decor(delta)
	if phase != Phase.PLAY:
		return
	_t += delta
	for t in towers:
		if t.wait > 0.0:
			t.wait -= delta
			if t.wait <= 0.0 and t.dropped < MAX_BLOCKS:
				t.crane.visible = true
				t.wait = 0.0
		if t.crane.visible:
			t.crane.global_position = Vector3(_crane_x(t), maxf(t.height, 0.0) + CRANE_GAP, 0)
			# Bot: bloğun kule üstünde olduğu anı kollar
			if t != towers[0] or autopilot:
				var off := absf(_crane_x(t) - t.x)
				var tol := (0.1 + t.skill * 0.55) * Profile.bot(1.5, 1.0, 0.65)
				if off < tol and _rng.randf() < 0.1:
					_drop(t)
	if int(_t * 10.0) % 2 == 0:
		for t in towers:
			_measure(t)
		_update_hud()
	# Herkes bitti ve bloklar durdu mu?
	var all_done := true
	for t in towers:
		if t.dropped < MAX_BLOCKS or t.wait > 0.0 or t.crane.visible:
			all_done = false
	if all_done and _all_still():
		for t in towers:
			_measure(t)
		_finish()


func _all_still() -> bool:
	for t in towers:
		for b in t.blocks:
			if is_instance_valid(b) and b.linear_velocity.length() > 0.2 and b.global_position.y > -1.0:
				return false
	return true


func _finish() -> void:
	if phase == Phase.OVER:
		return
	for t in towers:
		_measure(t)
	_update_hud()
	var me := _blocks_of(towers[0].height)
	var win := me > 0
	for i in range(1, 4):
		var o := _blocks_of(towers[i].height)
		# Eşit katta daha düzgün (daha az kaydırarak) dizen kazanır
		if o > me or (o == me and towers[i].err < towers[0].err):
			win = false
	var tie := false
	for i in range(1, 4):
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
