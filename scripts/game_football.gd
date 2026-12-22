extends MiniGame
## YUMAK FUTBOLU: 2'ye 2. Dev yün yumağını rakip kaleye sok.
## Yumak yakınındayken ŞUT ile vur. Süre sonunda çok gol atan kazanır.

const HALF_L := 22.0  ## saha yarı uzunluğu (x)
const HALF_W := 13.0  ## saha yarı genişliği (z)
const GOAL_W := 6.5   ## kale yarı genişliği (geniş: gol atmak kolay)
const LAYER_BALL := 8
const NEAR_H := 0.7   ## kameraya yakın duvarların görünen boyu
const KICK_RANGE := 1.95  ## gövde ile yumak merkezi arası; değme mesafesi 1.45 (eskiden 2.6: uzaktan vuruyordu)

var fighters: Array[Fighter] = []   ## 0 = sen, 1 = takım arkadaşın, 2-3 rakip
var ball: RigidBody3D
var score := [0, 0]
var _kick_cd := {}
var _trail_t := 0.0
var _want_kick := 0.0     ## ŞUT biraz erken basıldıysa yumağa yetişince vurur
var _ai := {}
var _reset_t := -1.0
var _hold := 0.0


func _init() -> void:
	title = "Yumak Futbolu"
	hint = "Yumağı sür, ŞUT'a bas! Sağdaki geniş kaleye gol at."
	time_limit = 90.0


func _team(f: Fighter) -> int:
	return 0 if fighters.find(f) < crowd(4) / 2 else 1


## Takımın saldırdığı kale (x yönü): takım 0 sağa (+x) atar.
func _goal_x(team: int) -> float:
	return HALF_L if team == 0 else -HALF_L


