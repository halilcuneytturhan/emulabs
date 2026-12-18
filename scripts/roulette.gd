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
var note := ""             ## başlığın altındaki küçük bilgi
var forced := ""           ## online odada sunucunun seçtiği oyun
const RoundTrack := preload("res://scripts/round_track.gd")

var _target := ""
var _strip: Control
var _reel_x := 0.0
var _last_tick := -1
var _cards: Array = []
var _stage: Control
var _mark: Control
var _frame: Control
var _kick := 0.0


func _ready() -> void:
	var pool: Array = []
	for g in MiniGames.LIST:
		if g.ready and not exclude.has(g.id):
			pool.append(g.id)
	_target = forced if forced != "" else pool.pick_random()
	var cl := CanvasLayer.new()
	add_child(cl)
	var stage := _Stage.new()
	stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(stage)
	_stage = stage
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(root)
	# Başlık
	var mode := UI.pill(mode_icon, mode_title, false)
	mode.set_anchors_preset(Control.PRESET_CENTER_TOP)
	mode.position = Vector2(-150, 50)
	mode.custom_minimum_size.x = 300
	root.add_child(mode)
	var title := UI.label(Tr.t("TUR %d / %d") % [round_i + 1, round_n], 84, Color.WHITE)
	title.add_theme_color_override("font_outline_color", UI.NAVY)
	title.add_theme_constant_override("outline_size", 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.position = Vector2(-400, 100)
	title.size = Vector2(800, 110)
	root.add_child(title)
	if note != "":
		var nb := UI.label(note, 24, Color.WHITE)
		nb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nb.set_anchors_preset(Control.PRESET_CENTER_TOP)
		nb.position = Vector2(-400, 210)
		nb.size = Vector2(800, 36)
		root.add_child(nb)
	# Şerit çerçevesi
	var frame := Panel.new()
	var fs := UI.box(Color(1, 1, 1, 0.07), 40, 0)
	fs.set_border_width_all(4)
	fs.border_color = Color(1.0, 0.82, 0.35, 0.55)
	fs.shadow_color = Color(1.0, 0.75, 0.3, 0.25)
	fs.shadow_size = 24
	frame.add_theme_stylebox_override("panel", fs)
	frame.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	frame.anchor_top = 0.5
	frame.anchor_bottom = 0.5
	frame.offset_top = -95
	frame.offset_bottom = 225
	frame.offset_left = 60
	frame.offset_right = -60
	frame.clip_contents = true
	_frame = frame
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
		c.pivot_offset = Vector2(CARD_W, 260) / 2.0
		_strip.add_child(c)
		_cards.append(c)
	# Orta işaretçi (üstte ve altta üçgen)
	var mark := _Marker.new()
	mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(mark)
	_mark = mark
	# Önceki turlar
	var track := RoundTrack.new()
	track.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	track.position = Vector2(-330, -138)
	track.size = Vector2(660, 130)
	track.n = round_n
	track.current = round_i
	for h in history:
		track.ids.append(h.id)
		track.results.append(h.won)
	root.add_child(track)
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
	# Kazanan kart: arkasında dönen altın ışık, beyaz flaş, konfeti
	var halo := _Halo.new()
	halo.size = Vector2(520, 520)
	halo.position = won.position + Vector2(CARD_W, 260) / 2.0 - halo.size / 2.0
	halo.color = MiniGames.info(_target).color
	_strip.add_child(halo)
	_strip.move_child(halo, 0)
	var pop := won.create_tween()
	pop.tween_property(won, "scale", Vector2.ONE * 1.3, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(won, "scale", Vector2.ONE * 1.18, 0.15)
	for c in _cards:
		if c != won:
			c.create_tween().tween_property(c, "modulate", Color(0.4, 0.38, 0.6, 0.3), 0.25)
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0.7)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash)
	flash.create_tween().tween_property(flash, "modulate:a", 0.0, 0.45)
	_burst(root, _frame.global_position + _frame.size / 2.0)
	var g: Dictionary = MiniGames.info(_target)
	title.text = Tr.up(g.name)
	title.label_settings.font_size = UI.fit_size(title.text, 84, 800)
	track.ids.append(_target)
	track.reveal()
	await get_tree().create_timer(0.6 if autopilot else 1.8).timeout
	done.emit(_target)


func _set_reel(x: float) -> void:
	_strip.position.x = x
	# Ortadaki kart büyük ve parlak, kenarlara doğru küçülüp kararır, hafif kavis
	var cx := _frame.size.x / 2.0
	for i in _cards.size():
		var c: Control = _cards[i]
		var px := x + c.position.x + CARD_W / 2.0
		var d := clampf(absf(px - cx) / (cx + 40.0), 0.0, 1.0)
		c.scale = Vector2.ONE * lerpf(1.12, 0.72, d)
		c.position.y = 30.0 + d * d * 38.0
		c.rotation = (px - cx) / cx * 0.06
		c.modulate = Color(1, 1, 1, 1).lerp(Color(0.55, 0.5, 0.8, 0.55), d)
	var idx := int(floor(-x / (CARD_W + CARD_GAP)))
	if idx != _last_tick:
		_last_tick = idx
		Sfx.play("click", -10.0, randf_range(0.95, 1.1))
		_kick = 1.0
		(_mark as _Marker).kick = 1.0


