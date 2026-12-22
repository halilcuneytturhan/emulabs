extends Node
## Sahne yöneticisi: menü <-> düello.
## Test için: godot -- --shot=<klasör> ekran görüntüleri alıp çıkar.

const MENU := preload("res://scripts/menu.gd")
const DUEL := preload("res://scripts/duel.gd")
const GAMES := {
	"karolar": preload("res://scripts/game_tiles.gd"),
	"sis": preload("res://scripts/game_sweeper.gd"),
	"ralli": preload("res://scripts/game_race.gd"),
	"futbol": preload("res://scripts/game_football.gd"),
	"parkur": preload("res://scripts/game_course.gd"),
	"sisormani": preload("res://scripts/game_course_forest.gd"),
	"kopru": preload("res://scripts/game_course_bridge.gd"),
	"ponpon": preload("res://scripts/game_blaster.gd"),
	"makasci": preload("res://scripts/game_mystery.gd"),
	"kule": preload("res://scripts/game_tower.gd"),
	"kalkan": preload("res://scripts/game_shield.gd"),
	"boling": preload("res://scripts/game_bowling.gd"),
	"ip": preload("res://scripts/game_rope.gd"),
	"pasta": preload("res://scripts/game_stack.gd"),
	"saklambac": preload("res://scripts/game_hide.gd"),
	"yumaksavasi": preload("res://scripts/game_yarnwar.gd"),
	"hafiza": preload("res://scripts/game_memory.gd"),
	"sicakyumak": preload("res://scripts/game_hot.gd"),
	"renk": preload("res://scripts/game_color.gd"),
}

var current: Node
var shot_dir := ""
var shot_mode := "mizrak"
var _look := 0
var _party: Array = []
var _party_i := 0
var _party_results: Array = []
var _party_mode := "bots"
var _room: Dictionary = {}   ## online oda (boşsa çevrim dışı parti)
var _match: NetMatch = null  ## ortak oynanan maç (net_match.gd)
var _games: Array = []       ## odanın oynayacağı oyunlar
var _party_time := 0.0       ## partide harcanan toplam süre (sıralamada eşitlik bozucu)
var _game_t0 := 0
const SPLASH := preload("res://scripts/splash.gd")
const LOBBY := preload("res://scripts/lobby.gd")
const ROULETTE := preload("res://scripts/roulette.gd")
const PARTY_MODES := {
	"online": ["ONLINE", "star"],
	"friends": ["ARKADAŞLARLA", "person"],
	"bots": ["BOTLARA KARŞI", "gear"],
}


func _ready() -> void:
	get_window().theme = UI.theme()
	Sfx.init(self)
	Online.boot(self)
	Profile.load_data()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot_dir = a.substr(7)
		if a.begins_with("--mode="):
			shot_mode = a.substr(7)
		if a == "--notch":
			UI.fake_notch = true
		if a.begins_with("--lang="):
			Profile.lang = a.substr(7)
	Tr.apply()
	Iap.boot(self)
	Native.resumed()   # kapalıyken kurulmuş bildirim gereksiz
	Native.gc_start()
	var notes := CanvasLayer.new()   # satın alma yazıları her ekranın üstünde
	notes.layer = 100
	add_child(notes)
	Iap.inst.notice.connect(func(t: String): UI.toast(notes, t))
	Iap.inst.bought.connect(func(t: String):
		Sfx.play("coin")
		UI.bought(notes, t))
	if shot_dir != "":
		Profile.diamonds = 265
		Profile.emote_pack = false
	if shot_dir == "" or shot_mode == "splash":
		Ads.boot(self)   # açılış ekranı dönerken reklam hazırlansın
		_show_splash()
	else:
		show_menu()
	if shot_dir != "" and shot_mode == "splash":
		_splash_shots()
	elif shot_dir != "" and shot_mode == "layout":
		_layout_shots()
	elif shot_dir != "" and shot_mode == "balance":
		_balance()
	elif shot_dir != "" and shot_mode == "store":
		_store_shots()
	elif shot_dir != "" and shot_mode == "previews":
		_make_previews()
	elif shot_dir != "":
		_run_shots()