func _build_world() -> void:
	var ground := StaticBody3D.new()
	ground.collision_layer = Fighter.LAYER_WORLD
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(120, 1, 120)
	cs.shape = bs
	cs.position.y = -0.5
	ground.add_child(cs)
	add_child(ground)
	Plush.add_mesh(ground, Plush.box(Vector3(120, 1, 120)), Plush.wool(Color(0.45, 0.72, 0.4), 2.0, 0.05, 0.3), Vector3(0, -0.5, 0))
	# Çizgili saha
	for i in 8:
		var c := Color(0.36, 0.74, 0.38) if i % 2 == 0 else Color(0.3, 0.66, 0.33)
		Fighter.step_on(Plush.add_mesh(self, Plush.box(Vector3(HALF_L * 2.0 / 8.0, 0.04, HALF_W * 2.0)), Plush.wool(c, 3.0, 0.1, 0.35),
			Vector3(-HALF_L + HALF_L * 2.0 / 8.0 * (i + 0.5), 0.02, 0)))
	var line := Plush.flat(Color(1, 1, 1), 0.9)
	Fighter.step_on(Plush.add_mesh(self, Plush.box(Vector3(0.18, 0.05, HALF_W * 2.0)), line, Vector3(0, 0.03, 0)))
	var circ := TorusMesh.new()
	circ.inner_radius = 3.9
	circ.outer_radius = 4.1
	circ.rings = 48
	Fighter.step_on(Plush.add_mesh(self, circ, line, Vector3(0, 0.03, 0)))
	for sx in [-1.0, 1.0]:
		Fighter.step_on(Plush.add_mesh(self, Plush.box(Vector3(5.0, 0.05, 0.18)), line, Vector3(sx * (HALF_L - 2.5), 0.03, -GOAL_W - 2)))
		Fighter.step_on(Plush.add_mesh(self, Plush.box(Vector3(5.0, 0.05, 0.18)), line, Vector3(sx * (HALF_L - 2.5), 0.03, GOAL_W + 2)))
		Fighter.step_on(Plush.add_mesh(self, Plush.box(Vector3(0.18, 0.05, GOAL_W * 2 + 4)), line, Vector3(sx * (HALF_L - 5.0), 0.03, 0)))
	# Şişme kenar duvarları (kale ağızları açık)
	var wall_mat := Plush.wool(Color(1.0, 0.62, 0.72), 6.0, 0.4)
	_wall(Vector3(0, 2, -HALF_W - 0.6), Vector3(HALF_L * 2 + 2.4, 4, 1.2), wall_mat)
	_wall(Vector3(0, 2, HALF_W + 0.6), Vector3(HALF_L * 2 + 2.4, 4, 1.2), wall_mat, NEAR_H)
	for sx in [-1.0, 1.0]:
		var seg := (HALF_W - GOAL_W)
		_wall(Vector3(sx * (HALF_L + 0.6), 1, -(GOAL_W + seg / 2.0)), Vector3(1.2, 2, seg), wall_mat)
		_wall(Vector3(sx * (HALF_L + 0.6), 1, GOAL_W + seg / 2.0), Vector3(1.2, 2, seg), wall_mat)
		# Kale: arka duvar + direkler + örgü file
		var team_col := Color(0.35, 0.55, 0.95) if sx < 0 else Color(0.95, 0.35, 0.35)   # mavi: senin kalen
		_wall(Vector3(sx * (HALF_L + 3.6), 1.5, 0), Vector3(0.6, 3, GOAL_W * 2 + 1), Plush.wool(team_col.lightened(0.3), 10.0, 0.5))
		_wall(Vector3(sx * (HALF_L + 2.0), 1.5, -GOAL_W - 0.3), Vector3(3.6, 3, 0.4), Plush.wool(team_col.lightened(0.3), 10.0))
		_wall(Vector3(sx * (HALF_L + 2.0), 1.5, GOAL_W + 0.3), Vector3(3.6, 3, 0.4), Plush.wool(team_col.lightened(0.3), 10.0), NEAR_H)
		var roof := Plush.flat(Color(team_col.lightened(0.3), 0.22))   # saydam tavan: kaleye giren görünsün
		roof.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var post := Plush.wool(Color(1.0, 0.85, 0.4), 10.0)
		for sz in [-1.0, 1.0]:
			Plush.add_mesh(self, Plush.cylinder(0.25, 3.4), post, Vector3(sx * HALF_L, 1.7, sz * GOAL_W))
		Plush.add_mesh(self, Plush.cylinder(0.25, GOAL_W * 2), post, Vector3(sx * HALF_L, 3.4, 0), Vector3(PI / 2, 0, 0))
		Plush.add_mesh(self, Plush.box(Vector3(3.2, 0.2, GOAL_W * 2)), roof, Vector3(sx * (HALF_L + 1.8), 3.3, 0))
	# Karakter sahadan çıkamaz; kale ağzı açık, kale tavanının üstü kapalı
	fence_rect(HALF_L + 3.2, HALF_W - 0.2)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			fence(Vector3(sx * (HALF_L + 1.8), 6, sz * (GOAL_W + 4.0)), Vector3(4.0, 16, 8.0))
			post(Vector3(sx * HALF_L, 0, sz * GOAL_W), 0.25, 3.4)
		fence(Vector3(sx * (HALF_L + 1.8), 8.2, 0), Vector3(4.0, 10, GOAL_W * 2.0))
	# Tribün: maçı izleyen dev peluşlar ve yel değirmenleri
	for i in 10:
		var pool := Plush.unlocked_looks()
		var l: Dictionary = pool[i % pool.size()]
		var fan := Node3D.new()
		add_child(fan)
		var x := -HALF_L + 2.0 + i * (HALF_L * 2 - 4) / 9.0
		fan.position = Vector3(x, 0.3, -HALF_W - 6.0)
		fan.scale = Vector3.ONE * 2.2
		Plush.build_body(fan, l)
		Plush.no_shadow(fan)
		fan.rotation.y = PI
		fan.set_meta("bob", randf() * TAU)
	for sx in [-1.0, 1.0]:
		windmill(Vector3(sx * (HALF_L + 12), 0, -10), Color(1, 0.85, 0.4), 1.4)
		windmill(Vector3(sx * (HALF_L + 12), 0, 10), Color(0.6, 0.8, 1), 1.4)


