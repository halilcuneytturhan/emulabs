extends Node3D
## 3D arenada mızraklı modlar:
##  - mizrak: Mızrak Savaşı, 3'te 2 raunt
##  - minder: Minder Kralı, parlayan minderde tek başına kalan puan toplar
##  - dugme : Düğme Avı, altın düğmeleri topla; vurulan yarısını saçar

signal exit_to_menu
signal exit_to_shop
signal finished(player_won: bool)
signal replay

enum Phase { INTRO, FIGHT, ROUND_OVER, MATCH_OVER }

const WINS_NEEDED := 2
const ROUND_TIME := 40.0
const MODE_INFO := {
	"mizrak": {"name": "Mızrak Savaşı", "hint": "Mızraklarla savaş!"},
	"minder": {"name": "Minder Kralı", "hint": "Parlayan minderde tek başına kal!", "goal": 30, "time": 90.0},
	"dugme": {"name": "Düğme Avı", "hint": "Altın düğmeleri topla!", "goal": 25, "time": 90.0},
}
## Minderin dolaşacağı noktalar: orta + iç halkadaki 4 platformun üstü
const ZONE_SPOTS := [Vector3(0, 0, 0), Vector3(9.9, 1.4, 9.9), Vector3(-9.9, 1.4, 9.9),
	Vector3(-9.9, 1.4, -9.9), Vector3(9.9, 1.4, -9.9)]
const ZONE_RADIUS := 2.8
const ZONE_MOVE_EVERY := 20.0
const BUTTON_COUNT := 22
const HUD := preload("res://scripts/hud.gd")

var player_look: Dictionary
var enemy_look: Dictionary
var autopilot := false ## ekran görüntüsü için oyuncuyu da yapay zekâ oynatır
var mode := "mizrak"
var party := false
var freeze_enemy := false ## geliştirici testi: rakip yapay zekâsını durdurur

# Puanlı modlar
var p_pts := 0.0
var e_pts := 0.0
var _zone: Node3D
var _zone_label: Label3D
var _zone_idx := 0
var _zone_timer := 0.0
var _buttons: Array[Node3D] = []
var _cam_dir := Vector3.FORWARD

var phase := Phase.INTRO
var phase_time := 0.0
var round_no := 1
var p_wins := 0
var p_hits := 0   ## oyuncunun isabet sayısı (madalya)
var medal := -1
var e_wins := 0
var round_left := ROUND_TIME
var _count_shown := -1

var player: Fighter
var enemy: Fighter
var cam: Camera3D
var hud

var _rng := RandomNumberGenerator.new()
var _ai := {}

# --- Ortak maç (net_match.gd): isabeti, puanı ve rauntları baş telefon yönetir; diğeri aynı
# olayları haberden oynatır. Herkes kendi karakterini kendi telefonunda sürer.
var net: NetMatch = null
var _net_go := false
var _net_wait := 0.0
var _net_ready := false
var _net_final: Array = []
var _net_gen := 0          ## kaçıncı karakter takımı (eski konum haberleri yenisini oynatmasın)
var _btn_id := 0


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
	hud.setup(player_look, enemy_look, MODE_INFO[mode].name)
	hud.set_sides("SEN", Tr.up(enemy_look.name))
	hud.emote_pressed.connect(func(e): player.show_emote(e))
	hud.buy_pressed.connect(_on_buy)
	hud.jump_pressed.connect(_on_jump)
	hud.attack_pressed.connect(_on_attack)
	hud.shop_requested.connect(func(): exit_to_shop.emit())
	hud.restart_pressed.connect(_on_restart)
	hud.menu_pressed.connect(func(): Engine.time_scale = 1.0; get_tree().paused = false; exit_to_menu.emit())
	if mode == "minder":
		_build_zone()
	if net:
		hud.live = true
		_rng.seed = net.seed
		net.got.connect(_net_got)
		hud.emote_pressed.connect(func(e): net.say("emo", {"e": e}))
	_reset_round()


func is_boss() -> bool:
	return net == null or net.is_boss()


func _net_frame(delta: float) -> void:
	if not _net_go:
		_net_wait += delta
		phase_time = 0.0
		if int(_net_wait * 2.0) != int((_net_wait - delta) * 2.0):
			hud.show_hint("Oyuncular bekleniyor...")
			net.say("ready")
		if is_boss() and (_net_ready or net.humans() < 2 or _net_wait > NetMatch.READY_WAIT):
			_net_go = true
			net.say("go", {"b": _button_list()})
	if net.due(delta):
		var m := {"p": net.pack([player, enemy]), "g": _net_gen}
		if is_boss():
			m["t"] = snappedf(round_left, 0.01)
			m["s"] = _duo(p_pts, e_pts)
			m["e"] = _net_final
		net.say("s", m)
	if phase != Phase.MATCH_OVER and not net.is_bot(net.seat(1)) and net.silent(net.seat(1)) > Net.GONE_AFTER + (0.0 if _net_go else NetMatch.READY_WAIT):
		_net_gone()


