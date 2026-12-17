extends Node
## Sahne yöneticisi: menü <-> düello.
## Test için: godot -- --shot=<klasör> ekran görüntüleri alıp çıkar.

const MENU := preload("res://scripts/menu.gd")
const DUEL := preload("res://scripts/duel.gd")

var current: Node
var shot_dir := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot_dir = a.substr(7)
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


func start_duel(look_index: int, autopilot := false) -> void:
	var d := DUEL.new()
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
	start_duel(0, true)
	var t := 0.0
	var n := 2
	for wait in [1.0, 3.5, 2.0, 2.0, 2.0, 3.0, 3.0, 4.0, 4.0]:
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
