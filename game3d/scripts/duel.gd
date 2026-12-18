extends Node3D
## "Yün Düellosu": 3D arenada mızrak düellosu, 3'te 2.

signal exit_to_menu

enum Phase { INTRO, FIGHT, ROUND_OVER, MATCH_OVER }

const WINS_NEEDED := 2
const ROUND_TIME := 40.0
const MODE_NAME := "Mızrak Savaşı"
const HUD := preload("res://scripts/hud.gd")

var player_look: Dictionary
var enemy_look: Dictionary
var autopilot := false ## ekran görüntüsü için oyuncuyu da yapay zekâ oynatır

var phase := Phase.INTRO
var phase_time := 0.0
var round_no := 1
var p_wins := 0
var e_wins := 0
var round_left := ROUND_TIME
var _count_shown := -1

var player: Fighter
var enemy: Fighter
var cam: Camera3D
var hud

var _rng := RandomNumberGenerator.new()
var _ai := {}


func _ready() -> void:
	_rng.randomize()
	Profile.load_data()
	Arena.build(self)
	cam = Camera3D.new()
	cam.fov = 62
	add_child(cam)
	hud = HUD.new()
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud)
	hud.setup(player_look, enemy_look, MODE_NAME)
	hud.emote_pressed.connect(func(e): player.show_emote(e))
	hud.buy_pressed.connect(_on_buy)
	hud.jump_pressed.connect(_on_jump)
	hud.attack_pressed.connect(_on_attack)
	hud.restart_pressed.connect(restart_match)
	hud.menu_pressed.connect(func(): Engine.time_scale = 1.0; get_tree().paused = false; exit_to_menu.emit())
	_reset_round()
	_update_camera(1.0, true)


func _reset_round() -> void:
	for f in [player, enemy]:
		if f:
			f.queue_free()
	player = Fighter.new().setup(player_look, Vector3(0, 0, 4), Vector3(0, 0, -1))
	enemy = Fighter.new().setup(enemy_look, Vector3(0, 0, -4), Vector3(0, 0, 1))
	add_child(player)
	add_child(enemy)
	player.enemy = enemy
	enemy.enemy = player
	player.hit_landed.connect(_on_hit)
	enemy.hit_landed.connect(_on_hit)
	_ai = {player: _new_ai(), enemy: _new_ai()}
	phase = Phase.INTRO
	phase_time = 0.0
	round_left = ROUND_TIME
	_count_shown = -1
	hud.set_hp(Fighter.MAX_HP, Fighter.MAX_HP)
	hud.set_score(p_wins, e_wins)
	hud.set_round(round_no, 3)
	hud.set_timer(round_left)
	hud.show_end(false)
	hud.show_banner("RAUNT %d" % round_no, HUD.ACCENT)
	hud.show_hint("Mızraklarla savaş!")


func _new_ai() -> Dictionary:
	return {"think": 0.0, "move": Vector3.ZERO, "attack": 1.0}


func restart_match() -> void:
	round_no = 1
	p_wins = 0
	e_wins = 0
	_reset_round()


func _on_jump() -> void:
	if phase == Phase.FIGHT:
		player.jump_requested = true


func _on_attack() -> void:
	if phase == Phase.FIGHT:
		player.request_attack()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				_on_jump()
			KEY_J, KEY_ENTER:
				_on_attack()


func _physics_process(delta: float) -> void:
	phase_time += delta
	match phase:
		Phase.INTRO:
			player.move_input = Vector3.ZERO
			enemy.move_input = Vector3.ZERO
			# RAUNT n -> 3 -> 2 -> 1 -> BAŞLA!
			var c := int((phase_time - 1.0) / 0.6)
			if phase_time > 1.0 and c != _count_shown and c < 3:
				_count_shown = c
				hud.show_banner(str(3 - c))
			if phase_time > 2.8:
				phase = Phase.FIGHT
				hud.show_banner("BAŞLA!", HUD.ACCENT)
				hud.show_hint("")
				get_tree().create_timer(0.7).timeout.connect(func():
					if phase == Phase.FIGHT:
						hud.show_banner(""))
		Phase.FIGHT:
			if autopilot:
				_run_ai(player, delta, 0.9)
			else:
				player.move_input = _player_move()
			_run_ai(enemy, delta, 1.0)
			_check_parry()
			round_left -= delta
			hud.set_timer(round_left)
			if round_left <= 0.0:
				_time_up()
		Phase.ROUND_OVER:
			player.move_input = Vector3.ZERO
			enemy.move_input = Vector3.ZERO
			if phase_time > 2.6:
				if p_wins >= WINS_NEEDED or e_wins >= WINS_NEEDED:
					phase = Phase.MATCH_OVER
					var won := p_wins >= WINS_NEEDED
					hud.show_banner("KAZANDIN!" if won else "KAYBETTİN", HUD.ACCENT)
					if won:
						Profile.add_diamonds(50)
						hud.refresh_shop()
						hud.show_hint("+50 elmas")
					hud.show_end(true)
				else:
					round_no += 1
					_reset_round()
		Phase.MATCH_OVER:
			pass


func _process(delta: float) -> void:
	_update_camera(delta, false)


