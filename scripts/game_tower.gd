extends MiniGame
## YUMAK KULESİ: dev bir yumak sütununun etrafında spiral basamaklar.
## Alttan sıcak kakao yükseliyor! Zıplayarak tırman, tepedeki tacı ilk sen
## kap. Kakaoya düşen elenir.

const COL_R := 4.6
const RING_R := 6.9
const STEPS := 48
const STEP_ANGLE := deg_to_rad(22.0)
const STEP_H := 0.42
const PLAT := 4.2

var fighters: Array[Fighter] = []
var _out: Array = []
var _plats: Array[Vector3] = []
var _bars: Array[Dictionary] = []
var _cocoa: Node3D
var cocoa_y := -6.0
var _ai := {}
var _t := 0.0
var _top_y := 0.0
var _peak := 0   ## oyuncunun çıktığı en yüksek basamak (madalya)


func _init() -> void:
	title = "Yumak Kulesi"
	hint = "Spiral merdivenden tırman, şişlerden ZIPLA! Kakao yükseliyor, tacı kap."
	time_limit = 100.0
	_drops = true


func _build_world() -> void:
	# Merkez sütun: üst üste dev yumaklar
	var pal := [Color(1.0, 0.6, 0.7), Color(0.6, 0.8, 1.0), Color(1.0, 0.85, 0.4), Color(0.65, 0.9, 0.65), Color(0.8, 0.65, 1.0)]
	var top := STEPS * STEP_H + 4.0
	var col := StaticBody3D.new()
	col.collision_layer = Fighter.LAYER_WORLD
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = COL_R
	cyl.height = top + 10.0
	cs.shape = cyl
	cs.position.y = (top + 10.0) / 2.0 - 10.0
	col.add_child(cs)
	add_child(col)
	var y := -8.0
	var k := 0
	while y < top:
		Plush.add_mesh(col, Plush.sphere(COL_R + 0.2), Plush.wool(pal[k % pal.size()], 6.0, 0.4), Vector3(0, y, 0))
		y += COL_R * 1.4
		k += 1
	# Başlangıç zemini (kakaonun üstünde halka)
	var base := StaticBody3D.new()
	base.collision_layer = Fighter.LAYER_WORLD
	var bcs := CollisionShape3D.new()
	var bcyl := CylinderShape3D.new()
	bcyl.radius = RING_R + 5.5
	bcyl.height = 1.0
	bcs.shape = bcyl
	base.add_child(bcs)
	base.position.y = -0.5
	add_child(base)
	Plush.add_mesh(base, Plush.cylinder(RING_R + 5.5, 1.0), Plush.wool(Color(0.55, 0.82, 0.62), 4.0, 0.3, 0.4))
	# Spiral rampa: basamak noktalarını birleştiren eğimli örgü şeritler
	var prev := Vector3(sin(-STEP_ANGLE) * RING_R, 0.0, cos(-STEP_ANGLE) * RING_R)
	for i in STEPS:
		var a := i * STEP_ANGLE
		var p := Vector3(sin(a) * RING_R, 0.35 + i * STEP_H, cos(a) * RING_R)
		_plats.append(p)
		var dir := p - prev
		var bas := Basis.looking_at(dir.normalized(), Vector3.UP)
		var seg := solid(Vector3.ZERO, Vector3(PLAT, 0.4, dir.length() + 0.5), Plush.wool(pal[i % pal.size()].lightened(0.25), 5.0, 0.4))
		seg.global_transform = Transform3D(bas, (prev + p) / 2.0 - bas.y * 0.2)
		# Dış korkuluk (alçak yün rulo); girişte yok
		if i < 3:
			prev = p
			continue
		var mid := (prev + p) / 2.0
		var side := signf(bas.x.dot(Vector3(mid.x, 0, mid.z)))
		var rail := StaticBody3D.new()
		rail.collision_layer = Fighter.LAYER_WORLD
		var rcs := CollisionShape3D.new()
		var rsh := BoxShape3D.new()
		rsh.size = Vector3(0.3, 0.7, dir.length() + 0.5)
		rcs.shape = rsh
		rail.add_child(rcs)
		Plush.add_mesh(rail, Plush.box(rsh.size), Plush.wool(pal[(i + 2) % pal.size()], 10.0, 0.4))
		seg.add_child(rail)
		rail.position = Vector3(side * (PLAT / 2.0 - 0.15), 0.55, 0)
		prev = p
		if i % 12 == 9:
			_bars.append({"center": p, "speed": 2.2 if i % 24 == 9 else -2.6})
	# Tepe platformu
	var last := Vector3(sin(STEPS * STEP_ANGLE) * RING_R, 0.35 + STEPS * STEP_H, cos(STEPS * STEP_ANGLE) * RING_R)
	solid(last - Vector3.UP * 0.2, Vector3(4.5, 0.4, 4.5), Plush.wool(Color(1, 0.85, 0.4), 6.0, 0.4))
	_plats.append(last)
	_top_y = _plats[STEPS - 1].y
	# Tepedeki taç
	var crown := Node3D.new()
	crown.name = "Crown"
	add_child(crown)
	crown.position = _plats[STEPS] + Vector3.UP * 1.6
	var gold := Plush.flat(Color(1, 0.8, 0.2), 0.3)
	gold.metallic = 0.6
	Plush.add_mesh(crown, Plush.cylinder(0.6, 0.5), gold)
	for j in 5:
		var aa := j * TAU / 5.0
		Plush.add_mesh(crown, Plush.cone(0.16, 0.5), gold, Vector3(sin(aa) * 0.5, 0.45, cos(aa) * 0.5))
	crown.set_meta("spin", 1.5)
	# Dönen şiş görselleri
	for b in _bars:
		var hub := Node3D.new()
		add_child(hub)
		hub.position = b.center
		var steel := Plush.flat(Color(0.82, 0.84, 0.9), 0.3)
		steel.metallic = 0.6
		Plush.add_mesh(hub, Plush.cylinder(0.22, 3.4), steel, Vector3(0, 0.55, 0), Vector3(0, 0, PI / 2))
		Plush.add_mesh(hub, Plush.sphere(0.35), Plush.wool(Color(1, 0.45, 0.5), 12.0), Vector3(1.6, 0.55, 0))
		Plush.add_mesh(hub, Plush.sphere(0.35), Plush.wool(Color(1, 0.45, 0.5), 12.0), Vector3(-1.6, 0.55, 0))
		b["node"] = hub
	# Kakao gölü
	_cocoa = Node3D.new()
	add_child(_cocoa)
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.48, 0.28, 0.18)
	cm.roughness = 0.25
	Plush.add_mesh(_cocoa, Plush.cylinder(60.0, 0.4), cm)
	var foam := Plush.wool(Color(1.0, 0.82, 0.55), 6.0, 0.5)
	for j in 18:
		Plush.add_mesh(_cocoa, Plush.sphere(_rng.randf_range(0.6, 1.4)), foam,
			Vector3(_rng.randf_range(-25, 25), 0.2, _rng.randf_range(-25, 25)))
	_cocoa.position.y = cocoa_y
	clouds(20, 60.0, 30.0)


