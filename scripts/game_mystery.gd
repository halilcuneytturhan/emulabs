extends MiniGame
## MAKASÇI KİM?: Oyuncak evinde 6 peluş. İçlerinden biri gizli makasçı;
## kimse görmüyorken birini sessizce söker. İpucu: makasçı birini söktükten
## sonra bir süre arkasında ip izi bırakır. Yanına gidip SUÇLA: doğruysa
## kazanırsın, 2 yanlışta kaybedersin. Makasçı seni de sökebilir!

const HALF_X := 18.0
const HALF_Z := 14.0
const CUT_RANGE := 1.9
const ACCUSE_RANGE := 2.6

var fighters: Array[Fighter] = []
var killer: Fighter
var guesses := 2
var _ai := {}
var _kill_cd := 10.0
var _trail_t := 0.0
var _trail_tick := 0.0
var _trail_col := Color.WHITE   ## sökülenin ipi: rengi makasçıyı ele vermez, izi sürmek gerekir
var _spots: Array = []


func _init() -> void:
	title = "Makasçı Kim?"
	hint = "Aranızda gizli bir makasçı var! İp izini takip et, yanına git, SUÇLA."
	time_limit = 120.0


func _build_world() -> void:
	# Halı zemin
	var rug := [Color(0.95, 0.7, 0.35), Color(0.45, 0.65, 1.0), Color(1.0, 0.55, 0.65), Color(0.5, 0.82, 0.5)]
	solid(Vector3(0, -0.5, 0), Vector3(HALF_X * 2 + 2, 1, HALF_Z * 2 + 2), Plush.wool(Color(0.85, 0.7, 0.55), 3.0, 0.1, 0.3))
	var i := 0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Fighter.step_on(Plush.add_mesh(self, Plush.box(Vector3(HALF_X - 2, 0.05, HALF_Z - 2)), Plush.wool(rug[i], 4.0, 0.3, 0.4),
				Vector3(sx * HALF_X / 2.0, 0.03, sz * HALF_Z / 2.0)))
			_spots.append(Vector3(sx * HALF_X / 2.0, 0, sz * HALF_Z / 2.0))
			i += 1
	# Dış duvarlar (alçak, kamera görsün diye)
	var wall := Plush.wool(Color(0.9, 0.55, 0.35), 5.0, 0.3)
	for s in [-1.0, 1.0]:
		solid(Vector3(0, 1.2, s * (HALF_Z + 0.5)), Vector3(HALF_X * 2 + 2, 2.4, 1), wall)
		solid(Vector3(s * (HALF_X + 0.5), 1.2, 0), Vector3(1, 2.4, HALF_Z * 2 + 2), wall)
	fence_rect(HALF_X - 0.25, HALF_Z - 0.25)
	# Odaları ayıran iç duvarlar (kapı boşluklu); üstünden atlanamaz
	var inner := Plush.wool(Color(0.68, 0.5, 0.9), 6.0, 0.3)
	for s in [-1.0, 1.0]:
		solid(Vector3(0, 1.0, s * (HALF_Z / 2.0 + 2.5)), Vector3(0.8, 2.0, HALF_Z - 5.0), inner)
		solid(Vector3(s * (HALF_X / 2.0 + 2.5), 1.0, 0), Vector3(HALF_X - 5.0, 2.0, 0.8), inner)
		fence(Vector3(0, 6, s * (HALF_Z / 2.0 + 2.5)), Vector3(1.2, 16, HALF_Z - 5.0))
		fence(Vector3(s * (HALF_X / 2.0 + 2.5), 6, 0), Vector3(HALF_X - 5.0, 16, 1.2))
	# Mobilyalar: yatak, masa, oyuncak sandığı, kitaplık
	var furn := [
		[Vector3(-13, 0.6, -10), Vector3(4, 1.2, 2.6), Color(0.6, 0.75, 1.0)],
		[Vector3(13, 0.5, -9), Vector3(3, 1.0, 3), Color(0.85, 0.62, 0.38)],
		[Vector3(-12, 0.7, 9), Vector3(2.4, 1.4, 2.4), Color(1.0, 0.6, 0.6)],
		[Vector3(12, 1.0, 10.5), Vector3(5, 2.0, 1.2), Color(0.7, 0.55, 0.9)],
		[Vector3(-5, 0.5, -4), Vector3(1.6, 1.0, 1.6), Color(1.0, 0.85, 0.35)],
		[Vector3(6, 0.5, 5), Vector3(1.6, 1.0, 1.6), Color(0.6, 0.9, 0.6)],
	]
	for f in furn:
		solid(f[0], f[1], Plush.wool(f[2], 6.0, 0.4))
	# Tavanda dönen oyuncak tavan pervanesi (dekor)
	var fan := Node3D.new()
	add_child(fan)
	fan.position = Vector3(0, 6.5, 0)
	for k in 4:
		var blade := Node3D.new()
		blade.rotation.y = k * PI / 2.0
		fan.add_child(blade)
		Plush.add_mesh(blade, Plush.box(Vector3(0.6, 0.12, 5.0)), Plush.wool(Color(1, 0.8, 0.5), 6.0), Vector3(0, 0, 2.6))
	Plush.add_mesh(fan, Plush.sphere(0.6), Plush.wool(Color(1, 0.6, 0.6), 6.0))
	fan.set_meta("spin", 1.5)