## Geliştirici aracı: her oyundan HUD'suz bir önizleme karesi çeker.
func _make_previews() -> void:
	var only := OS.get_environment("SMOKE_ONLY")
	for g in MiniGames.LIST:
		if only != "" and not only.split(",").has(g.id):
			continue
		start_game(0, g.id, true)
		await _wait(7.0)
		current.hud.visible = false
		await _wait(0.1)
		await _capture(g.id)
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		Native.paused()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		Native.resumed()


func _swap(n: Node) -> void:
	if current:
		current.queue_free()
	current = n
	add_child(n)


func _show_splash() -> void:
	var sp := SPLASH.new()
	sp.done.connect(show_menu)
	_swap(sp)


## Geliştirici aracı: açılış ekranından belirli anlarda kare alır.
func _splash_shots() -> void:
	var last := 0.0
	for t in [0.5, 1.0, 1.6, 2.2, 2.8, 3.4]:
		await _wait(t - last)
		last = t
		await _capture("splash_%d" % int(t * 10))
	await _wait(1.2)
	await _capture("splash_menu")
	get_tree().quit()


func show_menu() -> void:
	Sfx.music(true)
	var m := MENU.new()
	m.play_requested.connect(_on_play)
	_swap(m)
	Ads.menu_up()   # izin pencereleri açılış ekranından sonra çıkar


## Oyundan mağazaya: emote paketi orada, elmasın nasıl kazanıldığı da yazıyor.
func _show_shop() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	if _match:
		_leave_match()
	show_menu()
	current._open_shop.call_deferred("emote")


func _on_play(look_index: int, id: String) -> void:
	_look = look_index
	if id.begins_with("lobby"):
		var parts := id.split(":")
		# Online ve arkadaş odası da 1 can ister; can maç başlarken alınır
		if shot_dir == "" and not Profile.has_heart():
			_no_heart()
			return
		_show_lobby(parts[1] if parts.size() > 1 else "online", parts[2] if parts.size() > 2 else "")
		return
	if not _pay_heart():
		return
	if id.begins_with("party"):
		_room = {}
		_party_mode = id.get_slice(":", 1) if id.contains(":") else _party_mode
		_party = []
		_party_i = 0
		_party_results.clear()
		_next_party_game()
	else:
		_party.clear()
		start_game(look_index, id)


## Can yoksa oyunu başlatmaz, ana sayfada "Canın bitti" penceresini açar.
func _pay_heart() -> bool:
	if shot_dir != "" or Profile.spend_heart():
		return true
	_no_heart()
	return false


func _no_heart() -> void:
	if current == null or not current.has_method("_open_hearts"):
		show_menu()
	current._open_hearts.call_deferred()


func _replay(look_index: int, id: String, autopilot: bool, party: bool) -> void:
	get_tree().paused = false
	if party or _pay_heart():
		start_game(look_index, id, autopilot, party)


func _show_lobby(kind: String, code := "") -> void:
	Sfx.music(true)
	var l := LOBBY.new()
	if _match:
		l.old_host = str(_match.roster[_match.boss].id)
	_room = {}
	_match = null
	l.kind = kind
	l.join_code = code
	l.back.connect(func():
		Net.close()
		show_menu())
	l.start_match.connect(_on_room_start)
	l.play_bots.connect(func():
		Net.close()
		_on_play(_look, "party:bots"))
	_swap(l)


func _on_room_start(room: Dictionary) -> void:
	Profile.settle_heart(false)   # yarıda bırakılan oyunun canı bu maça taşınmasın
	Profile.spend_heart()
	_room = room
	_start_match(room)
	_party_mode = "online" if room.get("mode", "") == "online" else "friends"
	_party = []
	_party_i = 0
	_party_results.clear()
	_party_time = 0.0
	_next_party_game()


