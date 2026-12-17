extends Node3D
## Ana menü: yün minder üstünde dönen 3D karakter + karakter seçimi.

signal play_requested(look_index: int)

const HUD := preload("res://scripts/hud.gd")

var index := 0
var _display: Node3D
var _name: Label


func _ready() -> void:
	Arena.build_environment(self)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(80, 80)
	Plush.add_mesh(self, floor_mesh, Plush.wool(Color(0.5, 0.72, 0.42), 1.5, 0.0, 0.25), Vector3(0, -1.6, 0))
	# Minder
	Plush.add_mesh(self, Plush.cylinder(1.5, 0.5), Plush.wool(Color(0.93, 0.4, 0.62), 5.0), Vector3(0, -1.75, 0))
	var tor := TorusMesh.new()
	tor.inner_radius = 1.35
	tor.outer_radius = 1.75
	Plush.add_mesh(self, tor, Plush.wool(Color(0.98, 0.62, 0.24), 6.0), Vector3(0, -1.55, 0))

	var cam := Camera3D.new()
	cam.position = Vector3(1.3, 0.4, 5.2)
	add_child(cam)
	cam.look_at(Vector3(1.3, -0.1, 0))

	_build_ui()
	_show(0)


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)

	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	col.offset_left = -560
	col.offset_right = -60
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 16)
	root.add_child(col)

	for t in [["EMO", 110, HUD.ACCENT], ["Mini Oyunlar", 54, Color.WHITE]]:
		var l := Label.new()
		l.text = t[0]
		l.label_settings = HUD.label_settings(t[1], t[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	var prev := _btn("  <  ", 40)
	prev.pressed.connect(func(): _show(index - 1))
	_name = Label.new()
	_name.label_settings = HUD.label_settings(46)
	_name.custom_minimum_size = Vector2(240, 0)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var next := _btn("  >  ", 40)
	next.pressed.connect(func(): _show(index + 1))
	row.add_child(prev)
	row.add_child(_name)
	row.add_child(next)
	col.add_child(row)

	var play := _btn("  OYNA: Yün Düellosu  ", 40)
	play.pressed.connect(func(): play_requested.emit(index))
	col.add_child(play)

	var soon := Label.new()
	soon.text = "Yakında: Yumak Futbolu / Örgü Yarışı / Halıdan Düşme"
	soon.label_settings = HUD.label_settings(22, Color(1, 1, 1, 0.85))
	soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(soon)


func _btn(text: String, size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	return b


func _show(i: int) -> void:
	index = wrapi(i, 0, Plush.LOOKS.size())
	if _display:
		_display.queue_free()
	_display = Node3D.new()
	_display.position = Vector3(-0.6, 0, 0)
	add_child(_display)
	var look: Dictionary = Plush.LOOKS[index]
	Plush.build_body(_display, look)
	Plush.build_display_limbs(_display, look)
	_display.rotation.y = PI + 0.5
	_name.text = look.name


func _process(delta: float) -> void:
	if _display:
		_display.rotation.y += delta * 0.6