## [benim, rakibin] <-> ortak sıra
func _duo(a: Variant, b: Variant) -> Array:
	return [a, b] if net.me == 0 else [b, a]


func _button_list() -> Array:
	return _buttons.map(func(b): return [b.get_meta("id")] + net.v_out(b.position))


func _net_got(r: int, ev: String, d: Dictionary) -> void:
	var from_boss: bool = r == net.boss and r != net.me
	match ev:
		"ready":
			_net_ready = true
			if is_boss() and _net_go:
				net.say("go", {"b": _button_list()})
		"go":
			if from_boss and not _net_go:
				_net_go = true
				_buttons_in(d.get("b"))
		"s":
			if int(d.get("g", -1)) == _net_gen:
				net.apply(d.get("p"), [player, enemy])
			if from_boss:
				if d.get("t") != null and phase == Phase.FIGHT:
					round_left = float(d.t)
				if d.get("s") is Array and d.s.size() == 2 and mode != "mizrak":
					var s: Array = _duo(d.s[0], d.s[1])
					p_pts = float(s[0])
					e_pts = float(s[1])
					hud.set_score(int(p_pts), int(e_pts))
				if d.get("e") is Array and d.e.size() == 2 and _net_final.is_empty() and phase != Phase.MATCH_OVER:
					_net_end(d.e)
		"atk":
			enemy.request_attack()
		"throw":
			if enemy.alive:
				_fling(enemy, net.v_in(d.get("o")), net.v_in(d.get("v")).limit_length(SpearShot.SPEED * 1.1))
		"emo":
			if enemy.alive and Pixel.has_emote(str(d.get("e", ""))):
				enemy.show_emote(str(d.e))
		_:
			if from_boss:
				_net_boss_event(ev, d)


## Baş telefonun kararları: aynı işlev burada da çalışır.
func _net_boss_event(ev: String, d: Dictionary) -> void:
	match ev:
		"hit":
			var v := player if int(d.get("v", -1)) == net.me else enemy
			_on_hit(v.enemy, v, bool(d.get("h", false)), net.v_in(d.get("p")), net.v_in(d.get("d")))
		"round":
			var w: Array = _duo(int(d.w[0]), int(d.w[1]))
			p_wins = w[0]
			e_wins = w[1]
			round_no = int(d.r)
			_reset_round()
			_net_gen = int(d.g)
		"timeup":
			_time_up()
		"spawn":
			_respawn_at(player if int(d.get("v", -1)) == net.me else enemy, net.v_in(d.get("p")))
			_net_gen = int(d.g)
		"zone":
			_place_zone(clampi(int(d.get("i", 0)), 0, ZONE_SPOTS.size() - 1))
			hud.toast("Minder taşındı!")
		"btn":
			var b := _spawn_button(net.v_in(d.get("p")) - Vector3.UP * 0.7)
			b.set_meta("id", int(d.get("id", -1)))
		"take":
			for b in _buttons:
				if int(b.get_meta("id", -2)) == int(d.get("id", -1)):
					_take_button(b)
					break


func _buttons_in(rows: Variant) -> void:
	for b in _buttons:
		b.queue_free()
	_buttons.clear()
	if rows is Array:
		for row in rows:
			var b := _spawn_button(net.v_in(row, 1) - Vector3.UP * 0.7)
			b.set_meta("id", int(row[0]))


## Maç bitti: sonuç herkese aynı gider.
func _net_end(scores: Array) -> void:
	_net_final = scores
	if mode == "mizrak":
		phase = Phase.MATCH_OVER
		var won: bool = scores[net.me] > scores[1 - net.me]
		hud.show_banner("KAZANDIN!" if won else "KAYBETTİN", HUD.ACCENT)
		_finish(won)
	else:
		var s: Array = _duo(scores[0], scores[1])
		p_pts = s[0]
		e_pts = s[1]
		hud.set_score(int(p_pts), int(e_pts))
		_end_points_match()


func _net_gone() -> void:
	phase = Phase.MATCH_OVER
	player.move_input = Vector3.ZERO
	if not net.linked.call():
		net.broken = true
		_net_final = [0, 0]
		hud.show_banner("BAĞLANTI KOPTU", HUD.ACCENT)
		_finish(false)
		return
	net.roster[net.seat(1)].bot = true
	_net_final = _duo(1, 0)
	hud.show_banner("RAKİP AYRILDI, KAZANDIN!", HUD.ACCENT)
	_finish(true)