## Odadakileri ve eklenen botları tek maça bağlar; herkes aynı oyunu canlı oynar.
func _start_match(room: Dictionary) -> void:
	var plan := Net.decode(room.get("games", []))
	_games = plan.games
	if _games.is_empty():
		_games = ["karolar"]
	var net := Net.open(str(room.id))
	var outfits := {}
	for id in net.people:
		outfits[id] = net.people[id].outfit
	_match = NetMatch.build(room, plan.bots, outfits)
	_match.send = net.say
	_match.linked = func() -> bool: return Net.inst != null and Net.inst.up()
	_match.direct = func() -> bool: return Net.inst != null and Net.inst.direct()
	net.got.connect(_match.feed)


func _rounds() -> int:
	return _games.size() if _match else 3


func _next_party_game() -> void:
	Sfx.music(true, "hazir")   # çark ve tanıtım: maç öncesi parçası
	if _match:
		# Odada tek başına kaldıysan parti orada biter
		var alone: bool = _party_i > 0 and _match.humans() < 2 and (_room.get("players", []) as Array).size() > 1
		if _match.broken or alone:
			_party_i = _rounds()
	if _party_i >= _rounds():
		_show_results()
		return
	if _match:
		_match.start_round(_party_i, MiniGames.TEAM_MODES.has(_games[_party_i]))
		if _games.size() == 1:   # oda sahibi oyunu seçti: rulet dönmez
			_party.append(_games[0])
			_show_intro(_games[0])
			return
	# Her turdan önce rulet döner ve bir oyunda durur.
	var r := ROULETTE.new()
	r.round_i = _party_i
	r.round_n = _rounds()
	r.mode_title = PARTY_MODES[_party_mode][0]
	r.mode_icon = PARTY_MODES[_party_mode][1]
	r.exclude = _party.duplicate()
	for i in _party.size():
		r.history.append({"id": _party[i], "won": _party_results[i] if i < _party_results.size() else false})
	r.autopilot = false
	if _match:
		r.note = Tr.t("%d oyuncu aynı oyunda") % _match.humans()
		r.forced = _games[_party_i]
	r.done.connect(func(gid: String):
		_party.append(gid)
		_show_intro(gid))
	_swap(r)


const INTRO_SCREEN := preload("res://scripts/game_intro.gd")


## Ruletten sonra oyunun tanıtım ekranı, ardından oyun.
func _show_intro(gid: String) -> void:
	var it := INTRO_SCREEN.new()
	it.game_id = gid
	it.round_text = Tr.t("TUR %d / %d") % [_party_i + 1, _rounds()]
	if _match:
		it.player_count = _match.roster.size()
	it.wait_time = 4.0
	it.done.connect(func(): start_game(_look, gid, shot_dir != "", true))
	_swap(it)


func _on_finished(won: bool) -> void:
	_party_time += (Time.get_ticks_msec() - _game_t0) / 1000.0
	_party_results.append(won)
	_party_i += 1
	if _match:
		if _match.broken:
			# Bağlantı koptu: can geri gelir, menüye dönülür
			Profile.settle_heart(true)
			_leave_match()
			show_menu()
			UI.toast(current._ui, "Bağlantı koptu. Canın geri verildi.")
			return
		_match.add_points(current._net_final)
	_next_party_game()


func start_game(look_index: int, id: String, autopilot := false, party := false) -> void:
	Sfx.music(true, "oyun")
	Engine.time_scale = 1.0
	get_tree().paused = false
	_game_t0 = Time.get_ticks_msec()
	if not party:
		Ads.single_started()
	# Odaya eklenen botlar orta seviyededir
	Profile.play_level = Profile.bot_level if _match == null or not party else 1
	if MiniGames.DUEL_MODES.has(id):
		start_duel(look_index, id, autopilot, party)
		current.finished.connect(_on_finished)
		return
	var g = GAMES[id].new()
	g.player_look = Plush.player_look(look_index)
	g.rival_look = _rival(look_index)
	if party and _match:
		g.net = _match
		g.player_look = _match.looks()[0]
		g.rival_look = _match.looks()[1]
	g.autopilot = autopilot
	g.game_id = id
	g.party = party
	g.exit_to_menu.connect(_leave_game.bind(party))
	g.exit_to_shop.connect(_show_shop)
	g.finished.connect(_on_finished)
	g.replay.connect(func(): _replay(look_index, id, autopilot, party))
	_swap(g)
	if party and _rounds() > 1:
		g.hud.toast(Tr.t("TUR %d / %d") % [_party_i + 1, _rounds()])