## Klavye (WASD/oklar) + joystick, kameraya göre dünya yönüne çevrilir.
func _player_move() -> Vector3:
	var v: Vector2 = hud.stick.vector
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y += 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1
	v = v.limit_length(1.0)
	var fwd := -cam.global_basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var right := cam.global_basis.x
	right.y = 0
	right = right.normalized()
	return right * v.x + fwd * v.y


## Basit rakip: yaklaşır, etrafında döner, kaçar, zıplar, saldırır.
func _run_ai(me: Fighter, delta: float, aggression: float) -> void:
	var st: Dictionary = _ai[me]
	var other := me.enemy
	var to := other.center() - me.center()
	to.y = 0
	var dist := to.length()
	var dir := to.normalized() if dist > 0.01 else Vector3.FORWARD
	var side := dir.cross(Vector3.UP)
	st.think -= delta
	if st.think <= 0.0:
		st.think = _rng.randf_range(0.15, 0.4)
		if dist > 3.4:
			st.move = dir + side * _rng.randf_range(-0.5, 0.5)
		elif dist < 2.2:
			st.move = -dir + side * _rng.randf_range(-0.6, 0.6)
		else:
			st.move = side * (1.0 if _rng.randf() < 0.5 else -1.0) * 0.8
		if other.attack_time >= 0.0 and dist < 3.6 and _rng.randf() < 0.35:
			st.move = -dir + side
		if _rng.randf() < 0.05:
			me.jump_requested = true
	me.move_input = st.move
	st.attack -= delta
	if dist < 3.3 and st.attack <= 0.0:
		me.request_attack()
		st.attack = _rng.randf_range(0.5, 1.4) / aggression


func _check_parry() -> void:
	if player.is_thrusting() and enemy.is_thrusting() and not player.hit_done and not enemy.hit_done:
		if player.tip_position().distance_to(enemy.tip_position()) < 0.8:
			player.hit_done = true
			enemy.hit_done = true
			for f in [player, enemy]:
				f.torso.apply_central_impulse(-f.face_dir * 10.0 + Vector3.UP * 2.0)
			_burst(player.tip_position().lerp(enemy.tip_position(), 0.5), Color(1, 0.95, 0.6), 18)


func _on_hit(attacker: Fighter, victim: Fighter, head: bool, point: Vector3) -> void:
	if phase != Phase.FIGHT:
		return
	victim.take_hit(attacker.face_dir, head)
	if attacker == player:
		Profile.add_diamonds(5)
		hud.refresh_shop()
	_burst(point, victim.look.color, 22)
	_burst(point, Color(0.97, 0.96, 0.92), 12)
	hud.set_hp(player.hp, enemy.hp)
	if victim.alive:
		return
	_win_round(attacker == player)
	_burst(victim.center(), victim.look.color, 40)
	hud.show_banner("NAKAVT!", HUD.ACCENT)
	if attacker == enemy:
		attacker.show_emote("haha")
	# Ağır çekim
	Engine.time_scale = 0.35
	get_tree().create_timer(0.7, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)


func _win_round(player_won: bool) -> void:
	if player_won:
		p_wins += 1
		Profile.add_diamonds(20)
		hud.refresh_shop()
	else:
		e_wins += 1
	hud.set_score(p_wins, e_wins)
	phase = Phase.ROUND_OVER
	phase_time = 0.0


## Süre bitince canı çok olan raundu alır; eşitse raunt tekrar oynanır.
func _time_up() -> void:
	if player.hp == enemy.hp:
		phase = Phase.ROUND_OVER
		phase_time = 0.0
		round_no -= 1
		hud.show_banner("BERABERE", HUD.ACCENT)
		return
	_win_round(player.hp > enemy.hp)
	hud.show_banner("SÜRE BİTTİ!", HUD.ACCENT)


func _on_buy() -> void:
	if Profile.buy_emote_pack():
		hud.refresh_shop()
		hud.toast("Piksel emote paketi açıldı!")
		player.show_emote("havali")
	else:
		hud.toast("Yeterli elmas yok (%d / %d)" % [Profile.diamonds, Profile.EMOTE_PACK_PRICE])


## Yün parçacığı patlaması.
func _burst(at: Vector3, color: Color, amount: int) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = 1.2
	p.mesh = Plush.sphere(0.07)
	p.material_override = Plush.wool(color, 40.0)
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 6.0
	p.gravity = Vector3(0, -5, 0)
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)


func _update_camera(delta: float, snap: bool) -> void:
	if not is_instance_valid(player) or not is_instance_valid(enemy):
		return
	var p := player.center()
	var e := enemy.center()
	var dir := e - p
	dir.y = 0
	if dir.length() < 0.5:
		dir = -cam.global_basis.z
		dir.y = 0
	dir = dir.normalized()
	var side := dir.cross(Vector3.UP)
	var target := p - dir * 5.2 + Vector3.UP * 3.0 - side * 1.4
	var k: float = 1.0 if snap else minf(1.0, delta * 3.5)
	cam.global_position = cam.global_position.lerp(target, k)
	var look := p.lerp(e, 0.45) + Vector3.UP * 0.3
	cam.look_at(look, Vector3.UP)