func _reset_round() -> void:
	for f in [player, enemy]:
		if f:
			f.queue_free()
	var side := 1.0 if net == null or net.me == 0 else -1.0   # iki telefonda da herkes aynı uçta doğar
	player = Fighter.new().setup(player_look, Vector3(0, 0, 5.0 * side), Vector3(0, 0, -side))
	player.is_player = true
	enemy = Fighter.new().setup(enemy_look, Vector3(0, 0, -5.0 * side), Vector3(0, 0, side))
	add_child(player)
	add_child(enemy)
	Fighter.mark_me(player.tag(Tr.t("SEN"), Fighter.ME_COLOR))
	enemy.tag(enemy_look.name, Fighter.RIVAL_COLOR)
	player.enemy = enemy
	enemy.enemy = player
	player.threw.connect(_on_threw)
	enemy.threw.connect(_on_threw)
	_update_camera(0.0, true)   # yeni rauntta savrularak değil, kesmeyle geç
	_ai = {player: _new_ai(), enemy: _new_ai()}
	if net:
		enemy.set_puppet(not net.mine(1))
		if is_boss() and _net_go:
			_net_gen += 1
			net.say("round", {"r": round_no, "w": _duo(p_wins, e_wins), "g": _net_gen})
	phase = Phase.INTRO
	phase_time = 0.0
	round_left = ROUND_TIME
	_count_shown = -1
	hud.set_hp(Fighter.MAX_HP, Fighter.MAX_HP)
	hud.show_end(false)
	hud.show_hint(MODE_INFO[mode].hint)
	if round_no == 1:
		hud.show_goal(MiniGames.GOALS[mode])
	if mode == "mizrak":
		hud.time_total = ROUND_TIME
		hud.set_score(p_wins, e_wins)
		hud.set_round(round_no, 3)
		hud.show_banner(Tr.t("RAUNT %d") % round_no, HUD.ACCENT)
	else:
		round_left = MODE_INFO[mode].time
		hud.time_total = round_left
		p_pts = 0.0
		e_pts = 0.0
		hud.set_score(0, 0)
		hud.set_info(Tr.t("HEDEF %d") % MODE_INFO[mode].goal)
		hud.show_banner(Tr.up(MODE_INFO[mode].name), HUD.ACCENT)
		if mode == "minder":
			_place_zone(0)
		elif mode == "dugme":
			for b in _buttons:
				b.queue_free()
			_buttons.clear()
			for i in BUTTON_COUNT if is_boss() else 0:
				_spawn_button(_random_spot(32.0))
	hud.set_timer(round_left)


func _new_ai() -> Dictionary:
	return {"think": 0.0, "move": Vector3.ZERO, "attack": 1.0}


## Tek oyunda yeniden başlamak yeni bir can ister (main.gd `_replay`).
func _on_restart() -> void:
	if party:
		restart_match()
	else:
		replay.emit()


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
		if net and player.attack_time < 0.0 and player.reload <= 0.0:
			net.say("atk")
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
	if net:
		_net_frame(delta)
	match phase:
		Phase.INTRO:
			player.move_input = Vector3.ZERO
			enemy.move_input = Vector3.ZERO
			# RAUNT n -> 3 -> 2 -> 1 -> BAŞLA!
			var c := int(phase_time - 0.8)
			if phase_time > 0.8 and c != _count_shown and c < 3:
				_count_shown = c
				hud.show_banner(str(3 - c))
				Sfx.play("beep")
			if phase_time > 3.8:
				phase = Phase.FIGHT
				hud.hide_goal()
				hud.show_banner("BAŞLA!", HUD.ACCENT)
				Sfx.play("go")
				hud.show_hint("")
				get_tree().create_timer(0.7).timeout.connect(func():
					if phase == Phase.FIGHT:
						hud.show_banner(""))
		Phase.FIGHT:
			if autopilot:
				_run_ai(player, delta, 0.9)
			else:
				player.move_input = _player_move()
			if enemy.puppet:
				pass   # başka telefon oynatıyor
			elif not freeze_enemy:
				_run_ai(enemy, delta, Profile.bot(0.6, 1.0, 1.35))
			else:
				enemy.move_input = Vector3.ZERO
			if mode == "minder":
				_tick_zone(delta)
			elif mode == "dugme":
				_tick_buttons(delta)
			round_left -= delta
			hud.set_timer(round_left)
			if round_left <= 0.0 and is_boss():
				if net and mode == "mizrak":
					net.say("timeup")
				_time_up()
		Phase.ROUND_OVER:
			player.move_input = Vector3.ZERO
			enemy.move_input = Vector3.ZERO
			if phase_time > 2.6 and is_boss():
				if p_wins >= WINS_NEEDED or e_wins >= WINS_NEEDED:
					phase = Phase.MATCH_OVER
					var won := p_wins >= WINS_NEEDED
					if net:
						_net_final = _duo(p_wins, e_wins)
					hud.show_banner("KAZANDIN!" if won else "KAYBETTİN", HUD.ACCENT)
					_finish(won)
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
	# Etrafa bakarken karakter gittiği yöne gitmeye devam eder
	var face := cam.global_basis.rotated(Vector3.UP, -hud.look.yaw)
	var fwd := -face.z
	fwd.y = 0
	fwd = fwd.normalized()
	var right := face.x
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
	var goal = _ai_goal(me)
	if goal != null and dist > 9.0:
		var g: Vector3 = goal - me.center()
		g.y = 0
		me.move_input = g.normalized() if g.length() > 0.6 else Vector3.ZERO
		if _rng.randf() < 0.01:
			me.jump_requested = true
		return
	if st.think <= 0.0:
		st.think = _rng.randf_range(0.15, 0.4)
		if dist > 14.0:
			st.move = dir + side * _rng.randf_range(-0.5, 0.5)
		elif dist < 6.0:
			st.move = -dir + side * _rng.randf_range(-0.8, 0.8)
		else:
			st.move = side * (1.0 if _rng.randf() < 0.5 else -1.0) * 0.9
		if other.attack_time >= 0.0 and _rng.randf() < 0.5:
			st.move = side * (1.0 if _rng.randf() < 0.5 else -1.0)  # mızraktan kaç
			if _rng.randf() < 0.3:
				me.jump_requested = true
		if _rng.randf() < 0.05:
			me.jump_requested = true
	me.move_input = st.move
	st.attack -= delta
	var facing := me.face_dir.dot(dir) > 0.85
	if dist < 22.0 and facing and st.attack <= 0.0:
		me.request_attack()
		st.attack = _rng.randf_range(1.0, 2.2) / aggression