func _leave_match() -> void:
	Net.close()
	_match = null
	_room = {}


## Oyundan menüye dönüş. Tek oyunlarda her 3 oyunda bir geçiş reklamı; partiden erken çıkışta yok.
func _leave_game(party: bool) -> void:
	if _match:
		_leave_match()
	Ads.game_left()
	if not party and Ads.single_done():
		Ads.between(show_menu)
	else:
		show_menu()


## Rakip: yalnızca oyuncunun açtığı karakterlerden, kendisi hariç.
func _pick_other(look_index: int) -> Dictionary:
	var me: String = Plush.LOOKS[look_index].name
	var pool: Array = Plush.unlocked_looks().filter(func(l): return l.name != me)
	return pool.pick_random() if not pool.is_empty() else Plush.LOOKS[look_index]


func _rival(look_index: int) -> Dictionary:
	return _pick_other(look_index)


const WINNER := preload("res://scripts/winner.gd")


## Parti sonu: birinci olan peluş kürsüde dans eder.
func _show_results() -> void:
	if _match:
		_show_results_match()
		return
	var wins := _party_results.count(true)
	var place := 1 if wins >= 2 else (2 if wins == 1 else 3)
	Profile.settle_heart(place <= 2)   # partide ilk iki canını korur
	var me: Dictionary = Plush.player_look(_look)
	var others: Array = []
	for l in Plush.unlocked_looks():
		if l.name != me.name:
			others.append(l)
	others.shuffle()
	var podium: Array = [others[0], others[1]]
	podium.insert(place - 1, me)
	_present_winner(podium, place)


## Ortak maçın kürsüsü: herkes aynı puanları gördüğü için beklemeden gösterilir.
func _show_results_match() -> void:
	var list := _match.standing()
	var place := _match.place()
	var podium: Array = list.slice(0, 3).map(func(r): return _match.roster[r].look)
	if not list.slice(0, 3).has(_match.me):
		podium[2] = _match.roster[_match.me].look
	while podium.size() < 3:
		podium.append({})
	# Kazanan canını korur; 3-4 kişilik odada ikinci de korur
	Profile.settle_heart(place == 1 or (place == 2 and list.size() > 2))
	var wins := _party_results.count(true)
	_present_winner(podium, mini(place, 3))
	await Online.inst.call_rpc("submit_result", {"p_room": _room.id, "p_wins": wins, "p_time": _party_time})
	Online.inst.sync_profile()


func _present_winner(podium: Array, place: int) -> void:
	var w := WINNER.new()
	w.champion = podium[0]
	w.second = podium[1]
	w.third = podium[2]
	w.player_place = place
	w.party_ids = _party.duplicate()
	w.party_results = _party_results.duplicate()
	w.bonus = Profile.earn_diamonds(50) if place == 1 else 0
	w.trophy_delta = Profile.add_party_place(place)
	Quests.on_party(place)
	Ads.game_left()
	var ad := Ads.party_done()   # parti bitti: çıkarken geçiş reklamı gösterilsin mi
	var leave := func(then: Callable):
		if ad and Ads.may_interrupt():   # bu ekranda ödüllü reklam izlediyse çıkmaz
			Ads.between(then)
		else:
			then.call()
	if _match == null:
		w.again.connect(leave.bind(func(): _on_play(_look, "party:" + _party_mode)), CONNECT_ONE_SHOT)
	else:
		# Arkadaşlarla: aynı kişiler yeni odada buluşur; online: yeni rakip aranır
		var kind := "online" if _party_mode == "online" else ("host_again" if _match.is_boss() else "guest_again")
		w.again.connect(leave.bind(func(): _on_play(_look, "lobby:" + kind)), CONNECT_ONE_SHOT)
	w.to_menu.connect(leave.bind(func():
		_leave_match()
		show_menu()), CONNECT_ONE_SHOT)
	_swap(w)