func _start() -> void:
	var looks := other_looks(4)
	for i in crowd(4):
		var a := seat(i) * TAU / 4.0 + 0.6
		var p := Vector3(sin(a) * (RING_R + 3.6), 0, cos(a) * (RING_R + 3.6))
		var f := spawn_fighter(looks[i], p, -p)
		fighters.append(f)
		_ai[f] = {"skill": [1.0, 0.9, 0.82, 0.75][i], "cd": 0.0}
	hud.set_action("")
	hud.set_sides("SEN", "EN İYİ")
	_update_hud()


func _on_jump() -> void:
	fighters[0].jump_requested = true


func _emote(e: String) -> void:
	fighters[0].show_emote(e)


func _camera_target() -> Vector3:
	var p := fighters[0]
	if is_instance_valid(p) and not _out.has(p):
		return p.center()
	return Vector3(0, cocoa_y + 6, 0)


func _camera_offset() -> Vector3:
	var c := _camera_target()
	var out := Vector3(c.x, 0, c.z)
	if out.length() < 0.5:
		out = Vector3(0, 0, 1)
	return out.normalized() * 9.5 + Vector3.UP * 4.0


func _height_step(f: Fighter) -> int:
	return clampi(int((f.center().y - Fighter.STAND_HEIGHT - 0.6) / STEP_H), 0, STEPS)