## Mızrak elden çıktı: hedefe yardımlı nişan (hareketi öngörür, düşüşü dengeler).
func _on_threw(f: Fighter, origin: Vector3) -> void:
	if f.puppet:
		return   # atış "throw" haberiyle gelir
	var speed := SpearShot.SPEED
	var dir := (f.face_dir + Vector3.UP * 0.18).normalized()
	var target := f.enemy
	if target and target.alive:
		var to := target.center() - origin
		var flat := Vector3(to.x, 0, to.z)
		if flat.length() < 34.0 and flat.normalized().dot(f.face_dir) > cos(deg_to_rad(45.0)):
			# Hedefin hareketini önceden kestir (2 tur), sonra balistik açıyı çöz
			var aim := target.center()
			for k in 2:
				var d2 := Vector3(aim.x - origin.x, 0, aim.z - origin.z).length()
				var tt := d2 / (speed * 0.95)
				aim = target.center() + target.velocity() * Vector3(1, 0, 1) * tt * 0.85
			# Yardımlı nişan kusursuz değil: oyuncu botlardan biraz daha isabetli
			var spread := Profile.bot(1.5, 0.8, 0.5) if (f != player or autopilot) else 0.5
			aim += Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.3, 0.3), _rng.randf_range(-1, 1)) * spread
			dir = SpearShot.solve(origin, aim, speed)
	_fling(f, origin, dir * speed)
	if net and f == player:
		net.say("throw", {"o": net.v_out(origin), "v": net.v_out(dir * speed)})


func _fling(f: Fighter, origin: Vector3, vel: Vector3) -> void:
	Sfx.play("throw", -10.0)
	var shot := SpearShot.new().setup(f, origin, vel, [player, enemy])
	if is_boss():
		shot.hit.connect(_on_spear_hit)   # isabeti tek telefon sayar
	add_child(shot)


func _on_spear_hit(attacker: Fighter, victim: Fighter, point: Vector3, dir: Vector3) -> void:
	_on_hit(attacker, victim, false, point, dir)


func _on_hit(attacker: Fighter, victim: Fighter, head: bool, point: Vector3, dir: Vector3) -> void:
	if phase != Phase.FIGHT or not victim.alive:
		return
	if net and is_boss():
		net.say("hit", {"v": net.seat(0 if victim == player else 1), "h": head, "p": net.v_out(point), "d": net.v_out(dir)})
	dir.y = 0
	victim.take_hit(dir.normalized(), head)
	Sfx.play("hit")
	Sfx.buzz(25)
	_shake(0.35)
	if attacker == player:
		p_hits += 1
		Profile.earn_diamonds(5)
		hud.refresh_shop()
	_burst(point, victim.look.color, 22)
	_burst(point, Color(0.97, 0.96, 0.92), 12)
	hud.set_hp(player.hp, enemy.hp)
	if mode == "dugme":
		_drop_buttons(victim)
	if victim.alive:
		hud.toast("İSABET! Bir vuruş daha..." if attacker == player else "Vuruldun! Dikkat et")
		return
	_wool_pop(victim)
	if mode != "mizrak":
		# Puanlı modlarda raunt bitmez: nakavt olan yeniden doğar
		hud.pop_text("PATLADI!", HUD.ACCENT)
		if attacker == enemy:
			attacker.show_emote("haha")
		if is_boss():
			get_tree().create_timer(2.5).timeout.connect(func(): _respawn(victim))
		return
	_win_round(attacker == player)
	hud.pop_text("PATLADI!", HUD.ACCENT)
	if attacker == enemy:
		attacker.show_emote("haha")