func start_duel(look_index: int, mode_id := "mizrak", autopilot := false, party := false) -> void:
	var d := DUEL.new()
	d.party = party
	d.mode = mode_id
	d.player_look = Plush.player_look(look_index)
	d.enemy_look = _pick_other(look_index)
	if party and _match:
		d.net = _match
		d.player_look = _match.looks()[0]
		d.enemy_look = _match.looks()[1]
	d.autopilot = autopilot
	d.exit_to_menu.connect(func(): _leave_game(party))
	d.exit_to_shop.connect(_show_shop)
	_swap(d)
	d.replay.connect(func(): _replay(look_index, mode_id, autopilot, false))


func _run_shots() -> void:
	await _wait(2.0)
	await _capture("1_menu")
	for pop in ["_open_shop", "_open_settings", "_open_profile"]:
		current.call(pop)
		await _wait(0.6)
		await _capture("1b_" + pop.substr(6))
		current._ui.get_child(current._ui.get_child_count() - 1).queue_free()
		await _wait(0.2)
	if shot_mode == "ui2":
		Profile.trophies = 270
		Profile.clan = {}
		current._show(0)
		await _wait(0.8)
		await _capture("u_menu")
		current._open_settings()
		await _wait(0.6)
		await _capture("u_settings")
		current._ui.get_child(current._ui.get_child_count() - 1).queue_free()
		current._open_clan()
		await _wait(0.5)
		await _capture("u_clan_new")
		current._ui.get_child(current._ui.get_child_count() - 1).queue_free()
		Profile.clan = {"name": "Yumak Kartalları", "tag": "YUMK", "icon": "bolt", "color": Color("3a9be0"), "code": "K7M2PZ"}
		current._open_clan()
		await _wait(0.5)
		await _capture("u_clan")
		current._ui.get_child(current._ui.get_child_count() - 1).queue_free()
		current._open_profile()
		await _wait(0.5)
		await _capture("u_profile")
		current._ui.get_child(current._ui.get_child_count() - 1).queue_free()
		current._open_shop("watch")
		await _wait(0.8)
		await _capture("u_shop")
		current._ui.get_child(current._ui.get_child_count() - 1).queue_free()
		_look = 0
		_party_mode = "bots"
		_party = ["karolar"]
		_party_results = [true]
		_party_i = 1
		_next_party_game()
		await _wait(5.2)
		await _capture("u_roulette")
		_party = ["karolar", "kule", "futbol"]
		_party_results = [true, false, true]
		_show_results()
		await _wait(2.6)
		await _capture("u_winner")
		start_game(0, "mizrak", true)
		await _wait(4.0)
		await _capture("u_game")
		get_tree().quit()
		return
	if shot_mode == "shop":
		Profile.diamonds = 5000
		Profile.owned = []
		Profile.outfit = {}
		Profile.owned_looks = []
		current._open_shop("hat")
		await _wait(0.8)
		await _capture("s1_hat")
		var sh = current._ui.find_children("*", "HBoxContainer", true, false).filter(func(n): return n.has_method("_set_tab"))[0]
		for t in ["glasses", "watch", "shoes", "look"]:
			sh._set_tab(t)
			await _wait(0.6)
			await _capture("s_" + t)
		for pair in [["watch", "gulyastik"], ["hat", "tac"]]:
			sh._set_tab(pair[0])
			sh._select(pair[1])
			await _wait(0.6)
			await _capture("t_" + pair[1])
		for id in ["fotr", "riviera", "zincir", "kronograf", "altinspor"]:
			Profile.buy_item(id)
		sh._set_tab("necklace")
		sh._select("inci")
		await _wait(0.6)
		await _capture("s_tryon")
		current._ui.get_child(current._ui.get_child_count() - 1).queue_free()
		current._show(0)
		await _wait(1.0)
		await _capture("s_menu")
		current._show(9)
		await _wait(0.8)
		await _capture("s_locked")
		get_tree().quit()
		return
	if shot_mode == "walk":
		var dw = load("res://scripts/dev_walk.gd").new()
		_swap(dw)
		await _wait(2.5)
		for i in 8:
			if i == 5:
				dw.f.jump_requested = true
			await _wait(0.09 if i < 5 else 0.18)
			await _capture("f%d" % i)
		get_tree().quit()
		return
	if shot_mode == "winner":
		_look = 0
		_party = ["karolar", "kule", "futbol"]
		_party_results = [true, false, true]
		_show_results()
		for i in 4:
			await _wait([1.0, 1.6, 2.2, 1.8][i])
			await _capture("w%d" % i)
		get_tree().quit()
		return
	if shot_mode == "party":
		current._open_modes()
		await _wait(0.6)
		await _capture("2_modes")
		_look = 0
		_party_mode = "online"
		_party = ["karolar"]
		_party_results = [true]
		_party_i = 1
		_next_party_game()
		current.autopilot = false
		await _wait(1.2)
		await _capture("3_spin")
		await _wait(3.8)
		await _capture("4_landed")
		await _wait(2.5)
		await _capture("5_intro")
		await _wait(3.0)
		await _capture("6_intro_ready")
		await _wait(3.0)
		await _capture("7_game")
		get_tree().quit()
		return
	if shot_mode == "clanui":
		await Online.inst.sync_profile()
		current._open_clan()
		await _wait(1.5)
		await _capture("c0_noclan")
		current._ui.get_child(current._ui.get_child_count() - 1).queue_free()
		await Online.inst.call_rpc("create_clan", {"p_name": "Yumak Kartalları", "p_tag": "YUMK", "p_icon": "bolt", "p_color": "3a9be0"})
		current._open_clan()
		await _wait(1.5)
		await _capture("c1_clan")
		current._ui.get_child(current._ui.get_child_count() - 1).queue_free()
		current._open_leaderboard()
		await _wait(1.5)
		await _capture("c2_leader")
		current._ui.get_child(current._ui.get_child_count() - 1).queue_free()
		current._open_friends()
		await _wait(0.6)
		await _capture("c3_friends")
		get_tree().quit()
		return
	if shot_mode == "polish":
		await _polish()
		return
	if shot_mode == "smoke":
		await _smoke()
		return
	if shot_mode == "fx":
		await _shots_fx()
		return
	if GAMES.has(shot_mode):
		await _shots_game()
		return
	start_duel(0, shot_mode, true)
	await _wait(1.5)
	current.set_process(false)
	current.cam.global_position = Vector3(0, 62, 58)
	current.cam.look_at(Vector3(0, 0, 0))
	await _wait(0.5)
	await _capture("1c_overview")
	current.set_process(true)
	get_tree().create_timer(9.0, true, false, true).timeout.connect(func():
		current._on_buy())
	get_tree().create_timer(14.0, true, false, true).timeout.connect(func():
		current.player.show_emote("haha"))
	get_tree().create_timer(23.5, true, false, true).timeout.connect(func():
		current.hud._toggle_pause())
	var t := 0.0
	var n := 2
	for wait in [1.2, 1.0, 1.5, 3.0, 3.0, 1.5, 3.8, 2.0, 4.0, 4.0]:
		await _wait(wait)
		t += wait
		await _capture("%d_duel_%ds" % [n, int(t)])
		n += 1
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shot_dir.path_join(name + ".png"))
	print("shot ", name)


