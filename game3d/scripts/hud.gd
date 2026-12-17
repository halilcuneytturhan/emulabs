extends CanvasLayer
## Düello arayüzü: canlar, skor, büyük yazılar, sanal joystick ve butonlar.

signal jump_pressed
signal attack_pressed
signal restart_pressed
signal menu_pressed

const DARK := Color(0.11, 0.09, 0.19)
const ACCENT := Color(1.0, 0.79, 0.3)

var stick: VirtualStick
var _p_hp: Hearts
var _e_hp: Hearts
var _score: Label
var _banner: Label
var _end_box: HBoxContainer
var _controls: Control


static func label_settings(size: int, color := Color.WHITE) -> LabelSettings:
	var ls := LabelSettings.new()
	ls.font_size = size
	ls.font_color = color
	ls.outline_size = max(6, size / 5)
	ls.outline_color = DARK
	return ls


func setup(player_look: Dictionary, enemy_look: Dictionary) -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Üst bar
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 30
	top.offset_right = -30
	top.offset_top = 18
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)

	var close := Button.new()
	close.text = "  X  "
	close.add_theme_font_size_override("font_size", 28)
	close.pressed.connect(func(): menu_pressed.emit())
	top.add_child(close)

	var left := _panel("Sen", player_look.color, false)
	_p_hp = left.get_meta("hearts")
	top.add_child(left)

	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_BEGIN
	_score = Label.new()
	_score.label_settings = label_settings(52)
	_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(_score)
	var bo := Label.new()
	bo.text = "3'te 2"
	bo.label_settings = label_settings(26, ACCENT)
	bo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(bo)
	top.add_child(mid)

	var right := _panel(enemy_look.name, enemy_look.color, true)
	_e_hp = right.get_meta("hearts")
	top.add_child(right)

	# Büyük yazı
	_banner = Label.new()
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	_banner.label_settings = label_settings(110, ACCENT)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_banner)

	# Maç sonu butonları
	_end_box = HBoxContainer.new()
	_end_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_end_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_end_box.offset_top = -170
	_end_box.offset_bottom = -80
	_end_box.add_theme_constant_override("separation", 40)
	_end_box.visible = false
	for pair in [["  Tekrar  ", restart_pressed], ["  Menü  ", menu_pressed]]:
		var b := Button.new()
		b.text = pair[0]
		b.add_theme_font_size_override("font_size", 40)
		var sig: Signal = pair[1]
		b.pressed.connect(func(): sig.emit())
		_end_box.add_child(b)
	root.add_child(_end_box)

	# Dokunmatik kontroller
	_controls = Control.new()
	_controls.set_anchors_preset(Control.PRESET_FULL_RECT)
	_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_controls)
	stick = VirtualStick.new()
	stick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	stick.offset_left = 40
	stick.offset_top = -290
	stick.offset_right = 290
	stick.offset_bottom = -40
	_controls.add_child(stick)
	var jump := TouchBtn.new("ZIPLA", Color(1, 1, 1, 0.85), 70.0)
	jump.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	jump.offset_left = -400
	jump.offset_top = -190
	jump.offset_right = -250
	jump.offset_bottom = -40
	jump.pressed.connect(func(): jump_pressed.emit())
	_controls.add_child(jump)
	var atk := TouchBtn.new("SALDIR", Color(0.93, 0.37, 0.55, 0.92), 95.0)
	atk.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	atk.offset_left = -240
	atk.offset_top = -250
	atk.offset_right = -40
	atk.offset_bottom = -50
	atk.pressed.connect(func(): attack_pressed.emit())
	_controls.add_child(atk)

	set_score(0, 0)
	set_hp(3, 3)


func _panel(title: String, color: Color, align_end: bool) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_BEGIN
	var l := Label.new()
	l.text = title
	l.label_settings = label_settings(34)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if align_end else HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(l)
	var h := Hearts.new()
	h.color = color
	h.align_end = align_end
	h.custom_minimum_size = Vector2(0, 44)
	box.add_child(h)
	box.set_meta("hearts", h)
	return box


func set_score(p: int, e: int) -> void:
	_score.text = "%d - %d" % [p, e]