## show_h: görünen boy. Çarpışma hep tam boydadır; kameraya yakın duvar alçak çizilir ki arkasında kalan görünsün.
func _wall(pos: Vector3, size: Vector3, mat: Material, show_h := 0.0) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = Fighter.LAYER_WORLD
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	var h := show_h if show_h > 0.0 else size.y
	Plush.add_mesh(b, Plush.box(Vector3(size.x, h, size.z)), mat, Vector3(0, (h - size.y) / 2.0, 0))
	add_child(b)
	b.position = pos


func _make_ball() -> void:
	if ball:
		ball.queue_free()
	ball = RigidBody3D.new()
	ball.mass = 1.2
	ball.collision_layer = LAYER_BALL
	ball.collision_mask = Fighter.LAYER_WORLD | Fighter.LAYER_TORSO | Fighter.LAYER_LIMB
	ball.linear_damp = 0.45
	ball.angular_damp = 0.6
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.55
	pm.friction = 0.6
	ball.physics_material_override = pm
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.85
	cs.shape = sp
	ball.add_child(cs)
	var look := Node3D.new()   # görünüş ayrı düğümde: vuruşta ezilip esner
	look.name = "Look"
	ball.add_child(look)
	Plush.add_mesh(look, Plush.sphere(0.85), Plush.wool(Color(1.0, 0.95, 0.85), 16.0, 0.5))
	# yumağın etrafına sarılı iplik halkaları
	for i in 3:
		var t := TorusMesh.new()
		t.inner_radius = 0.82
		t.outer_radius = 0.92
		Plush.add_mesh(look, t, Plush.wool([Color(1, 0.5, 0.55), Color(0.5, 0.7, 1), Color(1, 0.8, 0.3)][i], 20.0),
			Vector3.ZERO, Vector3(i * 1.0, i * 0.7, 0.4 * i))
	add_child(ball)
	ball.global_position = Vector3(0, 3.0, 0)


func _start() -> void:
	var looks := other_looks(4)
	var spots := [Vector3(-6, 0, 2), Vector3(-12, 0, -4), Vector3(6, 0, -2), Vector3(12, 0, 4)]
	var half := crowd(4) / 2
	for i in crowd(4):
		var f := spawn_fighter(looks[i], spots[_spot(i)], Vector3(1, 0, 0) if i < half else Vector3(-1, 0, 0))
		fighters.append(f)
		name_tag(f, Fighter.ME_COLOR if i < half else Fighter.RIVAL_COLOR)
		_ai[f] = {"role": "atak" if _spot(i) % 2 == 0 else "defans"}
	_make_ball()
	hud.set_action("ŞUT", "star")
	hud.set_sides("TAKIMIN", "RAKİP")


## Doğuş noktası: 0-1 bizim yarı, 2-3 rakip yarı. Ortak maçta herkeste aynı kişi aynı yerde durur.
func _spot(i: int) -> int:
	return (0 if i < crowd(4) / 2 else 2) + seat(i) / 2 if net else i


func _reset_positions() -> void:
	var spots := [Vector3(-6, 0, 2), Vector3(-12, 0, -4), Vector3(6, 0, -2), Vector3(12, 0, 4)]
	var half := fighters.size() / 2
	_kick_cd.clear()   # silinen karakter sözlükte anahtar kalırsa dolaşırken sonsuz döngüye girer
	for i in fighters.size():
		var old := fighters[i]
		var f := spawn_fighter(old.look, spots[_spot(i)], Vector3(1, 0, 0) if i < half else Vector3(-1, 0, 0))
		_ai[f] = _ai[old]
		_ai.erase(old)
		fighters[i] = f
		old.queue_free()
	_make_ball()