func _shots_game() -> void:
	current._open_picker()
	await _wait(0.8)
	await _capture("1d_picker")
	start_game(0, shot_mode, true)
	var t := 0.0
	var n := 2
	for wait in [1.0, 2.5, 3.0, 4.0, 5.0, 6.0, 8.0, 10.0]:
		await _wait(wait)
		t += wait
		await _capture("%d_game_%ds" % [n, int(t)])
		n += 1
	get_tree().quit()


## Geliştirici aracı: mızrak atışı, isabet ve patlama karelerini sırayla çeker.
## Süre yerine fizik karesi sayar (yavaş render'da da aynı sonucu verir).
func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shots_fx() -> void:
	start_duel(0, "mizrak", false)
	var d = current
	d.freeze_enemy = true
	while d.phase != d.Phase.FIGHT:
		await get_tree().physics_frame
	await _frames(40)
	var n := 0
	for throw in 2:
		# Rakibi oyuncunun tam önüne, 7 m uzağa koy
		var p: Vector3 = d.player.center()
		var fwd: Vector3 = d.player.face_dir
		d.enemy.torso.global_position = p + fwd * 7.0
		d.enemy.torso.linear_velocity = Vector3.ZERO
		await _frames(20)
		d.player.request_attack()
		for i in 14:
			await _frames(3)
			await _capture("fx%02d" % n)
			n += 1
		await _frames(40)
	for i in 8:
		await _frames(4)
		await _capture("fx%02d" % n)
		n += 1
	get_tree().quit()