func set_hp(p: int, e: int) -> void:
	_p_hp.value = p
	_e_hp.value = e
	_p_hp.queue_redraw()
	_e_hp.queue_redraw()


func show_banner(text: String) -> void:
	_banner.text = text
	_banner.scale = Vector2.ONE * 1.4
	_banner.pivot_offset = _banner.size / 2.0
	var tw := create_tween()
	tw.tween_property(_banner, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func show_end(visible_: bool) -> void:
	_end_box.visible = visible_
	_controls.visible = not visible_


## Kalp şeklinde can göstergesi.
class Hearts extends Control:
	var value := 3
	var color := Color.RED
	var align_end := false

	func _draw() -> void:
		var r := 11.0
		for i in 3:
			var x := (size.x - (i + 1) * 46.0 + 23.0) if align_end else (23.0 + i * 46.0)
			var c := Vector2(x, 22)
			var col := color if i < value else Color(0, 0, 0, 0.3)
			var pts := PackedVector2Array([c + Vector2(-r * 1.9, -2), c + Vector2(r * 1.9, -2), c + Vector2(0, r * 1.9)])
			for pass_ in 2:
				var grow := 3.0 if pass_ == 0 else 0.0
				var cc := Color(0.11, 0.09, 0.19) if pass_ == 0 else col
				draw_circle(c + Vector2(-r, -4), r + grow, cc)
				draw_circle(c + Vector2(r, -4), r + grow, cc)
				var p2 := PackedVector2Array()
				for p in pts:
					p2.append(c + (p - c) * (1.0 + grow / 18.0))
				draw_colored_polygon(p2, cc)


## Sanal joystick (dokunmatik + fare).
class VirtualStick extends Control:
	var vector := Vector2.ZERO
	var _touch := -2
	var _knob := Vector2.ZERO

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			if event.pressed and _touch == -2:
				_touch = event.index
				_set_knob(event.position)
			elif not event.pressed and event.index == _touch:
				_release()
		elif event is InputEventScreenDrag and event.index == _touch:
			_set_knob(event.position)
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_touch = -1
				_set_knob(event.position)
			elif _touch == -1:
				_release()
		elif event is InputEventMouseMotion and _touch == -1:
			_set_knob(event.position)
		accept_event()

	func _set_knob(p: Vector2) -> void:
		var c := size / 2.0
		var r := size.x * 0.4
		_knob = (p - c).limit_length(r)
		vector = Vector2(_knob.x, -_knob.y) / r
		queue_redraw()

	func _release() -> void:
		_touch = -2
		_knob = Vector2.ZERO
		vector = Vector2.ZERO
		queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		draw_circle(c, size.x * 0.46, Color(0.11, 0.09, 0.19, 0.35))
		draw_arc(c, size.x * 0.46, 0, TAU, 48, Color(1, 1, 1, 0.7), 4.0)
		draw_circle(c + _knob, size.x * 0.2, Color(1, 1, 1, 0.9))
		draw_arc(c + _knob, size.x * 0.2, 0, TAU, 32, Color(0.11, 0.09, 0.19), 4.0)


## Yuvarlak dokunmatik buton.
class TouchBtn extends Control:
	signal pressed
	var text := ""
	var color := Color.WHITE
	var radius := 70.0
	var _down := false

	func _init(p_text: String, p_color: Color, p_radius: float) -> void:
		text = p_text
		color = p_color
		radius = p_radius

	func _gui_input(event: InputEvent) -> void:
		var down_now := _down
		if event is InputEventScreenTouch:
			down_now = event.pressed
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			down_now = event.pressed
		if down_now and not _down:
			pressed.emit()
		if down_now != _down:
			_down = down_now
			queue_redraw()
		accept_event()

	func _draw() -> void:
		var c := size / 2.0
		var r := radius * (0.92 if _down else 1.0)
		draw_circle(c, r + 4, Color(0.11, 0.09, 0.19))
		draw_circle(c, r, color)
		var font := ThemeDB.fallback_font
		var fs := int(radius * 0.36)
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, c + Vector2(-w / 2.0, fs * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
			Color(0.11, 0.09, 0.19))