func _start() -> void:
	# Ortak maçta makasçı oyuncular değil, aralarındaki oyuncak peluşlardan biridir
	var looks := other_looks(maxi(6, crowd(1) + 4) if net else 6)
	var starts := [Vector3(0, 0, 3), Vector3(-9, 0, -7), Vector3(9, 0, -7), Vector3(-9, 0, 7), Vector3(9, 0, 7), Vector3(3, 0, -3),
		Vector3(-3, 0, 3), Vector3(0, 0, -6)]
	for i in looks.size():
		var f := spawn_fighter(looks[i], starts[seat(i)], Vector3(0, 0, -1))
		fighters.append(f)
		name_tag(f)
		_ai[f] = {"goal": _random_point(), "think": 0.0, "target": null}
	killer = fighters[net.roster.size() + net.seed % (fighters.size() - net.roster.size())] if net else fighters[1 + _rng.randi() % 5]
	hud.set_action("SUÇLA", "swords")
	_update_hud()


func _random_point() -> Vector3:
	var s: Vector3 = _spots[_rng.randi() % _spots.size()]
	return s + Vector3(_rng.randf_range(-5, 5), 0, _rng.randf_range(-4, 4))


func _alive() -> Array:
	var a: Array = []
	for f in fighters:
		if f.alive:
			a.append(f)
	return a


func _update_hud() -> void:
	var suspects := _alive().size() - 1
	hud.set_stats("HAK", str(guesses), "ŞÜPHELİ", str(suspects))


var _solver := -1        ## makasçıyı ilk bulan (yerel sıra)
var _failed := {}        ## hakkı biten oyuncular (yerel sıra)


func _net_event(r: int, ev: String, d: Dictionary) -> void:
	var i := net.local(r)
	match ev:
		"solve":
			if _solver < 0:
				_solver = i
		"fail":
			_failed[i] = true
		"cut":
			var v := net.local(int(d.get("r", -1)))
			if r == net.boss and v >= 0 and v < fighters.size() and fighters[v].alive:
				_cut(killer, fighters[v])


func _net_world() -> Variant:
	return seat(_solver) if _solver >= 0 else -1


func _net_apply(w: Variant) -> void:
	_solver = net.local(int(w)) if int(w) >= 0 else -1


func _net_over() -> bool:
	var can_play := range(net.roster.size()).any(func(i): return _human(i) and fighters[i].alive and not _failed.has(i))
	return _solver >= 0 or not can_play or _alive().size() <= 2


func _net_scores() -> Array:
	return range(net.roster.size()).map(func(i): return 1.0 if i == _solver else 0.0)


func _net_rank(_rank: int) -> void:
	_reveal()


func _on_jump() -> void:
	fighters[0].jump_requested = true


func _emote(e: String) -> void:
	fighters[0].show_emote(e)