func _on_jump() -> void:
	fighters[0].jump_requested = true


func _on_action() -> void:
	if not _kick(fighters[0]):
		_want_kick = 0.35


func _emote(e: String) -> void:
	fighters[0].show_emote(e)


## Yumak yakında değilse vurmaz ve false döner.
func _kick(f: Fighter) -> bool:
	if _kick_cd.get(f, 0.0) > 0.0 or not ball:
		return false
	var is_player := f == fighters[0]
	var to := ball.global_position - f.center()
	if absf(to.y) > 1.7:
		return false
	to.y = 0
	if to.length() > KICK_RANGE:
		return false
	_kick_cd[f] = 0.3
	if to.length() > 0.2:
		f.face_dir = to.normalized()
	var goal := Vector3(_goal_x(_team(f)), 0, 0)
	# Oyuncu için güçlü yardımlı nişan: kale ağzının içinde en yakın noktaya at
	var gz := clampf(ball.global_position.z, -GOAL_W * 0.6, GOAL_W * 0.6)
	goal.z = gz if is_player else 0.0
	var aim := (goal - ball.global_position)
	aim.y = 0
	var w_aim := 0.9 if is_player else 0.7
	var dir := (f.face_dir * (1.0 - w_aim) + aim.normalized() * w_aim).normalized()
	var v := dir * (24.0 if is_player else 20.0) + Vector3.UP * 1.5
	if is_boss():
		ball.linear_velocity = v
	else:
		net.say("kick", {"v": net.v_out(v)})
		_ball_vel = v          # vuruş bekletmeden görünsün
		_ball_hold = 0.25
	_kick_fx(f)
	return true