## Duman testi: her mini oyunu başlatır, biraz oynatır, süreyi bitirir ve
## parti akışının (finished -> sonraki ekran) çalıştığını doğrular.
## Çalıştır: godot -- --shot=<klasör> --mode=smoke   (hatalar "SMOKE FAIL" olarak yazılır)
func _smoke() -> void:
	var fails := 0
	var only := OS.get_environment("SMOKE_ONLY")
	for g in MiniGames.LIST:
		if only != "" and not only.split(",").has(g.id):
			continue
		_party = []
		_party_results.clear()
		_party_i = 0
		start_game(0, g.id, true, true)
		var node = current
		await _frames(180)
		if not is_instance_valid(node) or node != current:
			print("SMOKE FAIL ", g.id, ": oyun erken kapandı")
			fails += 1
			continue
		await _capture("smoke_" + g.id)
		var got := [false]
		if node.has_signal("finished"):
			node.finished.connect(func(_w): got[0] = true)
		if node.has_method("_win_round") and node.get("mode") == "mizrak":
			node.p_wins = 1   # 3'te 2 düello: bir raunt daha kazanınca maç biter
			node._win_round(true)
		elif node.has_method("_time_up"):
			node._time_up()
		elif "round_left" in node:
			node.round_left = 0.01
		await _frames(420)
		if not got[0]:
			print("SMOKE FAIL ", g.id, ": finished sinyali gelmedi")
			fails += 1
		else:
			print("SMOKE OK ", g.id)
	print("SMOKE DONE fails=", fails)
	get_tree().quit(fails)


## Geliştirici aracı: App Store görüntüleri. Çalıştır (iPhone 6.9"):
## STORE_SIZE=2868x1320 godot -- --shot=<klasör> --mode=store --lang=en
## iPad 13": STORE_SIZE=2752x2064. STORE_ONLY=futbol,menu ile seçilir.
## Profil dosyasını değiştirir; önce user://profile.cfg yedeklenmeli.
func _store_shots() -> void:
	# Kenarlıksız pencere: Windows boyutu ekrana sığdırmaya çalışmasın
	var wh := OS.get_environment("STORE_SIZE").split("x")
	if wh.size() == 2:
		get_window().borderless = true
		get_window().size = Vector2i(int(wh[0]), int(wh[1]))
		get_window().position = Vector2i.ZERO
	var only := OS.get_environment("STORE_ONLY")
	var want := func(k: String) -> bool: return only == "" or only.split(",").has(k)
	Profile.emote_pack = true
	Profile.diamonds = 20000
	for id in ["fotr", "riviera", "zincir", "kronograf", "altinspor"]:
		Profile.buy_item(id)
	Profile.diamonds = 1250
	Profile.trophies = 270
	show_menu()
	await _wait(2.0)
	if want.call("menu"):
		await _capture("menu")
	if want.call("shop"):
		current._open_shop("watch")
		await _wait(3.0)
		await _capture("shop")
	_party_mode = "bots"
	if want.call("roulette"):
		_party = ["karolar"]
		_party_results = [true]
		_party_i = 1
		_next_party_game()
		await _wait(5.2)
		await _capture("roulette")
	if want.call("winner"):
		_party = ["karolar", "kule", "futbol"]
		_party_results = [true, false, true]
		_show_results()
		await _wait(2.2)
		for i in 5:
			await _wait(0.4)
			await _capture("winner_%d" % i)
	for g in ["mizrak", "futbol", "kule", "ralli", "saklambac", "makasci", "sis", "ponpon"]:
		if not want.call(g):
			continue
		start_game(0, g, true)
		await _wait(6.0)
		for i in 4:
			await _wait(2.0)
			await _capture("%s_%d" % [g, i])
	get_tree().quit()


