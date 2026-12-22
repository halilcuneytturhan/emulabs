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
	"ponpon": preload("res://scripts/game_blaster.gd"),
	"makasci": preload("res://scripts/game_mystery.gd"),
	"kule": preload("res://scripts/game_tower.gd"),
	"kalkan": preload("res://scripts/game_shield.gd"),
}

var current: Node
var shot_dir := ""
var shot_mode := "mizrak"
var _look := 0
var _party: Array = []
var _party_i := 0
var _party_results: Array = []
var _party_mode := "bots"
const ROULETTE := preload("res://scripts/roulette.gd")
const PARTY_MODES := {
	"online": ["ONLINE", "star"],
	"friends": ["ARKADAŞLARLA", "person"],
	"bots": ["BOTLARA KARŞI", "gear"],
}


func _ready() -> void:
	get_window().theme = UI.theme()
	Sfx.init(self)
	Profile.load_data()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot_dir = a.substr(7)
		if a.begins_with("--mode="):
			shot_mode = a.substr(7)
	if shot_dir != "":
		Profile.diamonds = 265
		Profile.emote_pack = false
	show_menu()
	if shot_dir != "" and shot_mode == "previews":
		_make_previews()
	elif shot_dir != "":
		_run_shots()


## Geliştirici aracı: her oyundan HUD'suz bir önizleme karesi çeker.
func _make_previews() -> void:
	for g in MiniGames.LIST:
		start_game(0, g.id, true)
		await _wait(7.0)
		current.hud.visible = false
		await _wait(0.1)
		await _capture(g.id)
	get_tree().quit()


func _swap(n: Node) -> void:
	if current:
		current.queue_free()
	current = n
	add_child(n)


func show_menu() -> void:
	Sfx.music("menu")
	var m := MENU.new()
	m.play_requested.connect(_on_play)
	_swap(m)


func _on_play(look_index: int, id: String) -> void:
	_look = look_index
	if id.begins_with("party"):
		_party_mode = id.get_slice(":", 1) if id.contains(":") else _party_mode
		_party = []
		_party_i = 0
		_party_results.clear()
		_next_party_game()
	else:
		_party.clear()
		start_game(look_index, id)


func _next_party_game() -> void:
	if _party_i >= 3:
		_show_results()
		return
	# Her turdan önce rulet döner ve bir oyunda durur.
	var r := ROULETTE.new()
	r.round_i = _party_i
	r.round_n = 3
	r.mode_title = PARTY_MODES[_party_mode][0]
	r.mode_icon = PARTY_MODES[_party_mode][1]
	r.exclude = _party.duplicate()
	for i in _party.size():
		r.history.append({"id": _party[i], "won": _party_results[i] if i < _party_results.size() else false})
	r.autopilot = false
	r.done.connect(func(gid: String):
		_party.append(gid)
		_show_intro(gid))
	_swap(r)


const INTRO_SCREEN := preload("res://scripts/game_intro.gd")


## Ruletten sonra oyunun tanıtım ekranı, ardından oyun.
func _show_intro(gid: String) -> void:
	var it := INTRO_SCREEN.new()
	it.game_id = gid
	it.round_text = "TUR %d / 3" % (_party_i + 1)
	it.wait_time = 6.0
	it.done.connect(func(): start_game(_look, gid, shot_dir != "", true))
	_swap(it)


func _on_finished(won: bool) -> void:
	Profile.add_diamonds(MiniGames.MEDAL_REWARD[0 if won else 2])
	_party_results.append(won)
	_party_i += 1
	_next_party_game()


func start_game(look_index: int, id: String, autopilot := false, party := false) -> void:
	Sfx.music("oyun")
	Engine.time_scale = 1.0
	get_tree().paused = false
	if MiniGames.DUEL_MODES.has(id):
		start_duel(look_index, id, autopilot)
		current.party = party
		current.finished.connect(_on_finished)
		return
	var g = GAMES[id].new()
	g.player_look = Plush.player_look(look_index)
	g.rival_look = _rival(look_index)
	g.autopilot = autopilot
	g.party = party
	g.exit_to_menu.connect(show_menu)
	g.finished.connect(_on_finished)
	g.replay.connect(func(): start_game(look_index, id, autopilot))
	_swap(g)
	if party:
		g.hud.toast("TUR %d / 3" % (_party_i + 1))