func _win_round(player_won: bool) -> void:
	if player_won:
		p_wins += 1
		Profile.earn_diamonds(20)
		hud.refresh_shop()
	else:
		e_wins += 1
	hud.set_score(p_wins, e_wins)
	phase = Phase.ROUND_OVER
	phase_time = 0.0


## Süre bitince canı çok olan raundu alır; eşitse raunt tekrar oynanır.
func _time_up() -> void:
	if mode != "mizrak":
		_end_points_match()
		return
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
		hud.show_gem_short(Profile.EMOTE_PACK_PRICE)


# ---------------------------------------------------------------- Puanlı modlar

func _add_points(f: Fighter, n: float) -> void:
	if not is_boss():
		return   # puan baş telefondan gelir
	if f == player:
		p_pts += n
	else:
		e_pts += n
	hud.set_score(int(p_pts), int(e_pts))
	var goal: int = MODE_INFO[mode].goal
	if p_pts >= goal or e_pts >= goal:
		_end_points_match()


func _end_points_match() -> void:
	if phase == Phase.MATCH_OVER:
		return
	phase = Phase.MATCH_OVER
	player.move_input = Vector3.ZERO
	enemy.move_input = Vector3.ZERO
	var won := p_pts > e_pts
	var draw := int(p_pts) == int(e_pts)
	if net and is_boss():
		_net_final = _duo(int(p_pts), int(e_pts))
	hud.show_banner("BERABERE" if draw else ("KAZANDIN!" if won else "KAYBETTİN"), HUD.ACCENT)
	if won and not draw:
		player.show_emote("havali")
	elif not draw:
		enemy.show_emote("gg")
	_finish(won and not draw)


## Nakavt olan dövüşçüyü rakibinden uzak bir yerde yeniden yarat.
func _respawn(old: Fighter) -> void:
	if phase != Phase.FIGHT or not is_instance_valid(old):
		return
	var other := old.enemy
	var pos := _random_spot(26.0)
	for i in 8:
		if pos.distance_to(other.center()) > 12.0:
			break
		pos = _random_spot(26.0)
	pos.y = 0.0
	if net:
		_net_gen += 1
		net.say("spawn", {"v": net.seat(0 if old == player else 1), "p": net.v_out(pos), "g": _net_gen})
	_respawn_at(old, pos)


func _respawn_at(old: Fighter, pos: Vector3) -> void:
	var other := old.enemy
	var f := Fighter.new().setup(old.look, pos, (other.center() - pos) * Vector3(1, 0, 1))
	add_child(f)
	f.enemy = other
	other.enemy = f
	f.threw.connect(_on_threw)
	if net:
		f.set_puppet(old == enemy and not net.mine(1))
	_ai[f] = _new_ai()
	_ai.erase(old)
	if old == player:
		player = f
		f.is_player = true
		Fighter.mark_me(f.tag(Tr.t("SEN"), Fighter.ME_COLOR))
	else:
		enemy = f
		f.tag(f.look.name, Fighter.RIVAL_COLOR)
	old.queue_free()
	_burst(pos + Vector3.UP, f.look.color, 20)
	hud.set_hp(player.hp, enemy.hp)


## Arenada rastgele bir nokta; y = o noktadaki zeminin (platform dahil) yüksekliği.
func _random_spot(radius: float) -> Vector3:
	var a := _rng.randf() * TAU
	var d := sqrt(_rng.randf()) * radius
	var p := Vector3(sin(a) * d, 12.0, cos(a) * d)
	var q := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 20.0, Fighter.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	p.y = hit.position.y if hit else 0.0
	return p


func _in_area(f: Fighter, at: Vector3, r: float) -> bool:
	if not f.alive:
		return false
	var c := f.center()
	return Vector2(c.x - at.x, c.z - at.z).length() < r and absf(c.y - at.y - Fighter.STAND_HEIGHT) < 1.6


# --- Minder Kralı