func _on_action() -> void:
	var me := fighters[0]
	if not me.alive or guesses <= 0:
		return
	var best: Fighter = null
	for f in fighters:
		if f != me and f.alive and f.center().distance_to(me.center()) < ACCUSE_RANGE and _sees(me, f):
			if best == null or f.center().distance_to(me.center()) < best.center().distance_to(me.center()):
				best = f
	if best == null:
		hud.toast("Suçlamak için birinin yanına git!")
		return
	if best == killer:
		best.show_emote("agla")
		burst(best.center(), Color(1, 0.85, 0.3), 40, 8.0)
		if net:
			net.say("solve")
			if _solver < 0:
				_solver = 0
		end_game(true, "MAKASÇI YAKALANDI!")
		return
	guesses -= 1
	best.show_emote("kizgin")
	_update_hud()
	if guesses <= 0 and net:
		_failed[0] = true
		net.say("fail")
		hud.set_action("")
		hud.toast("Hakkın bitti! Maçı izliyorsun")
	elif guesses <= 0:
		end_game(false, Tr.t("MAKASÇI %s'Dİ!") % Tr.up(killer.look.name))
		_reveal()
	else:
		hud.toast(Tr.t("Yanlış! %s masumdu. 1 hakkın kaldı") % best.look.name)


## İkisinin arasında duvar yok mu?
func _sees(a: Fighter, b: Fighter) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a.center(), b.center(), Fighter.LAYER_WORLD)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _reveal() -> void:
	if killer.alive:
		killer.show_emote("havali")
		var l := name_tag(killer, Color(1, 0.35, 0.35))
		l.text = "✂ " + killer.look.name if UI.font().has_char(0x2702) else Tr.t("MAKASÇI") + " " + killer.look.name
		l.position.y = 2.0


func _camera_target() -> Vector3:
	if fighters[0].alive:
		return fighters[0].center()
	var a := _alive()
	return a[0].center() if not a.is_empty() else fighters[0].center()


func _camera_offset() -> Vector3:
	return Vector3(0, 11, 9)


func _tick(delta: float) -> void:
	spin_decor(delta)
	if phase != Phase.PLAY:
		for f in fighters:
			f.move_input = Vector3.ZERO
		return
	_kill_cd -= delta
	for i in fighters.size():
		var f := fighters[i]
		if not f.alive or f.puppet:
			continue
		if i == 0 and not autopilot:
			f.move_input = player_move()
		elif f == killer:
			_run_killer(f, delta)
		elif i == 0:
			_wander(f, delta)
			_auto_accuse(delta)
		else:
			_wander(f, delta)
	# İp izi (ipucu)
	if _trail_t > 0.0:
		_trail_t -= delta
		_trail_tick -= delta
		if _trail_tick <= 0.0 and killer.alive:
			_trail_tick = 0.25
			_thread_bit(killer.center() - Vector3.UP * 1.2, _trail_col)


func _wander(f: Fighter, delta: float) -> void:
	var st: Dictionary = _ai[f]
	st.think -= delta
	var to: Vector3 = st.goal - f.center()
	to.y = 0
	if to.length() < 1.0 or st.think <= 0.0:
		st.goal = _random_point()
		st.think = _rng.randf_range(4.0, 9.0)
	f.move_input = to.normalized() * (0.75 if to.length() > 1.0 else 0.0)
	if _rng.randf() < 0.003:
		f.jump_requested = true


## Gizli makasçı: tek başına kalmış birini kollar, kimse görmezken söker.
func _run_killer(f: Fighter, delta: float) -> void:
	var st: Dictionary = _ai[f]
	var victim: Fighter = st.target
	if _kill_cd <= 0.0 and (victim == null or not victim.alive):
		victim = _pick_victim(f)
		st.target = victim
	if victim != null and victim.alive and _kill_cd <= 0.0:
		var to := victim.center() - f.center()
		to.y = 0
		f.move_input = to.normalized()
		if to.length() < CUT_RANGE and _sees(f, victim):
			if _isolated(victim, f):
				_cut(f, victim)
			st.target = null
		elif not _isolated(victim, f):
			st.target = null   # tanık çıktı, vazgeç
			_kill_cd = 2.0
		return
	_wander(f, delta)