func _update_hud() -> void:
	var p := fighters[0]
	var my := _height_step(p) if not _out.has(p) else 0
	var best := 0
	for f in fighters:
		if f != p and not _out.has(f):
			best = maxi(best, _height_step(f))
	hud.set_score(my, best)
	hud.set_info(Tr.t("HEDEF %d. BASAMAK  ·  KALAN %d") % [STEPS, fighters.size() - _out.size()])


func _tick(delta: float) -> void:
	spin_decor(delta)
	_t += delta
	for b in _bars:
		b.node.rotation.y = _t * b.speed
	if phase != Phase.PLAY:
		for f in fighters:
			if is_instance_valid(f):
				f.move_input = Vector3.ZERO
		return
	# Kakao yükselir (önce yavaş, sonra hızlanır)
	cocoa_y += delta * (0.2 + _t * 0.0045)
	_cocoa.position.y = cocoa_y
	for i in fighters.size():
		var f := fighters[i]
		if _out.has(f):
			continue
		if f.puppet:
			pass   # başka telefon oynatıyor
		elif f == fighters[0] and not autopilot:
			f.move_input = player_move()
		else:
			_run_ai(f, delta)
		if not f.puppet:
			_bar_check(f)
		if i == 0:
			_peak = maxi(_peak, _height_step(f))
		var c := f.center()
		if not is_boss():
			continue
		if c.y < cocoa_y + 0.3:
			_out.append(f)
			burst(c, Color(0.48, 0.28, 0.18), 30, 6.0)
			hud.toast("Kakaoya düştün!" if i == 0 else Tr.t("%s kakaoya düştü!") % f.look.name)
			if i == 0:
				spectate("KAKAOYA DÜŞTÜN!")
			else:
				f.queue_free.call_deferred()
			if fighters.size() - _out.size() <= 1:
				var won := not _out.has(fighters[0])
				end_game(won, "SON AYAKTA KALAN!" if won else "KAKAOYA DÜŞTÜN!")
				return
			continue
		if c.distance_to(_plats[STEPS] + Vector3.UP * Fighter.STAND_HEIGHT) < 2.4:
			burst(c + Vector3.UP, Color(1, 0.85, 0.3), 50, 8.0)
			_crowned = i
			end_game(i == 0, "TACI KAPTIN!" if i == 0 else Tr.t("%s TACI KAPTI") % Tr.up(f.look.name))
			return
	_update_hud()


var _crowned := -1   ## tacı kapan (yerel sıra)


func _net_world() -> Variant:
	return [_t, cocoa_y]


func _net_apply(w: Variant) -> void:
	var d := float(w[0]) - _t
	_t += d if absf(d) > 1.0 else d * 0.2
	cocoa_y = float(w[1])


func _net_over() -> bool:
	return _crowned >= 0 or super()


func _net_scores() -> Array:
	var s := super()
	for i in s.size():
		if not _out.has(fighters[i]):
			s[i] += _height_step(fighters[i]) + (1000.0 if i == _crowned else 0.0)
	return s