func _process(delta: float) -> void:
	_kick = move_toward(_kick, 0.0, delta * 6.0)


## Konfeti patlaması (2D).
func _burst(parent: Control, at: Vector2) -> void:
	for k in 2:
		var p := CPUParticles2D.new()
		p.position = at
		p.one_shot = true
		p.emitting = true
		p.amount = 90
		p.lifetime = 1.6
		p.explosiveness = 1.0
		p.direction = Vector2.UP
		p.spread = 180.0
		p.initial_velocity_min = 420.0
		p.initial_velocity_max = 900.0
		p.gravity = Vector2(0, 980)
		p.angular_velocity_min = -540
		p.angular_velocity_max = 540
		p.scale_amount_min = 6.0
		p.scale_amount_max = 11.0
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
		g.colors = PackedColorArray([UI.PINK, UI.SKY, Color("f7b733"), UI.GREEN, Color("8b6cf0")])
		p.color_initial_ramp = g
		parent.add_child(p)
		get_tree().create_timer(2.0).timeout.connect(p.queue_free)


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
	var l := UI.label(g.name, UI.fit_size(Tr.t(g.name), 28, CARD_W - 24), UI.NAVY, false)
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
	var txt := Tr.t("TUR %d") % (i + 1)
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


## Sahne arka planı: lacivert-mor degrade, dönen ışık hüzmeleri, yıldızlar.
class _Stage extends Control:
	var _t := 0.0
	var _stars: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in 70:
			_stars.append(Vector3(randf(), randf(), randf() * TAU))

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var top := Color("1d1b4a")
		var bot := Color("5a2f7e")
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
			PackedColorArray([top, top, bot, bot]))
		var c := Vector2(size.x / 2.0, size.y * 0.55)
		var n := 16
		for i in n:
			var a := _t * 0.25 + TAU * i / n
			var w := 0.09
			var far := size.length()
			var col := Color(1, 0.85, 0.5, 0.06 if i % 2 == 0 else 0.03)
			draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a - w), sin(a - w)) * far,
				c + Vector2(cos(a + w), sin(a + w)) * far]), col)
		for st in _stars:
			var tw := 0.35 + 0.65 * absf(sin(_t * 1.8 + st.z))
			var p := Vector2(st.x * size.x, st.y * size.y)
			var r := 2.0 + tw * 2.5
			draw_circle(p, r, Color(1, 1, 1, 0.5 * tw))
			draw_line(p - Vector2(r * 2.2, 0), p + Vector2(r * 2.2, 0), Color(1, 1, 1, 0.25 * tw), 1.5)
			draw_line(p - Vector2(0, r * 2.2), p + Vector2(0, r * 2.2), Color(1, 1, 1, 0.25 * tw), 1.5)
		# Ortada yumuşak spot
		for k in 6:
			draw_circle(c, 420.0 - k * 60.0, Color(1, 0.6, 0.85, 0.025))


## Kazanan kartın arkasında dönen ışık.
class _Halo extends Control:
	var color := Color.WHITE
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		scale = Vector2.ZERO
		pivot_offset = size / 2.0
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		var n := 14
		for i in n:
			var a := _t * 0.8 + TAU * i / n
			var w := 0.12
			draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a - w), sin(a - w)) * c.x,
				c + Vector2(cos(a + w), sin(a + w)) * c.x]), Color(1, 0.85, 0.35, 0.35))
		for k in 5:
			draw_circle(c, 170.0 - k * 25.0, Color(color, 0.12))


class _Marker extends Control:
	var kick := 0.0

	func _process(delta: float) -> void:
		kick = move_toward(kick, 0.0, delta * 7.0)
		queue_redraw()

	func _draw() -> void:
		var cx := size.x / 2.0
		draw_set_transform(Vector2(cx, 0), kick * 0.35, Vector2.ONE)
		draw_colored_polygon(PackedVector2Array([Vector2(-30, -4), Vector2(30, -4), Vector2(0, 38)]), Color("f7b733"))
		draw_polyline(PackedVector2Array([Vector2(-30, -4), Vector2(30, -4), Vector2(0, 38), Vector2(-30, -4)]), Color("8a5a00"), 3.0, true)
		draw_set_transform(Vector2(cx, size.y), -kick * 0.35, Vector2.ONE)
		draw_colored_polygon(PackedVector2Array([Vector2(-30, 4), Vector2(30, 4), Vector2(0, -38)]), Color("f7b733"))
		draw_polyline(PackedVector2Array([Vector2(-30, 4), Vector2(30, 4), Vector2(0, -38), Vector2(-30, 4)]), Color("8a5a00"), 3.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