func _build_zone() -> void:
	_zone = Node3D.new()
	add_child(_zone)
	var ring := TorusMesh.new()
	ring.inner_radius = ZONE_RADIUS - 0.25
	ring.outer_radius = ZONE_RADIUS + 0.1
	ring.rings = 48
	Plush.add_mesh(_zone, ring, Plush.wool(Color(1.0, 0.8, 0.25), 8.0, 0.6), Vector3(0, 0.04, 0), Vector3.ZERO, Vector3(1, 0.4, 1))   # yassı: içinden geçerken ayak gömülmesin
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.85, 0.3, 0.25)
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	var col := CylinderMesh.new()
	col.top_radius = ZONE_RADIUS
	col.bottom_radius = ZONE_RADIUS
	col.height = 3.5
	col.cap_top = false
	col.cap_bottom = false
	Plush.add_mesh(_zone, col, glow, Vector3(0, 1.75, 0))
	var crown := Sprite3D.new()
	crown.name = "Crown"
	crown.texture = Pixel.icon("trophy")
	crown.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	crown.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	crown.pixel_size = 0.09
	crown.position = Vector3(0, 4.6, 0)
	_zone.add_child(crown)
	# Kupa tek başına anlaşılmıyordu: ne yapılacağını ve kimin puan aldığını yazar
	_zone_label = Fighter.make_tag("", Color.WHITE)
	_zone_label.pixel_size = 0.014
	_zone_label.position = Vector3(0, 3.2, 0)
	_zone.add_child(_zone_label)
	_zone_state(false, false)


func _zone_state(p_in: bool, e_in: bool) -> void:
	var s: Array = ["BURADA DUR, PUAN AL!", Color("ffe066")]
	if p_in and e_in:
		s = ["RAKİBİ DIŞARI İT!", Color("ffb347")]
	elif p_in:
		s = ["PUAN ALIYORSUN!", Color("7be37a")]
	elif e_in:
		s = ["RAKİP PUAN ALIYOR!", Color("ff7a6b")]
	_zone_label.text = Tr.t(s[0])
	_zone_label.modulate = s[1]


func _place_zone(i: int) -> void:
	_zone_idx = i
	_zone_timer = ZONE_MOVE_EVERY
	_zone.position = ZONE_SPOTS[i] + Vector3(0, 0.02, 0)


func _tick_zone(delta: float) -> void:
	_zone_timer -= delta
	var crown := _zone.get_node("Crown") as Sprite3D
	crown.position.y = 4.6 + sin(Time.get_ticks_msec() * 0.004) * 0.3
	if _zone_timer <= 0.0 and is_boss():
		var n := _zone_idx
		while n == _zone_idx:
			n = _rng.randi() % ZONE_SPOTS.size()
		_place_zone(n)
		if net:
			net.say("zone", {"i": n})
		hud.toast("Minder taşındı!")
	var p_in := _in_area(player, _zone.position, ZONE_RADIUS)
	var e_in := _in_area(enemy, _zone.position, ZONE_RADIUS)
	if p_in != e_in:
		_add_points(player if p_in else enemy, delta)
	_zone_state(p_in, e_in)


# --- Düğme Avı

func _spawn_button(at: Vector3) -> Node3D:
	var b := Node3D.new()
	add_child(b)
	b.position = at + Vector3.UP * 0.7
	var gold := Plush.flat(Color(1.0, 0.78, 0.2), 0.35)
	gold.metallic = 0.5
	Plush.add_mesh(b, Plush.cylinder(0.42, 0.12), gold, Vector3.ZERO, Vector3(PI / 2, 0, 0))
	var dark := Plush.flat(Color(0.55, 0.35, 0.08), 0.6)
	for h in [Vector2(-0.1, -0.1), Vector2(0.1, -0.1), Vector2(-0.1, 0.1), Vector2(0.1, 0.1)]:
		Plush.add_mesh(b, Plush.cylinder(0.05, 0.14), dark, Vector3(h.x, h.y, 0), Vector3(PI / 2, 0, 0))
	b.rotation.y = _rng.randf() * TAU
	_buttons.append(b)
	if is_boss():
		_btn_id += 1
		b.set_meta("id", _btn_id)
		if net and _net_go:
			net.say("btn", {"id": _btn_id, "p": net.v_out(b.position)})
	return b


func _take_button(b: Node3D) -> void:
	_buttons.erase(b)
	_burst(b.position, Color(1.0, 0.8, 0.25), 10)
	b.queue_free()


