extends Node
## Sahne yöneticisi: menü <-> düello.
## Test için: godot -- --shot=<klasör> ekran görüntüleri alıp çıkar.

const MENU := preload("res://scripts/menu.gd")
const DUEL := preload("res://scripts/duel.gd")

var current: Node
var shot_dir := ""
var shot_mode := "mizrak"


func _ready() -> void:
	get_window().theme = UI.theme()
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
	if shot_dir != "":
		_run_shots()


func _swap(n: Node) -> void:
	if current:
		current.queue_free()
	current = n
	add_child(n)


func show_menu() -> void:
	var m := MENU.new()
	m.play_requested.connect(start_duel)
	_swap(m)


func start_duel(look_index: int, mode_id := "mizrak", autopilot := false) -> void:
	var d := DUEL.new()
	d.mode = mode_id
	d.player_look = Plush.LOOKS[look_index]
	var others := range(Plush.LOOKS.size())
	others.erase(look_index)
	d.enemy_look = Plush.LOOKS[others.pick_random()]
	d.autopilot = autopilot
	d.exit_to_menu.connect(show_menu)
	_swap(d)


func _run_shots() -> void:
	await _wait(2.0)
	await _capture("1_menu")
	current._open_shop()
	await _wait(0.8)
	await _capture("1b_shop")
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
