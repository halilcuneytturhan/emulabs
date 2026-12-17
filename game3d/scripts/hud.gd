extends CanvasLayer
## Düello arayüzü: "Kırmızı vs Mavi" başlığı, mod adı, skor, raunt/süre,
## geri sayım, canlar, sol altta elmas + emote paketi (veya Satın Al),
## sanal joystick ve butonlar.

signal jump_pressed
signal attack_pressed
signal restart_pressed
signal menu_pressed
signal emote_pressed(name: String)
signal buy_pressed

const DARK := Color(0.11, 0.09, 0.19)
const ACCENT := Color(1.0, 0.79, 0.3)

var stick: VirtualStick
var _root: Control
var _p_hp: Hearts
var _e_hp: Hearts
var _score: Label
var _round: Label
var _timer: Label
var _banner: Label
var _hint: Label
var _gems: Label
var _shop_box: Control
var _end_box: HBoxContainer
var _controls: Control


static func label_settings(size: int, color := Color.WHITE) -> LabelSettings:
	return UI.ls(size, color)


func setup(player_look: Dictionary, enemy_look: Dictionary, mode_name: String) -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# --- Üst orta: Kırmızı vs Mavi / mod / skor
	var center := VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER_TOP)
	center.grow_horizontal = Control.GROW_DIRECTION_BOTH
	center.offset_top = 8
	center.add_theme_constant_override("separation", -8)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vs := HBoxContainer.new()
	vs.alignment = BoxContainer.ALIGNMENT_CENTER
	vs.add_theme_constant_override("separation", 18)
	vs.add_child(UI.label("Kırmızı", 50, UI.RED))
	vs.add_child(UI.label("vs", 40))
	vs.add_child(UI.label("Mavi", 50, UI.BLUE))
	center.add_child(vs)
	var mode := UI.label(mode_name, 34)
	mode.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(mode)
	_score = UI.label("", 40, ACCENT)
	_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(_score)
	_root.add_child(center)

	# --- Sol üst: çıkış + oyuncu
	var left := HBoxContainer.new()
	left.set_anchors_preset(Control.PRESET_TOP_LEFT)
	left.offset_left = 24
	left.offset_top = 20
	left.add_theme_constant_override("separation", 16)
	var close := UI.button("X", UI.CREAM, UI.DARK, "", "", 26)
	close.custom_minimum_size = Vector2(64, 64)
	close.pressed.connect(func(): menu_pressed.emit())
	left.add_child(close)
	var lp := _panel("%s (Sen)" % player_look.name, player_look.color, UI.RED, false)
	_p_hp = lp.get_meta("hearts")
	left.add_child(lp)
	_root.add_child(left)

	# --- Sağ üst: raunt, süre, rakip
	var right := VBoxContainer.new()
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.offset_right = -24
	right.offset_top = 14
	right.alignment = BoxContainer.ALIGNMENT_BEGIN
	right.add_theme_constant_override("separation", -6)
	_round = UI.label("", 30)
	_round.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(_round)
	_timer = UI.label("", 26, Color(1, 1, 1, 0.9))
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(_timer)
	var rp := _panel(enemy_look.name, enemy_look.color, UI.BLUE, true)
	_e_hp = rp.get_meta("hearts")
	right.add_child(rp)
	_root.add_child(right)

	# --- Ortadaki büyük yazı + ipucu
	_banner = Label.new()
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	_banner.label_settings = UI.ls(130, Color.WHITE)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_banner)
	_hint = UI.label("", 32)
	_hint.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.offset_top = 210
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_hint)

	# --- Maç sonu
	_end_box = HBoxContainer.new()
	_end_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_end_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_end_box.offset_top = -190
	_end_box.offset_bottom = -70
	_end_box.add_theme_constant_override("separation", 40)
	_end_box.visible = false
	var again := UI.button("TEKRAR", UI.MINT, Color("1e4a3c"), "", "", 40)
	again.pressed.connect(func(): restart_pressed.emit())
	var menu := UI.button("MENÜ", UI.CREAM, UI.DARK, "", "house", 40)
	menu.pressed.connect(func(): menu_pressed.emit())
	_end_box.add_child(again)
	_end_box.add_child(menu)
	_root.add_child(_end_box)

	# --- Dokunmatik kontroller
	_controls = Control.new()
	_controls.set_anchors_preset(Control.PRESET_FULL_RECT)
	_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_controls)
	stick = VirtualStick.new()
	stick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	stick.offset_left = 40
	stick.offset_top = -280
	stick.offset_right = 280
	stick.offset_bottom = -40
	_controls.add_child(stick)
	var jump := TouchBtn.new("ZIPLA", Color(1, 1, 1, 0.85), 66.0)
	jump.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	jump.offset_left = -390
	jump.offset_top = -180
	jump.offset_right = -250
	jump.offset_bottom = -40
	jump.pressed.connect(func(): jump_pressed.emit())
	_controls.add_child(jump)
	var atk := TouchBtn.new("SALDIR", Color(0.93, 0.37, 0.55, 0.92), 92.0)
	atk.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	atk.offset_left = -234
	atk.offset_top = -244
	atk.offset_right = -40
	atk.offset_bottom = -50
	atk.pressed.connect(func(): attack_pressed.emit())
	_controls.add_child(atk)

	# --- Sol alt (joystick'in üstü): elmas + emote paketi / Satın Al
	var shop := VBoxContainer.new()
	shop.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	shop.offset_left = 300
	shop.offset_top = -200
	shop.offset_bottom = -30
	shop.alignment = BoxContainer.ALIGNMENT_END
	shop.add_theme_constant_override("separation", 6)
	var gem_row := HBoxContainer.new()
	gem_row.add_theme_constant_override("separation", 10)
	gem_row.add_child(Pixel.rect(Pixel.icon("gem"), 44))
	_gems = UI.label("", 44)
	gem_row.add_child(_gems)
	shop.add_child(gem_row)
	_shop_box = HBoxContainer.new()
	_shop_box.add_theme_constant_override("separation", 8)
	shop.add_child(_shop_box)
	_controls.add_child(shop)
	refresh_shop()

	set_score(0, 0)
	set_hp(3, 3)