func _tick_buttons(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for b in _buttons.duplicate():
		b.rotation.y += delta * 2.5
		b.position.y += sin(t * 3.0 + b.position.x) * delta * 0.3
		for f in [player, enemy] if is_boss() else []:
			if _in_area(f, b.position - Vector3.UP * 0.7, 1.4):
				if net:
					net.say("take", {"id": b.get_meta("id")})
				_take_button(b)
				_add_points(f, 1)
				break
	while _buttons.size() < BUTTON_COUNT and is_boss():
		_spawn_button(_random_spot(32.0))


## Vurulan, cebindeki düğmelerin yarısını etrafa saçar.
func _drop_buttons(victim: Fighter) -> void:
	var have := int(p_pts if victim == player else e_pts)
	var n := have / 2
	if n <= 0 or not is_boss():
		return
	_add_points(victim, -n)
	var c := victim.center()
	for i in n:
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(2.5, 5.0)
		var b := _spawn_button(Vector3(c.x + sin(a) * d, c.y - Fighter.STAND_HEIGHT, c.z + cos(a) * d))
		b.scale = Vector3.ONE * 0.1
		b.create_tween().tween_property(b, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK)
	hud.toast(Tr.t("%s %d düğme düşürdü!") % [Tr.t("Sen") if victim == player else victim.look.name, n])


## Yapay zekânın moddaki hedefi (yoksa null).
func _ai_goal(me: Fighter) -> Variant:
	if mode == "minder":
		return _zone.position
	if mode == "dugme" and not _buttons.is_empty():
		var best: Node3D = _buttons[0]
		for b in _buttons:
			if b.position.distance_to(me.center()) < best.position.distance_to(me.center()):
				best = b
		return best.position
	return null


## Yün parçacığı patlaması.
func _burst(at: Vector3, color: Color, amount: int) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = 1.2
	p.mesh = Lod.of(Plush.sphere(0.15))
	p.material_override = Plush.wool(color, 40.0)
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 9.0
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


const CAM_FREE := 0.35    ## rakip bu açıdan az kayınca kamera hiç dönmez (radyan)
const CAM_TURN := 1.0     ## en hızlı dönüş (radyan/sn); rakip görüşten çıkınca CAM_CHASE
const CAM_CHASE := 1.9
var _cam_at := Vector3.ZERO   ## kameranın izlediği nokta (oyuncunun yumuşatılmış yeri)
var _cam_turn := 0.0          ## o anki dönüş hızı
var _cam_far := 4.0           ## bakılan noktanın uzaklığı
var _cam_up := 0.0            ## araya rampa ya da blok girince kameranın yükselmesi
var _cam_goal = null
var _cam_pop := 0.0           ## patlamaya bakma payı


## Kameranın baktığı: rakip; Minder'de uzaktaki minder, Düğme Avı'nda peşindeki düğme.
func _cam_focus(p: Vector3) -> Vector3:
	if mode == "minder" and _zone.position.distance_to(p) > 5.0:
		return _zone.position
	if mode == "dugme" and not _buttons.is_empty():
		if not is_instance_valid(_cam_goal) or not _cam_goal in _buttons:   # alınana kadar aynı düğme, yoksa kamera gidip gelir
			_cam_goal = _buttons[0]
			for b in _buttons:
				if b.position.distance_to(p) < _cam_goal.position.distance_to(p):
					_cam_goal = b
		return _cam_goal.position
	return enemy.center()


## Kamera hep rakibe doğru bakar, oyuncunun gidişine göre dönmez: sağa sola kaçarken
## ekran savrulmaz (baş döndürüyordu). Dönüşü yavaş başlar, yavaş biter, hızı sınırlıdır.
func _update_camera(delta: float, snap: bool) -> void:
	if not is_instance_valid(player) or not is_instance_valid(enemy):
		return
	var p := player.center()
	var to := (_cam_focus(p) - p) * Vector3(1, 0, 1)
	var far := clampf(to.length() * 0.6, 3.0, 6.0)
	if snap:
		if to.length() > 0.5:
			_cam_dir = to.normalized()
		_cam_at = p
		_cam_turn = 0.0
		_cam_far = far
		_cam_pop = 0.0
	else:
		var err := _cam_dir.signed_angle_to(to.normalized(), Vector3.UP) if to.length() > 1.5 else 0.0
		var over := signf(err) * maxf(0.0, absf(err) - CAM_FREE)
		var top := lerpf(CAM_TURN, CAM_CHASE, smoothstep(0.6, 1.4, absf(err)))
		_cam_turn = lerpf(_cam_turn, clampf(over * 2.0, -top, top), minf(1.0, delta * 5.0))
		_cam_dir = _cam_dir.rotated(Vector3.UP, _cam_turn * delta).normalized()
		_cam_at = _cam_at.lerp(p, minf(1.0, delta * 6.0))
		_cam_far = lerpf(_cam_far, far, minf(1.0, delta * 2.0))
	var dir := _cam_dir.rotated(Vector3.UP, hud.look.yaw)
	var eye := _cam_at - dir * 6.0 + Vector3.UP * 4.0 - dir.cross(Vector3.UP) * 2.2
	var rise := 5.0 if _blocked(p, eye) else 0.0
	_cam_up = rise if snap else lerpf(_cam_up, rise, minf(1.0, delta * 3.0))
	cam.global_position = eye + Vector3.UP * _cam_up
	var look := _cam_at + dir * _cam_far + Vector3.UP * 0.3
	var popping := _pop_focus > 0.0 and is_instance_valid(_pop_at_node)
	_pop_focus -= delta
	_cam_pop = move_toward(_cam_pop, 0.6 if popping else 0.0, delta * 2.0)
	if _cam_pop > 0.0:
		look = look.lerp(_pop_at, _cam_pop)
	var tilted: Array[Vector3] = hud.look.tilt(cam.global_position, look, p)
	cam.global_position = tilted[0]
	look = tilted[1]
	cam.look_at(look, Vector3.UP)
	if _shake_amt > 0.01:
		cam.global_position += Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * _shake_amt * 0.35
		_shake_amt = maxf(0.0, _shake_amt - delta * 2.5)


## Oyuncuyla kamera arasında rampa ya da blok var mı? (Kenardaki görünmez duvar sayılmaz.)
func _blocked(from: Vector3, eye: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, eye, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return not hit.is_empty() and Vector2(hit.position.x, hit.position.z).length() < Arena.RADIUS - 0.5


## Yün patlaması: peluş tüy, pamuk dolgu ve ip parçalarına ayrılır.
func _wool_pop(victim: Fighter) -> void:
	var at := victim.center()
	Sfx.play("pop", -2.0)
	Sfx.buzz(70)
	victim.pop()
	var col: Color = victim.look.color
	_burst(at, col, 90)
	_burst(at, Color(0.98, 0.97, 0.94), 70)  # pamuk dolgu
	_pop_at = at
	_pop_at_node = victim
	_pop_focus = 0.9
	# İp parçaları
	var strands := CPUParticles3D.new()
	strands.one_shot = true
	strands.explosiveness = 1.0
	strands.amount = 22
	strands.lifetime = 1.8
	strands.mesh = Lod.of(Plush.capsule(0.09, 1.0))
	strands.material_override = Plush.wool(col.darkened(0.15), 30.0)
	strands.spread = 180.0
	strands.initial_velocity_min = 4.0
	strands.initial_velocity_max = 10.0
	strands.angular_velocity_min = -400
	strands.angular_velocity_max = 400
	strands.gravity = Vector3(0, -9, 0)
	strands.particle_flag_rotate_y = true
	add_child(strands)
	strands.global_position = at
	strands.emitting = true
	get_tree().create_timer(2.2).timeout.connect(strands.queue_free)
	# Şok dalgası
	var ring := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	ring.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col.lightened(0.5), 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = mat
	add_child(ring)
	ring.global_position = at
	ring.scale = Vector3.ONE * 0.3
	var tw := ring.create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector3.ONE * 4.5, 0.4).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.35)
	tw.chain().tween_callback(ring.queue_free)
	_shake(0.9)
	if net:
		return   # ağır çekim iki telefonun saatini ayırır
	Engine.time_scale = 0.3
	get_tree().create_timer(0.6, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)