## Yalnız kalanlardan biri; gerçek oyuncunun payı daha azdır.
func _pick_victim(k: Fighter) -> Fighter:
	var best: Fighter = null
	var sum := 0.0
	for i in fighters.size():
		var v := fighters[i]
		if v == k or not v.alive or not _isolated(v, k) or v.center().distance_to(k.center()) >= 14.0:
			continue
		var w := 0.4 if _human(i) else 1.0
		sum += w
		if _rng.randf() * sum < w:
			best = v
	return best


## Kurbanın yakınında (7 m) makasçı dışında kimse yoksa yalnızdır.
func _isolated(v: Fighter, k: Fighter) -> bool:
	for o in fighters:
		if o != v and o != k and o.alive and o.center().distance_to(v.center()) < 7.0:
			return false
	return true


func _cut(k: Fighter, v: Fighter) -> void:
	var at := v.center()
	Sfx.play("pop", -4.0, 0.8)
	v.pop()
	burst(at, v.look.color, 50, 7.0)
	burst(at, Color(0.98, 0.97, 0.94), 30, 5.0)
	# Yerde kalan yün yığını
	var pile := Node3D.new()
	add_child(pile)
	pile.position = Vector3(at.x, 0.15, at.z)
	for j in 6:
		Plush.add_mesh(pile, Plush.sphere(_rng.randf_range(0.25, 0.45)), Plush.wool(v.look.color, 14.0),
			Vector3(_rng.randf_range(-0.6, 0.6), 0, _rng.randf_range(-0.6, 0.6)))
	_kill_cd = _rng.randf_range(12.0, 18.0) * Profile.bot(1.35, 1.0, 0.75)
	_trail_t = 6.0
	_trail_col = v.look.color
	_update_hud()
	if net:
		if is_boss():
			net.say("cut", {"r": seat(fighters.find(v))})
		if v == fighters[0]:
			shake(0.8)
			hud.set_action("")
			hud.toast("Söküldün! Maçı izliyorsun")
			return
	if v == fighters[0]:
		shake(0.8)
		hud.set_action("")
		if _alive().size() <= 2:
			end_game(false, "SÖKÜLDÜN!")
			_reveal()
		else:
			spectate("SÖKÜLDÜN!")
		return
	var d := v.center().distance_to(fighters[0].center())
	hud.toast(Tr.t("%s söküldü! %s") % [v.look.name, Tr.t("Çıt sesi yakından geldi!") if d < 12.0 else Tr.t("İp izini ara!")])
	if _alive().size() <= 2:
		end_game(false, "MAKASÇI KAZANDI")
		if phase == Phase.OVER:
			_reveal()


func _thread_bit(at: Vector3, col: Color) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Lod.of(Plush.capsule(0.06, 0.5))
	m.material_override = Plush.wool(col, 30.0)
	add_child(m)
	m.position = Vector3(at.x, 0.1, at.z)
	m.rotation = Vector3(PI / 2, _rng.randf() * TAU, 0)
	var tw := m.create_tween()
	tw.tween_interval(6.0)
	tw.tween_property(m, "scale", Vector3.ONE * 0.01, 1.0)
	tw.tween_callback(m.queue_free)


func _time_up() -> void:
	end_game(false, "SÜRE BİTTİ")
	_reveal()


## Madalya koşulları (minigames.gd INTRO).
func _medal_tier(won: bool) -> int:
	return Medals.tier([won and guesses == 2, won, fighters[0].alive and guesses > 0])


## Yalnız otomatik oynarken (ölçüm/ekran görüntüsü): oyuncu ipucu izinin
## sonuna en yakın kişiyi arada bir suçlar.
var _auto_t := 14.0
func _auto_accuse(delta: float) -> void:
	_auto_t -= delta
	if _auto_t > 0.0:
		return
	_auto_t = 12.0
	var me := fighters[0]
	var best: Fighter = null
	for f in fighters:
		if f != me and f.alive and (best == null or (f == killer and _rng.randf() < 0.22)):
			best = f
	if best:
		me.torso.global_position = best.center() + Vector3(1.2, 0, 0)
		me.torso.linear_velocity = Vector3.ZERO
		_on_action()