## Vuruş efekti: tekme pozu, yumak ezilip açılır, halka dalgası, iz, ses.
func _kick_fx(f: Fighter) -> void:
	f.play_kick()
	f.torso.apply_central_impulse(f.face_dir * 4.0)
	var at := ball.global_position
	var me := f == fighters[0]
	Sfx.play("hit", -3.0 if me else -9.0, 1.15)
	Sfx.play("pop", -12.0 if me else -18.0, 1.6)
	burst(at, Color(1, 0.95, 0.8), 18, 6.0)
	burst(at, f.look.color, 8, 4.0)
	# Halka dalgası
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.9
	tm.outer_radius = 1.05
	ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(1, 1, 1, 0.8)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rm
	add_child(ring)
	ring.global_position = at
	var dir := ball.linear_velocity
	if dir.length() > 0.5:
		ring.look_at(at + dir, Vector3.UP if absf(dir.normalized().y) < 0.9 else Vector3.RIGHT)
		ring.rotate_object_local(Vector3.RIGHT, PI / 2)
	var tw := ring.create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector3.ONE * 2.4, 0.3).set_ease(Tween.EASE_OUT)
	tw.tween_property(rm, "albedo_color:a", 0.0, 0.3)
	tw.chain().tween_callback(ring.queue_free)
	# Yumak ezilip esner
	var mesh_root: Node3D = ball.get_node_or_null("Look")
	if mesh_root:
		var st := mesh_root.create_tween()
		st.tween_property(mesh_root, "scale", Vector3(1.25, 0.75, 1.25), 0.05)
		st.tween_property(mesh_root, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_trail_t = 0.5
	if me:
		shake(0.22)
		Sfx.buzz(25)


# Ortak maçta yumağı baş telefon oynatır; diğerleri gelen konumu yumuşakça izler
var _ball_pos := Vector3.ZERO
var _ball_vel := Vector3.ZERO
var _ball_age := 0.0
var _ball_hold := 0.0


func _net_world() -> Variant:
	var b := ball.global_position
	var mine := score if net.team(net.me) == 0 else [score[1], score[0]]
	return [net.v_out(b), net.v_out(ball.linear_velocity), mine]


func _net_apply(w: Variant) -> void:
	if _ball_hold <= 0.0:
		_ball_pos = net.v_in(w[0])
		_ball_vel = net.v_in(w[1])
		_ball_age = 0.0
	var s: Array = w[2] if net.team(net.me) == 0 else [w[2][1], w[2][0]]
	for k in 2:
		if int(s[k]) > score[k]:
			_goal(k)


func _net_event(r: int, ev: String, d: Dictionary) -> void:
	if ev != "kick" or not is_boss() or _reset_t >= 0.0:
		return
	var f := fighters[clampi(net.local(r), 0, fighters.size() - 1)]
	if f.center().distance_to(ball.global_position) < KICK_RANGE + 3.0:
		ball.linear_velocity = net.v_in(d.get("v")).limit_length(26.0)


func _net_scores() -> Array:
	return fighters.map(func(f): return score[_team(f)] + 0.5)   # 0-0 da beraberlik sayılsın


func _follow_ball(delta: float) -> void:
	ball.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	ball.freeze = not is_boss()
	if is_boss():
		return
	_ball_hold -= delta
	_ball_age += delta
	if _ball_hold > 0.0:
		_ball_pos = ball.global_position + _ball_vel * delta
		_ball_age = 0.0
	var want := _ball_pos + _ball_vel * minf(_ball_age, 0.2)
	want.y = maxf(want.y, 0.85)
	var at := ball.global_position
	var next := want if at.distance_to(want) > 7.0 else at.lerp(want, 1.0 - exp(-delta * 16.0))
	var step := (next - at) * Vector3(1, 0, 1)
	ball.global_position = next
	if step.length() > 0.001:
		ball.global_basis = (Basis(Vector3.UP.cross(step).normalized(), step.length() / 0.85) * ball.global_basis).orthonormalized()


func _camera_target() -> Vector3:
	var p := fighters[0].center()
	if ball:
		p = p.lerp(ball.global_position, 0.4)
	# Kamera sahanın içinde kalsın: tribün/duvar görüşü kapatmasın
	p.x = clampf(p.x, -HALF_L + 8.0, HALF_L - 8.0)
	p.z = clampf(p.z, -7.0, 7.0)
	p.y = 0.0
	return p


func _camera_offset() -> Vector3:
	return Vector3(0, 17, 14)


func _tick(delta: float) -> void:
	spin_decor(delta)
	var t := Time.get_ticks_msec() * 0.001
	for c in get_children():
		if c.has_meta("bob"):
			c.position.y = 0.3 + absf(sin(t * 3.0 + float(c.get_meta("bob")))) * 0.6
	if net:
		_follow_ball(delta)
	if _trail_t > 0.0 and ball:
		_trail_t -= delta
		if Engine.get_physics_frames() % 3 == 0 and ball.linear_velocity.length() > 6.0:
			burst(ball.global_position, Color(1, 1, 1), 2, 0.6)
	for f in _kick_cd.keys():
		_kick_cd[f] = maxf(0.0, _kick_cd[f] - delta)
	if _reset_t >= 0.0:
		_reset_t -= delta
		if _reset_t < 0.0:
			_reset_positions()
			_hold = 0.3 if net else 0.0
		return
	_hold -= delta
	if phase != Phase.PLAY:
		for f in fighters:
			f.move_input = Vector3.ZERO
		return
	for i in fighters.size():
		var f := fighters[i]
		if f.puppet:
			if is_boss():
				_dribble(f)
		elif _hold > 0.0:
			f.move_input = Vector3.ZERO   # başlama haberi karşıya varana kadar baş telefon öne geçmesin
		elif i == 0 and not autopilot:
			f.move_input = player_move()
			f.enemy = null
			_dribble(f)
			if _want_kick > 0.0:
				_want_kick = 0.0 if _kick(f) else _want_kick - delta
		else:
			_run_ai(f)
			if _team(f) == 1 and net == null:
				f.move_input *= 0.8   # rakipler biraz yavaş
	if is_boss():
		_check_goal()


## Sürme: topa yakınken ilerlersen yumağı önünde taşırsın (ŞUT'a basmadan da oynanır).
func _dribble(f: Fighter) -> void:
	if not ball or not is_boss() or f.move_input.length() < 0.2:
		return
	var to := ball.global_position - f.center()
	to.y = 0
	if to.length() < 2.4 and to.normalized().dot(f.move_input.normalized()) > 0.3:
		ball.apply_central_force(f.move_input.normalized() * 55.0)


func _check_goal() -> void:
	var b := ball.global_position
	# Top sahadan çıktıysa (duvarın üstünden vb.) ortadan yeniden başlasın
	if b.y < -5.0 or absf(b.z) > HALF_W + 1.0 or absf(b.x) > HALF_L + 5.0 or b.y > 9.0:
		_make_ball()
		return
	if absf(b.x) > HALF_L + 0.9 and absf(b.z) < GOAL_W:
		_goal(0 if b.x > 0.0 else 1)
		_reset_t = 1.8


func _goal(scorer: int) -> void:
	var b := ball.global_position
	score[scorer] += 1
	hud.set_score(score[0], score[1])
	hud.show_banner("GOOOL!", HUD.ACCENT)
	Sfx.play("win", -4.0)
	burst(b, Color(1, 0.85, 0.3), 50, 9.0)
	burst(b, Color(1, 1, 1), 30, 7.0)
	shake(0.6)
	fighters[fighters.size() / 2 - 1 if scorer == 0 else -1].show_emote("haha")
	get_tree().create_timer(1.2).timeout.connect(func():
		if phase == Phase.PLAY:
			hud.show_banner(""))


func _run_ai(f: Fighter) -> void:
	f.pace = Profile.bot(0.86, 1.0, 1.07)
	var team := _team(f)
	var st: Dictionary = _ai[f]
	var b := ball.global_position
	var goal := Vector3(_goal_x(team), 0, 0)
	var own := Vector3(-_goal_x(team), 0, 0)
	var c := f.center()
	var target: Vector3
	var mates := fighters.filter(func(o): return o != f and _team(o) == team)
	var closer_mate: bool = not mates.is_empty() and mates[0].center().distance_to(b) < c.distance_to(b) - 1.0
	if st.role == "defans" and closer_mate and (b - own).length() > 14.0:
		target = own.lerp(b, 0.35)   # kale önünde bekle
	else:
		# Topun arkasına geç: top ile kale aynı hizada
		var behind := b - (goal - b).normalized() * 1.8
		behind.y = 0
		target = behind
		var to_b := b - c
		to_b.y = 0
		var wrong_side := (goal - c).normalized().dot(to_b.normalized()) < -0.2
		if to_b.length() < KICK_RANGE:
			_kick(f)
		if not wrong_side:
			target = Vector3(b.x, 0, b.z)
	# Hedef sahanın içinde kalsın (duvara yürüyüp takılmasınlar)
	target.x = clampf(target.x, -HALF_L + 1.5, HALF_L - 1.5)
	target.z = clampf(target.z, -HALF_W + 1.5, HALF_W - 1.5)
	var mv := target - c
	mv.y = 0
	f.move_input = mv.normalized() if mv.length() > 0.5 else Vector3.ZERO
	# Topa dön
	f.enemy = null
	var look := b - c
	look.y = 0
	if look.length() > 0.3:
		f.face_dir = f._turn_toward(f.face_dir, look, 0.2)


func _time_up() -> void:
	if score[0] == score[1]:
		end_game(false, "BERABERE")
	else:
		end_game(score[0] > score[1], Tr.t("MAÇ BİTTİ: %d - %d") % [score[0], score[1]])


## Madalya koşulları (minigames.gd INTRO).
func _medal_tier(won: bool) -> int:
	return Medals.tier([score[0] > score[1], score[0] == score[1], score[0] >= 1])


func _is_mate(i: int) -> bool:
	return i < fighters.size() / 2