var _shake_amt := 0.0
var _pop_focus := 0.0
var _pop_at := Vector3.ZERO
var _pop_at_node: Node = null

func _shake(amount: float) -> void:
	_shake_amt = maxf(_shake_amt, amount)


func _finish(won: bool) -> void:
	Profile.record_game(won)
	Sfx.play("win" if won else "lose")
	medal = _medal_tier(won)
	hud.show_hint(Medals.grant(mode, medal, won))
	if not party:
		var ht := Profile.settle_heart(medal >= 0)
		if ht != "":
			hud.show_hint(Tr.t(hud._hint.text) + "   ·   " + Tr.t(ht))
	if not (net and net.broken) and Quests.on_game(mode, won, medal):
		hud.show_hint(Tr.t(hud._hint.text) + "   ·   " + Tr.t("Görev tamam!"))
	hud.refresh_shop()
	if party:
		hud.show_hint(Tr.t(hud._hint.text) + "   ·   " + Tr.t("Sıradaki oyun geliyor..."))
		get_tree().create_timer(3.0).timeout.connect(func(): finished.emit(won))
	else:
		hud.show_end(true)


## Madalya koşulları (minigames.gd INTRO).
func _medal_tier(won: bool) -> int:
	match mode:
		"mizrak":
			return Medals.tier([won, p_wins >= 1, p_hits >= 1])
		"minder":
			return Medals.tier([p_pts >= 30, p_pts >= 15, p_pts >= 5])
		"dugme":
			return Medals.tier([p_pts >= 25, p_pts >= 15, p_pts >= 5])
	return 0 if won else -1