func _rival(look_index: int) -> Dictionary:
	var others := range(Plush.LOOKS.size())
	others.erase(look_index)
	return Plush.LOOKS[others.pick_random()]


const WINNER := preload("res://scripts/winner.gd")


## Parti sonu: birinci olan peluş kürsüde dans eder.
func _show_results() -> void:
	Sfx.music("menu")
	var wins := _party_results.count(true)
	var place := 1 if wins >= 2 else (2 if wins == 1 else 3)
	var me: Dictionary = Plush.player_look(_look)
	var others: Array = []
	for l in Plush.LOOKS:
		if l.name != me.name:
			others.append(l)
	others.shuffle()
	var podium: Array = [others[0], others[1]]
	podium.insert(place - 1, me)
	var w := WINNER.new()
	w.champion = podium[0]
	w.second = podium[1]
	w.third = podium[2]
	w.player_place = place
	w.party_ids = _party.duplicate()
	w.party_results = _party_results.duplicate()
	w.bonus = 100 if place == 1 else 0
	w.trophy_delta = Profile.add_party_place(place)
	if w.bonus > 0:
		Profile.add_diamonds(w.bonus)
	w.again.connect(func(): _on_play(_look, "party:" + _party_mode))
	w.to_menu.connect(show_menu)
	_swap(w)


## Eski sonuç listesi (kullanılmıyor).
func _show_results_list() -> void:
	var layer := Node.new()
	_swap(layer)
	var cl := CanvasLayer.new()
	layer.add_child(cl)
	var bg := UI.background()
	cl.add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.add_theme_constant_override("separation", 18)
	cl.add_child(v)
	var wins := _party_results.count(true)
	var head := UI.label("PARTİ BİTTİ!", 72, UI.GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	for i in _party.size():
		var row := PanelContainer.new()
		var won: bool = _party_results[i] if i < _party_results.size() else false
		var bx := UI.box(Color("2b1d1d"), 22, 6, (UI.MINT if won else UI.RED).darkened(0.3))
		bx.set_border_width_all(3)
		bx.content_margin_left = 24
		bx.content_margin_right = 24
		row.add_theme_stylebox_override("panel", bx)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 20)
		var g := MiniGames.info(_party[i])
		h.add_child(UI.icon_view(g.icon, 56, g.color))
		var nl := UI.label(g.name.to_upper(), 34)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.custom_minimum_size.x = 420
		h.add_child(nl)
		h.add_child(UI.label("KAZANDIN" if won else "KAYBETTİN", 30, UI.MINT if won else Color("ff8a80")))
		row.add_child(h)
		v.add_child(row)
	var total := UI.label("%d / %d GALİBİYET%s" % [wins, _party.size(), "  ·  ŞAMPİYON!" if wins >= 2 else ""], 40, Color.WHITE)
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(total)
	if wins >= 2:
		Profile.add_diamonds(100)
		var bonus := UI.label("+100 elmas parti bonusu", 28, UI.GOLD)
		bonus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(bonus)
	var br := HBoxContainer.new()
	br.alignment = BoxContainer.ALIGNMENT_CENTER
	br.add_theme_constant_override("separation", 30)
	var again := UI.button("YENİ PARTİ", UI.MINT, Color("1e4a3c"), "", "", 40)
	again.pressed.connect(func(): _on_play(_look, "party:" + _party_mode))
	br.add_child(again)
	var menu := UI.button("MENÜ", UI.CREAM, UI.DARK, "", "", 40)
	menu.pressed.connect(show_menu)
	br.add_child(menu)
	v.add_child(br)


func start_duel(look_index: int, mode_id := "mizrak", autopilot := false) -> void:
	var d := DUEL.new()
	d.mode = mode_id
	d.player_look = Plush.player_look(look_index)
	var others := range(Plush.LOOKS.size())
	others.erase(look_index)
	d.enemy_look = Plush.LOOKS[others.pick_random()]
	d.autopilot = autopilot
	d.exit_to_menu.connect(show_menu)
	_swap(d)
	d.replay.connect(func(): start_game(look_index, mode_id, autopilot))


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
		for pair in [["hat", "kulaklik"], ["glasses", "yildizgozluk"], ["shoes", "kirmizibot"]]:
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
