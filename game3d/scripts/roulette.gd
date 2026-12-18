extends Node
## TUR RULETİ: her parti turundan önce oyun kartları yatay bir şeritte
## hızla kayar, yavaşlar ve bir oyunda durur. Önceki turlar altta görünür.

signal done(game_id: String)

const CARD_W := 230.0
const CARD_GAP := 22.0
const SPIN_TIME := 3.6

var round_i := 0
var round_n := 3
var mode_title := "BOTLARA KARŞI"
var mode_icon := "person"
var exclude: Array = []      ## önceki turlarda çıkan oyunlar
var history: Array = []      ## [{id, won}]
var autopilot := false

var _target := ""
var _strip: Control
var _reel_x := 0.0
var _last_tick := -1
var _cards: Array = []


func _ready() -> void:
	var pool: Array = []
	for g in MiniGames.LIST:
		if g.ready and not exclude.has(g.id):
			pool.append(g.id)
	_target = pool.pick_random()
	var cl := CanvasLayer.new()
	add_child(cl)
	cl.add_child(UI.background())
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(root)
	# Başlık
	var mode := UI.pill(mode_icon, mode_title, false)
	mode.set_anchors_preset(Control.PRESET_CENTER_TOP)
	mode.position = Vector2(-150, 50)
	mode.custom_minimum_size.x = 300
	root.add_child(mode)
	var title := UI.label("TUR %d / %d" % [round_i + 1, round_n], 84, Color.WHITE)
	title.add_theme_color_override("font_outline_color", UI.NAVY)
	title.add_theme_constant_override("outline_size", 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.position = Vector2(-400, 100)
	title.size = Vector2(800, 110)
	root.add_child(title)
	if mode_icon != "gear":
		var nb := UI.label("Sunucu bağlanana kadar rakipler bot", 24, Color.WHITE)
		nb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nb.set_anchors_preset(Control.PRESET_CENTER_TOP)
		nb.position = Vector2(-400, 210)
		nb.size = Vector2(800, 36)
		root.add_child(nb)
	# Şerit çerçevesi
	var frame := Panel.new()
	var fs := UI.box(UI.NAVY, 40, 0)
	frame.add_theme_stylebox_override("panel", fs)
	frame.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	frame.anchor_top = 0.5
	frame.anchor_bottom = 0.5
	frame.offset_top = -95
	frame.offset_bottom = 225
	frame.offset_left = 60
	frame.offset_right = -60
	frame.clip_contents = true
	root.add_child(frame)
	_strip = Control.new()
	frame.add_child(_strip)
	# Kart dizisi: havuz birkaç kez tekrarlanır, hedef sona yakın konur.
	var all: Array = []
	for g in MiniGames.LIST:
		if g.ready:
			all.append(g.id)
	var seq: Array = []
	for k in 4:
		var s := all.duplicate()
		s.shuffle()
		seq.append_array(s)
	var stop_i := seq.size() - 6
	seq[stop_i] = _target
	for i in seq.size():
		var c := _card(MiniGames.info(seq[i]))
		c.position = Vector2(i * (CARD_W + CARD_GAP), 30)
		_strip.add_child(c)
		_cards.append(c)
	# Orta işaretçi (üstte ve altta üçgen)
	var mark := _Marker.new()
	mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(mark)
	# Önceki turlar
	var hist := HBoxContainer.new()
	hist.add_theme_constant_override("separation", 18)
	hist.alignment = BoxContainer.ALIGNMENT_CENTER
	hist.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hist.position = Vector2(-400, -125)
	hist.size = Vector2(800, 100)
	root.add_child(hist)
	for i in round_n:
		hist.add_child(_round_chip(i))
	# Dönüş animasyonu
	await get_tree().process_frame
	var center := frame.size.x / 2.0
	var end_x := center - (stop_i * (CARD_W + CARD_GAP) + CARD_W / 2.0)
	end_x += randf_range(-CARD_W * 0.3, CARD_W * 0.3)
	_reel_x = center
	var tw := create_tween()
	tw.tween_method(_set_reel, _reel_x, end_x, SPIN_TIME * (0.4 if autopilot else 1.0)) \
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	# Son küçük oturma: kartı tam ortala
	var snap := center - (stop_i * (CARD_W + CARD_GAP) + CARD_W / 2.0)
	tw.tween_method(_set_reel, end_x, snap, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	Sfx.play("win", -4.0)
	Sfx.buzz(60)
	var won: Control = _cards[stop_i]
	won.pivot_offset = Vector2(CARD_W, 260) / 2.0
	var pop := won.create_tween()
	pop.tween_property(won, "scale", Vector2.ONE * 1.12, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(won, "scale", Vector2.ONE * 1.06, 0.15)
	for c in _cards:
		if c != won:
			c.modulate = Color(1, 1, 1, 0.35)
	var g: Dictionary = MiniGames.info(_target)
	title.text = g.name.to_upper()
	title.add_theme_font_size_override("font_size", 76)
	var chip: Control = hist.get_child(round_i)
	chip.queue_free()
	var nc := _round_chip(round_i, _target)
	hist.add_child(nc)
	hist.move_child(nc, round_i)
	await get_tree().create_timer(0.6 if autopilot else 1.8).timeout
	done.emit(_target)


func _set_reel(x: float) -> void:
	_strip.position.x = x
	var idx := int(floor(-x / (CARD_W + CARD_GAP)))
	if idx != _last_tick:
		_last_tick = idx
		Sfx.play("click", -10.0, randf_range(0.95, 1.1))


func _card(g: Dictionary) -> Control:
	var p := Panel.new()
	var s := UI.box(UI.PAPER, 28, 0)
	s.border_width_bottom = 8
	s.border_color = (g.color as Color).darkened(0.2)
	p.add_theme_stylebox_override("panel", s)
	p.size = Vector2(CARD_W, 260)
	var top := Panel.new()
	var ts := UI.box(g.color, 28, 0)
	ts.corner_radius_bottom_left = 0
	ts.corner_radius_bottom_right = 0
	top.add_theme_stylebox_override("panel", ts)
	top.position = Vector2.ZERO
	top.size = Vector2(CARD_W, 160)
	p.add_child(top)
	var clip := Control.new()
	clip.clip_contents = true
	clip.position = Vector2(8, 8)
	clip.size = Vector2(CARD_W - 16, 150)
	p.add_child(clip)
	var tex := TextureRect.new()
	tex.texture = MiniGames.preview(g.id)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex.size = clip.size
	clip.add_child(tex)
	var badge := Panel.new()
	var bs := UI.box(g.color, 26, 0)
	bs.set_border_width_all(4)
	bs.border_color = Color.WHITE
	badge.add_theme_stylebox_override("panel", bs)
	badge.position = Vector2(CARD_W - 66, 126)
	badge.size = Vector2(52, 52)
	p.add_child(badge)
	var iv := Icons.View.new(g.icon, 30, Color.WHITE)
	iv.position = Vector2(11, 10)
	iv.size = Vector2(30, 30)
	badge.add_child(iv)
	var l := UI.label(g.name, 28, UI.NAVY, false)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = Vector2(10, 172)
	l.size = Vector2(CARD_W - 20, 76)
	p.add_child(l)
	return p


func _round_chip(i: int, id := "") -> Control:
	var p := PanelContainer.new()
	var col := Color(1, 1, 1, 0.35)
	var txt := "TUR %d" % (i + 1)
	var icon := ""
	if i < history.size():
		var h: Dictionary = history[i]
		var g: Dictionary = MiniGames.info(h.id)
		col = UI.GREEN if h.won else Color("e5566b")
		txt = g.name
		icon = g.icon
	elif id != "":
		var g2: Dictionary = MiniGames.info(id)
		col = g2.color
		txt = g2.name
		icon = g2.icon
	var s := UI.box(col, 26, 0)
	s.content_margin_left = 18
	s.content_margin_right = 22
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", s)
	var h2 := HBoxContainer.new()
	h2.add_theme_constant_override("separation", 10)
	if icon != "":
		var iv := Icons.View.new(icon, 34, Color.WHITE)
		iv.custom_minimum_size = Vector2(34, 34)
		h2.add_child(iv)
	h2.add_child(UI.label(txt, 26, Color.WHITE, false))
	p.add_child(h2)
	p.custom_minimum_size = Vector2(200, 56)
	return p


class _Marker extends Control:
	func _draw() -> void:
		var cx := size.x / 2.0
		var c := Color("f7b733")
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 26, 0), Vector2(cx + 26, 0), Vector2(cx, 30)]), c)
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 26, size.y), Vector2(cx + 26, size.y), Vector2(cx, size.y - 30)]), c)
		draw_rect(Rect2(cx - 3, 26, 6, size.y - 52), Color(c, 0.55))