func _bar_check(f: Fighter) -> void:
	if f.stun > 0.3:
		return
	var c := f.center()
	for b in _bars:
		var local: Vector3 = c - b.center
		if absf(local.y - Fighter.STAND_HEIGHT) > 1.0 or Vector2(local.x, local.z).length() > 1.9:
			continue
		var ang: float = _t * b.speed
		var along := Vector3(cos(ang), 0, -sin(ang))
		var perp := local - along * local.dot(along)
		perp.y = 0
		if perp.length() < 0.7:
			knock(f, Vector3(c.x, 0, c.z).normalized() + Vector3(0, b.speed, 0).cross(local).normalized(), 22.0)


func _run_ai(f: Fighter, delta: float) -> void:
	f.pace = Profile.bot(0.86, 1.0, 1.07)
	var st: Dictionary = _ai[f]
	st.cd = maxf(0.0, st.cd - delta)
	var c := f.center()
	var feet := c.y - Fighter.STAND_HEIGHT
	var cur := -1
	var bd := INF
	for i in _plats.size():
		var d := (_plats[i] - Vector3(c.x, feet, c.z)).length()
		if d < bd:
			bd = d
			cur = i
	var mv: Vector3
	if feet > 0.6:
		st.entered = false
	if bd > 2.6 and feet < 0.6:
		# Yerde: halkanın dışından ilk basamağa dolaş
		var entry := Vector3(sin(-2.5 * STEP_ANGLE) * RING_R, 0, cos(-2.5 * STEP_ANGLE) * RING_R)
		var nxt: Vector3 = entry
		if st.get("entered", false) or Vector2(c.x - entry.x, c.z - entry.z).length() < 1.2:
			st.entered = true
			nxt = _plats[0]
		var my_a := atan2(c.x, c.z)
		var diff := wrapf(atan2(nxt.x, nxt.z) - my_a, -PI, PI)
		var r := Vector2(c.x, c.z).length()
		if absf(diff) < 0.5 or st.get("entered", false):
			mv = nxt - c
		else:
			mv = Vector3(cos(my_a), 0, -sin(my_a)) * signf(diff) + Vector3(sin(my_a), 0, cos(my_a)) * (10.0 - r) * 0.5
	else:
		var nxt: Vector3 = _plats[mini(cur + 2, STEPS)]
		mv = nxt - c
		# merkezden ~RING_R uzaklıkta kal
		var r := Vector2(c.x, c.z).length()
		mv += Vector3(c.x, 0, c.z).normalized() * (RING_R - r) * 0.6
	mv.y = 0
	f.move_input = mv.normalized()
	# Şiş yaklaşınca zıpla
	if f.grounded and st.cd <= 0.0:
		for b in _bars:
			var local: Vector3 = c - b.center
			if absf(local.y - Fighter.STAND_HEIGHT) < 1.0 and Vector2(local.x, local.z).length() < 3.2:
				var ang: float = _t * b.speed + 0.3 * signf(b.speed)
				var along := Vector3(cos(ang), 0, -sin(ang))
				var perp := local - along * local.dot(along)
				perp.y = 0
				if perp.length() < 1.0 and _rng.randf() < st.skill * Profile.bot(0.6, 1.0, 1.0):
					f.jump_requested = true
					st.cd = 0.8


func _time_up() -> void:
	var p := fighters[0]
	var my := _height_step(p)
	var win := true
	for f in fighters:
		if f != p and not _out.has(f) and _height_step(f) > my:
			win = false
	end_game(win and not _out.has(p), "EN YÜKSEKTEKİ SENSİN!" if win else "SÜRE BİTTİ")


## Madalya koşulları (minigames.gd INTRO).
func _medal_tier(won: bool) -> int:
	var ahead := fighters.filter(func(f): return f != fighters[0] and not _out.has(f) and _height_step(f) > _height_step(fighters[0])) if not _out.has(fighters[0]) else []
	return Medals.tier([won, ahead.size() <= 1 and not _out.has(fighters[0]), _peak >= STEPS / 2])


func _crew_value(i: int) -> String:
	return "" if _crew_out(i) else str(_height_step(fighters[i]))
