class_name UI
extends RefCounted
## Emo uygulamasının görsel dili: sıcak turuncu-mor arka plan, kalın yazı,
## alt kenarı gölgeli "tombul" butonlar, piksel ikonlu hap (pill) göstergeler.

const DARK := Color("1f1424")
const BROWN := Color("5a2f2c")
const GOLD := Color("f5c451")
const MINT := Color("8fe8cf")
const PURPLE := Color("9b7cf2")
const CREAM := Color("fbe7c6")
const RED := Color("e5484d")
const BLUE := Color("4aa3ff")
const BG_TOP := Color("d9774a")
const BG_BOTTOM := Color("6b2d4e")

static var _font: FontVariation


static func font() -> FontVariation:
	if _font == null:
		_font = FontVariation.new()
		_font.base_font = load("res://fonts/Nunito.ttf")
		var ts := TextServerManager.get_primary_interface()
		_font.variation_opentype = {ts.name_to_tag("wght"): 850}
	return _font


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 28
	return t


static func ls(size: int, color := Color.WHITE, outline := true) -> LabelSettings:
	var s := LabelSettings.new()
	s.font = font()
	s.font_size = size
	s.font_color = color
	if outline:
		s.outline_size = max(6, size / 5)
		s.outline_color = DARK
	return s


static func label(text: String, size: int, color := Color.WHITE, outline := true) -> Label:
	var l := Label.new()
	l.text = text
	l.label_settings = ls(size, color, outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func box(color: Color, radius := 28, bottom := 8, border_color := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.border_width_bottom = bottom
	s.border_color = color.darkened(0.3) if border_color.a == 0 else border_color
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 12
	s.content_margin_bottom = 12 + bottom
	s.shadow_color = Color(0, 0, 0, 0.25)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 4)
	return s


## Tombul buton: başlık + isteğe bağlı alt yazı ve piksel ikon.
static func button(title: String, color: Color, text_color := DARK, sub := "", icon_name := "",
		title_size := 40) -> Button:
	var b := Button.new()
	b.add_theme_stylebox_override("normal", box(color))
	b.add_theme_stylebox_override("hover", box(color.lightened(0.08)))
	var pressed := box(color.darkened(0.05), 28, 2)
	pressed.content_margin_top = 18
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.offset_bottom = -8
	if icon_name != "":
		row.add_child(Pixel.rect(Pixel.icon(icon_name), title_size * 1.4))
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", -4)
	col.add_child(label(title, title_size, text_color, false))
	if sub != "":
		col.add_child(label(sub, int(title_size * 0.55), text_color.lerp(color, 0.25), false))
	row.add_child(col)
	b.add_child(row)
	b.set_meta("title", col.get_child(0))
	# İçeriğe göre en küçük boyut (çocuk düzen butonu kendiliğinden büyütmez)
	var f := font()
	var w := f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
	var h := f.get_height(title_size)
	if sub != "":
		w = max(w, f.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, int(title_size * 0.55)).x)
		h += f.get_height(int(title_size * 0.55)) - 4
	if icon_name != "":
		w += title_size * 1.4 + 18
	b.custom_minimum_size = Vector2(w + 56, h + 34)
	return b


## Hap gösterge: [ikon  metin  +]
static func pill(icon_name: String, text: String, plus := true) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(BROWN.darkened(0.15), 40, 0)
	s.border_width_top = 3
	s.border_width_left = 3
	s.border_width_right = 3
	s.border_width_bottom = 3
	s.border_color = Color("8a4a3a")
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", s)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.add_child(Pixel.rect(Pixel.icon(icon_name), 40))
	var l := label(text, 34, CREAM, false)
	row.add_child(l)
	if plus:
		row.add_child(label("+", 38, Color("5fd068"), false))
	p.add_child(row)
	p.set_meta("label", l)
	return p


## Turuncudan mora dikey arka plan.
static func background() -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, BG_TOP)
	g.set_color(1, BG_BOTTOM)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var r := TextureRect.new()
	r.texture = gt
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Ekranın ortasında kısa süreli bilgi balonu.
static func toast(parent: Node, text: String) -> void:
	var l := label(text, 34)
	l.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.offset_top = -150
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)