## Geliştirici aracı: farklı ekran oranlarında ana ekranlar (--resolution ile).
func _layout_shots() -> void:
	await _wait(1.5)
	await _capture("l1_menu")
	current.call("_open_shop")
	await _wait(0.8)
	await _capture("l2_shop")
	show_menu()
	await _wait(0.5)
	var it := INTRO_SCREEN.new()
	it.game_id = "boling"
	it.round_text = "TUR 1 / 3"
	it.wait_time = 60.0
	_swap(it)
	await _wait(2.0)
	await _capture("l3_intro")
	start_game(0, "yumaksavasi", true, false)
	await _wait(6.0)
	await _capture("l4_hud")
	get_tree().quit()


func _is_over(node: Node) -> bool:
	if node is MiniGame:
		return node.phase == MiniGame.Phase.OVER
	return node.get("phase") == 3   # düello: MATCH_OVER


## Geliştirici aracı: denge ölçümü. Oyuncu da bot (autopilot) oynar; her oyun
## BAL_RUNS kez sonuna kadar oynatılır, kazanma ve madalya dağılımı yazılır.
## Çalıştır: godot --headless --fixed-fps 60 -- --shot=<klasör> --mode=balance
## (BAL_ONLY=boling,ip ile oyun seçilir)
func _balance() -> void:
	var only := OS.get_environment("BAL_ONLY")
	var runs := int(OS.get_environment("BAL_RUNS")) if OS.get_environment("BAL_RUNS") != "" else 4
	var saved_m: Dictionary = Profile.medals.duplicate()
	var saved_d := Profile.diamonds
	for g in MiniGames.LIST:
		if only != "" and not only.split(",").has(g.id):
			continue
		var wins := 0
		var tiers := [0, 0, 0, 0]
		var lens := 0.0
		for r in runs:
			var w0 := Profile.wins
			start_game(0, g.id, true, false)
			var node = current
			var fr := 0
			while is_instance_valid(node) and not _is_over(node) and fr < 60 * 200:
				await get_tree().process_frame
				fr += 1
			if not is_instance_valid(node):
				continue
			wins += Profile.wins - w0
			var m: int = node.get("medal") if node.get("medal") != null else -1
			tiers[m if m >= 0 else 3] += 1
			lens += fr / 60.0
		print("BALANCE %s kazan=%d/%d altın=%d gümüş=%d bronz=%d yok=%d ort_süre=%.0fs" % [g.id, wins, runs, tiers[0], tiers[1], tiers[2], tiers[3], lens / maxf(runs, 1)])
	Profile.medals = saved_m
	Profile.diamonds = saved_d
	Profile.save()
	get_tree().quit(0)


## Geliştirici aracı: klan amblemi, geri sayım/BAŞLA efektleri ve şampiyon ekranı.
func _polish() -> void:
	Profile.clan = {}
	current._open_clan()
	await _wait(0.8)
	await _capture("p1_clan_create")
	current._ui.get_child(current._ui.get_child_count() - 1).queue_free()
	Profile.clan = {"name": "Yumak Kartalları", "tag": "YUMK", "icon": "bolt", "color": Color("3a9be0"), "code": "K7M2PZ"}
	current._open_clan()
	await _wait(0.8)
	await _capture("p2_clan_view")
	current._ui.get_child(current._ui.get_child_count() - 1).queue_free()
	start_game(0, "karolar", true, true)
	var g = current
	var seen := ""
	var n := 0
	while n < 5 and g.phase != 1:
		await get_tree().physics_frame
		var t: String = g.hud._banner.text
		if t != seen and t in ["3", "2", "1"]:
			seen = t
			await _frames(5)
			await _capture("p3_count_" + t)
			n += 1
	while g.phase != 1:
		await get_tree().physics_frame
	await _frames(6)
	await _capture("p4_go")
	_look = 0
	_party = ["karolar", "kule", "futbol"]
	_party_results = [true, false, true]
	_show_results()
	await _wait(2.6)
	await _capture("p5_winner")
	get_tree().quit()

