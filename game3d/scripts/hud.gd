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
	stick.offset_left = 50
	stick.offset_top = -310
	stick.offset_right = 310
	stick.offset_bottom = -50
	_controls.add_child(stick)
	var jump := TouchBtn.new("ZIPLA", "green", 66.0, "jump", true)
	jump.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	jump.offset_left = -420
	jump.offset_top = -330
	jump.offset_right = -270
	jump.offset_bottom = -180
	jump.pressed.connect(func(): jump_pressed.emit())
	_controls.add_child(jump)
	var atk := TouchBtn.new("SALDIR", "gold", 92.0, "spear")
	atk.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	atk.offset_left = -250
	atk.offset_top = -250
	atk.offset_right = -40
	atk.offset_bottom = -40
	atk.pressed.connect(func(): attack_pressed.emit())
	_controls.add_child(atk)

	# --- Sol alt (joystick'in üstü): elmas + emote paketi / Satın Al
	var shop := VBoxContainer.new()
	shop.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	shop.offset_left = 330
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


## Sanal joystick: zeytin yeşili piksel çerçeve + altın top (dokunmatik + fare).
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
		var r := size.x * 0.3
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
		var R := size.x * 0.48
		# Çerçeve
		var frame := {
			"outline": Color("1f1424"), "edge": Color("8a9a62"), "body": Color("2f4a2a"),
			"shade": Color("26401f"), "light": Color("2f4a2a"), "base": Color("141c10"),
		}
		_disc(c, R, frame, 16, false, 2)
		# İç kuyu
		var well := {
			"outline": Color("1a2a16"), "edge": Color("243a20"), "body": Color("1d321b"),
			"shade": Color("1a2c18"), "light": Color("21391f"), "base": Color(0, 0, 0, 0),
		}
		_disc(c, R * 0.72, well, 12, false, 0)
		# Dört yönde krem çentikler
		var u := R / 16.0
		for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var p: Vector2 = c + dir * R * 0.82
			draw_rect(Rect2(p - Vector2(u, u) * 1.2, Vector2(u, u) * 2.4), Color("e8dcae"))
			draw_rect(Rect2(p - Vector2(u, u) * 1.2, Vector2(u, u) * 2.4), Color("1f1424"), false, 2.0)
		# Altın top
		var gold := {
			"outline": Color("3a2410"), "edge": Color("c98a1a"), "body": Color("f5c030"),
			"shade": Color("dba223"), "light": Color("fff1a8"), "base": Color("6a4410"),
		}
		var held := _touch != -2
		_disc(c + _knob + (Vector2(0, 2) if held else Vector2.ZERO), R * (0.4 if held else 0.42), gold, 9, false, 1 if held else 2)
		# Parlama
		var kp := c + _knob - Vector2(R * 0.16, R * 0.16)
		draw_rect(Rect2(kp, Vector2(u, u) * 2.2), Color.WHITE)

	func _disc(center: Vector2, radius: float, cols: Dictionary, cells: int, dotted: bool, depth: int) -> void:
		HUDDraw.disc(self, center, radius, cols, cells, dotted, depth)


## Piksel buton: renkli disk + piksel ikon + kenarlı yazı.
class TouchBtn extends Control:
	signal pressed
	var text := ""
	var pal := "gold"
	var radius := 70.0
	var icon_name := ""
	var dotted := false
	var _down := false

	func _init(p_text: String, p_pal: String, p_radius: float, p_icon := "", p_dotted := false) -> void:
		text = p_text
		pal = p_pal
		radius = p_radius
		icon_name = p_icon
		dotted = p_dotted
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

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
		var shift := Vector2(0, radius * 0.1) if _down else Vector2.ZERO
		var c := size / 2.0 + shift
		HUDDraw.disc(self, c, radius, HUDDraw.palette(pal), 14, dotted, 1 if _down else 3)
		if icon_name != "":
			var tex := Pixel.icon(icon_name)
			var s := radius * 0.8
			var ts := tex.get_size()
			var sz: Vector2 = ts * (s / maxf(ts.x, ts.y))
			draw_texture_rect(tex, Rect2(c - Vector2(sz.x / 2.0, radius * 0.62), sz), false)
		HUDDraw.text(self, text, c + Vector2(0, radius * 0.42), int(radius * 0.3))