func _panel(title: String, color: Color, team: Color, align_end: bool) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_BEGIN
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UI.label(title, 30, team.lightened(0.35))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if align_end else HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(l)
	var h := Hearts.new()
	h.color = color
	h.align_end = align_end
	h.custom_minimum_size = Vector2(150, 44)
	box.add_child(h)
	box.set_meta("hearts", h)
	return box


## Paket varsa emote butonlarını, yoksa "Satın Al · fiyat 200" butonunu gösterir.
func refresh_shop() -> void:
	_gems.text = str(Profile.diamonds)
	for c in _shop_box.get_children():
		c.queue_free()
	if Profile.emote_pack:
		for e in ["haha", "kizgin", "kalp", "gg"]:
			var b := Button.new()
			var img := Pixel.rect(Pixel.emote(e), 56)
			img.set_anchors_preset(Control.PRESET_FULL_RECT)
			img.offset_left = 8
			img.offset_top = 8
			img.offset_right = -8
			img.offset_bottom = -8
			b.add_child(img)
			b.custom_minimum_size = Vector2(72, 72)
			b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			b.add_theme_stylebox_override("normal", UI.box(Color(0, 0, 0, 0.35), 18, 0))
			b.add_theme_stylebox_override("hover", UI.box(Color(0, 0, 0, 0.5), 18, 0))
			b.add_theme_stylebox_override("pressed", UI.box(Color(1, 1, 1, 0.3), 18, 0))
			b.focus_mode = Control.FOCUS_NONE
			b.pressed.connect(func(): emote_pressed.emit(e))
			_shop_box.add_child(b)
	else:
		var b := UI.button("Satın Al", UI.GOLD, UI.DARK, "fiyat 200", "chest", 26)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func(): buy_pressed.emit())
		_shop_box.add_child(b)


func set_score(p: int, e: int) -> void:
	_score.text = "%d - %d" % [p, e]


func set_round(n: int, total: int) -> void:
	_round.text = "%d/%d" % [n, total]


func set_timer(sec: float) -> void:
	var s := int(ceil(max(sec, 0.0)))
	_timer.text = "%d:%02d" % [s / 60, s % 60]


func set_hp(p: int, e: int) -> void:
	_p_hp.value = p
	_e_hp.value = e
	_p_hp.queue_redraw()
	_e_hp.queue_redraw()


func show_banner(text: String, color := Color.WHITE) -> void:
	_banner.text = text
	_banner.label_settings.font_color = color
	_banner.scale = Vector2.ONE * 1.5
	_banner.pivot_offset = _banner.size / 2.0
	var tw := create_tween()
	tw.tween_property(_banner, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func show_hint(text: String) -> void:
	_hint.text = text


func toast(text: String) -> void:
	UI.toast(_root, text)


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
		var font := UI.font()
		var fs := int(radius * 0.34)
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, c + Vector2(-w / 2.0, fs * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
			Color(0.11, 0.09, 0.19))
