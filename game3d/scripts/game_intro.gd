extends Node
## OYUN TANITIM EKRANI: ruletten sonra, oyun başlamadan önce.
## Eğik pembe başlık, oyun önizlemesi, ipucu şeridi, NASIL OYNANIR,
## madalyalar ve "Oyuncular bekleniyor..." sayacı.

signal done

var game_id := "mizrak"
var wait_time := 6.0
var player_count := 6
var round_text := ""

var _wait_label: Label
var _t := 0.0
var _finished := false
var _bar: ColorRect
var _bar_w := 0.0


func _ready() -> void:
	var g: Dictionary = MiniGames.info(game_id)
	var intro: Array = MiniGames.INTRO.get(game_id, ["OYUN", g.sub, "", ["Kazan", "İlk yarıda ol", "Katıl"]])
	var cl := CanvasLayer.new()
	add_child(cl)
	var bg := _Bg.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.accent = g.color
	cl.add_child(bg)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(root)
	var ins := UI.safe_insets(get_viewport())
	var L: float = 70.0 + ins.x
	var R: float = 70.0 + ins.y

	# Eğik başlık
	var banner := _Banner.new()
	banner.text = g.name.to_upper()
	banner.color = UI.PINK
	banner.position = Vector2(0, 24)
	banner.size = Vector2(L + 560, 110)
	banner.pad = L
	root.add_child(banner)
	banner.position.x = -700
	banner.create_tween().tween_property(banner, "position:x", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if round_text != "":
		var rp := UI.pill("flag", round_text, false)
		rp.position = Vector2(L + 10, 148)
		root.add_child(rp)

	# Önizleme
	var frame := PanelContainer.new()
	var fs := UI.box(Color.WHITE, 30, 0)
	fs.set_content_margin_all(8)
	frame.add_theme_stylebox_override("panel", fs)
	frame.anchor_left = 0.0
	frame.anchor_right = 0.54
	frame.anchor_top = 0.0
	frame.anchor_bottom = 1.0
	frame.offset_left = L + 40
	frame.offset_top = 205
	frame.offset_bottom = -215
	root.add_child(frame)
	var clip := Control.new()
	clip.clip_contents = true
	frame.add_child(clip)
	var tex := TextureRect.new()
	tex.texture = MiniGames.preview(game_id)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	clip.add_child(tex)
	clip.resized.connect(func(): tex.pivot_offset = clip.size / 2.0)
	var kb := tex.create_tween().set_loops()
	kb.tween_property(tex, "scale", Vector2.ONE * 1.12, 6.0).set_trans(Tween.TRANS_SINE)
	kb.tween_property(tex, "scale", Vector2.ONE, 6.0).set_trans(Tween.TRANS_SINE)

	# İpucu şeridi
	var tip := PanelContainer.new()
	var ts := UI.box(Color(UI.NAVY, 0.55), 34, 0)
	ts.content_margin_left = 40
	ts.content_margin_right = 90
	tip.add_theme_stylebox_override("panel", ts)
	tip.anchor_right = 0.54
	tip.anchor_top = 1.0
	tip.anchor_bottom = 1.0
	tip.offset_left = L + 40
	tip.offset_top = -200
	tip.offset_bottom = -110
	root.add_child(tip)
	var tl := UI.label(intro[2], 28, Color.WHITE, false)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_child(tl)
	var arrow := _Arrow.new()
	arrow.anchor_left = 0.54
	arrow.anchor_right = 0.54
	arrow.anchor_top = 1.0
	arrow.anchor_bottom = 1.0
	arrow.offset_left = -40
	arrow.offset_right = 10
	arrow.offset_top = -185
	arrow.offset_bottom = -125
	root.add_child(arrow)

	# Sağ sütun
	var col := VBoxContainer.new()
	col.anchor_left = 0.57
	col.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	col.anchor_right = 1.0
	col.anchor_bottom = 1.0
	col.offset_right = -R
	col.offset_top = 40
	col.offset_bottom = -95
	col.add_theme_constant_override("separation", 14)
	root.add_child(col)
	var cat_row := HBoxContainer.new()
	cat_row.alignment = BoxContainer.ALIGNMENT_END
	var cat := PanelContainer.new()
	var cs := UI.box(UI.GREEN, 30, 0)
	cs.content_margin_left = 26
	cs.content_margin_right = 26
	cs.content_margin_top = 6
	cs.content_margin_bottom = 6
	cat.add_theme_stylebox_override("panel", cs)
	cat.add_child(UI.label(intro[0], 28, Color.WHITE, false))
	cat_row.add_child(cat)
	col.add_child(cat_row)
	var how := UI.label("NASIL OYNANIR", 52, Color.WHITE)
	how.add_theme_color_override("font_outline_color", UI.NAVY)
	how.add_theme_constant_override("outline_size", 18)
	how.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(how)
	var desc := UI.label(intro[1], 26, Color.WHITE)
	desc.add_theme_color_override("font_outline_color", Color(UI.NAVY, 0.6))
	desc.add_theme_constant_override("outline_size", 8)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.x = 300
	col.add_child(desc)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(sp)
	var ml := UI.label("MADALYALAR", 38, Color.WHITE)
	ml.add_theme_color_override("font_outline_color", UI.NAVY)
	ml.add_theme_constant_override("outline_size", 14)
	ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(ml)
	var medals := HBoxContainer.new()
	medals.alignment = BoxContainer.ALIGNMENT_END
	medals.add_theme_constant_override("separation", 10)
	col.add_child(medals)
	var names := ["Altın", "Gümüş", "Bronz"]
	var cols := [Color("f7b733"), Color("8fd3e8"), Color("e0864a")]
	for i in 3:
		medals.add_child(_medal_card(names[i], cols[i], intro[3][i], MiniGames.MEDAL_REWARD[i], g, i))

	# Bekleme sayacı
	var wait := HBoxContainer.new()
	wait.add_theme_constant_override("separation", 18)
	wait.anchor_top = 1.0
	wait.anchor_bottom = 1.0
	wait.offset_left = L
	wait.offset_top = -92
	wait.offset_bottom = -30
	root.add_child(wait)
	var plush := Icons.View.new("person", 54, Color.WHITE)
	plush.custom_minimum_size = Vector2(54, 54)
	wait.add_child(plush)
	_wait_label = UI.label("OYUNCULAR BEKLENİYOR", 30, Color.WHITE)
	_wait_label.add_theme_color_override("font_outline_color", UI.NAVY)
	_wait_label.add_theme_constant_override("outline_size", 10)
	wait.add_child(_wait_label)
	# İlerleme çubuğu (alt kenar)
	_bar = ColorRect.new()
	_bar.color = Color(1, 1, 1, 0.85)
	_bar.anchor_top = 1.0
	_bar.anchor_bottom = 1.0
	_bar.offset_top = -10
	_bar.size.x = 0
	root.add_child(_bar)
	_bar_w = get_viewport().get_visible_rect().size.x
	Sfx.play("whoosh", -4.0)


func _process(delta: float) -> void:
	if _finished:
		return
	_t += delta
	var k := clampf(_t / wait_time, 0.0, 1.0)
	var joined := mini(player_count, 1 + int(k * 1.25 * (player_count - 1)))
	var dots := ".".repeat(1 + int(_t * 2.0) % 3)
	if joined < player_count:
		_wait_label.text = "OYUNCULAR BEKLENİYOR%s  %d/%d" % [dots, joined, player_count]
	else:
		_wait_label.text = "HERKES HAZIR!  %d/%d" % [player_count, player_count]
	_bar.size.x = _bar_w * k
	if _t >= wait_time:
		_finished = true
		Sfx.play("go", -4.0)
		done.emit()


func _medal_card(title: String, col: Color, cond: String, reward: int, g: Dictionary, i: int) -> Control:
	var p := PanelContainer.new()
	var s := UI.box(Color(UI.NAVY, 0.35), 22, 0)
	s.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size = Vector2(124, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var head := PanelContainer.new()
	var hs := UI.box(col.darkened(0.15), 22, 0)
	hs.corner_radius_bottom_left = 0
	hs.corner_radius_bottom_right = 0
	head.add_theme_stylebox_override("panel", hs)
	var ht := UI.label(title, 24, Color.WHITE)
	ht.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(ht)
	v.add_child(head)
	var m := _Medal.new()
	m.color = col
	m.icon = g.icon
	m.custom_minimum_size = Vector2(80, 80)
	m.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(m)
	m.pivot_offset = Vector2(40, 40)
	m.scale = Vector2.ZERO
	var tw := m.create_tween()
	tw.tween_interval(0.5 + i * 0.15)
	tw.tween_property(m, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var cl := UI.label(cond, 19, Color.WHITE, false)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cl.custom_minimum_size = Vector2(116, 48)
	v.add_child(cl)
	var rw := HBoxContainer.new()
	rw.alignment = BoxContainer.ALIGNMENT_CENTER
	rw.add_theme_constant_override("separation", 6)
	var gem := Icons.View.new("gem", 26, Color("7fd3ff"))
	gem.custom_minimum_size = Vector2(26, 26)
	rw.add_child(gem)
	rw.add_child(UI.label(str(reward), 28, Color.WHITE))
	v.add_child(rw)
	return p


## Arka plan: mavi örgü, dönen yün halkaları ve serpiştirilmiş ikonlar.
class _Bg extends Control:
	var accent := Color.WHITE
	var _a := 0.0
	var _knit: Texture2D

	func _ready() -> void:
		_knit = UI.knit_texture()
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_a += delta * 0.08
		queue_redraw()

	func _draw() -> void:
		var top := Color("49b3ec")
		var bot := Color("2f86d6")
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
			PackedColorArray([top, top, bot, bot]))
		if _knit:
			draw_texture_rect(_knit, Rect2(Vector2.ZERO, size), true, Color(1, 1, 1, 0.12))
		var c := Vector2(size.x * 0.62, size.y * 0.55)
		for k in 5:
			var r := 220.0 + k * 230.0
			draw_arc(c, r, 0, TAU, 96, Color(1, 1, 1, 0.07), 70.0, true)
			var n := 10 + k * 6
			for j in n:
				var ang := _a * (1.0 if k % 2 == 0 else -1.0) + TAU * j / n
				var p := c + Vector2(cos(ang), sin(ang)) * r
				var icons := ["star", "gem", "trophy", "ball", "shield", "bolt"]
				Icons.draw(self, icons[(j + k) % icons.size()], p, 34.0, Color(1, 1, 1, 0.14))


## Eğik başlık şeridi (gölgeli paralelkenar).
class _Banner extends Control:
	var text := ""
	var color := Color.WHITE
	var pad := 70.0

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var sk := 40.0
		var sh := PackedVector2Array([Vector2(-10, 16), Vector2(w + 6, 16), Vector2(w - sk + 6, h + 14), Vector2(-10, h + 14)])
		draw_colored_polygon(sh, UI.NAVY)
		var pts := PackedVector2Array([Vector2(-10, 0), Vector2(w, 0), Vector2(w - sk, h), Vector2(-10, h)])
		draw_colored_polygon(pts, color)
		draw_polyline(PackedVector2Array([Vector2(-10, 4), Vector2(w - 4, 4)]), Color(1, 1, 1, 0.35), 4.0)
		var f := UI.font_bold()
		var fsz := 64
		while fsz > 36 and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x > w - pad - sk - 30:
			fsz -= 4
		var base := Vector2(pad, h / 2.0 + fsz * 0.36)
		draw_string_outline(f, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 14, UI.NAVY)
		draw_string(f, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color.WHITE)


class _Arrow extends Control:
	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var o := sin(Time.get_ticks_msec() * 0.006) * 5.0
		var pts := PackedVector2Array([Vector2(6 + o, 4), Vector2(size.x - 4 + o, size.y / 2), Vector2(6 + o, size.y - 4)])
		draw_colored_polygon(pts, Color.WHITE)
		pts.append(pts[0])
		draw_polyline(pts, UI.PINK, 5.0, true)


## Altıgen madalya: renkli kenar, krem iç, oyunun ikonu.
class _Medal extends Control:
	var color := Color.WHITE
	var icon := "star"

	func _draw() -> void:
		var c := size / 2.0
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in 6:
			var a := PI / 6.0 + TAU * i / 6.0
			outer.append(c + Vector2(cos(a), sin(a)) * size.x * 0.48)
			inner.append(c + Vector2(cos(a), sin(a)) * size.x * 0.36)
		draw_colored_polygon(outer, color.darkened(0.25))
		var o2 := PackedVector2Array()
		for p in outer:
			o2.append(c + (p - c) * 0.92)
		draw_colored_polygon(o2, color)
		draw_colored_polygon(inner, UI.PAPER)
		Icons.draw(self, icon, c, size.x * 0.38, color.darkened(0.3))
