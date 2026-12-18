extends Node3D
## Ana menü: krem örgü zemin, EMU Labs logosu, döner minder üstünde 3B
## karakter vitrini, parti kartı (OYNA / OYUN SEÇ / MAĞAZA), profil ve ayarlar.

signal play_requested(look_index: int, mode_id: String)

const SPECIES := {"tavsan": "Tavşan", "ayi": "Ayı", "kedi": "Kedi", "tilki": "Tilki", "kurbaga": "Kurbağa"}

var index := 0
var _display: Node3D
var _rug: Node3D
var _name: Label
var _species: Label
var _ui: Control
var _gem_label: Label
var _t := 0.0


func _ready() -> void:
	Profile.load_data()
	index = Profile.look_index
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -1
	bg_layer.add_child(UI.background())
	add_child(bg_layer)
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = -1
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.95, 0.88)
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-48), deg_to_rad(-30), 0)
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	add_child(sun)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-3, 1.5, 4)
	fill.light_color = Color(1.0, 0.8, 0.9)
	fill.light_energy = 0.6
	fill.omni_range = 10
	add_child(fill)

	# Örgü halı minder: logodaki renk halkaları
	_rug = Node3D.new()
	add_child(_rug)
	_rug.position = Vector3(0, -1.75, 0)
	Plush.add_mesh(_rug, Plush.cylinder(1.9, 0.35), Plush.wool(UI.PAPER, 6.0, 0.4, 0.45))
	var ring_cols := [UI.PINK, UI.SKY, UI.ORANGE, UI.GREEN]
	for i in 4:
		var t := TorusMesh.new()
		t.inner_radius = 1.72 + i * 0.0
		t.outer_radius = 1.98
		t.rings = 48
		var seg := Node3D.new()
		_rug.add_child(seg)
		seg.rotation.y = i * PI / 2
		# Halkanın çeyreklerini farklı renklerle: ince kavisli kapsüller
		for k in 7:
			var a := (k / 7.0) * PI / 2
			Plush.add_mesh(seg, Plush.capsule(0.15, 0.62), Plush.wool(ring_cols[i], 14.0, 0.4),
				Vector3(sin(a) * 1.86, 0.18, cos(a) * 1.86), Vector3(PI / 2, a + PI / 2, 0))

	var cam := Camera3D.new()
	cam.fov = 40
	cam.position = Vector3(0.0, 1.0, 8.4)
	add_child(cam)
	cam.look_at(Vector3(0.0, -0.55, 0))
	# Vitrin ekranın sol-ortasında dursun
	cam.h_offset = 2.15

	_build_ui()
	_show(index)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)
	var ins := UI.safe_insets(get_viewport())
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.offset_left = ins.x + 30
	root.offset_top = ins.y + 22
	root.offset_right = -ins.z - 30
	root.offset_bottom = -ins.w - 22
	_ui.add_child(root)

	# --- Logo (sol üst)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/logo_mark.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	logo.custom_minimum_size = Vector2(190, 164)
	logo.size = Vector2(190, 164)
	logo.position = Vector2(-6, -8)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(logo)

	# --- Sağ üst: elmas, profil, ayarlar
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	top.add_theme_constant_override("separation", 14)
	var gems := UI.pill("gem", str(Profile.diamonds))
	gems.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gem_label = gems.get_meta("label")
	top.add_child(gems)
	var prof := UI.icon_button("person", UI.PINK, Color.WHITE, 70)
	prof.pressed.connect(_open_profile)
	top.add_child(prof)
	var sett := UI.icon_button("gear", UI.NAVY, Color.WHITE, 70)
	sett.pressed.connect(_open_settings)
	top.add_child(sett)
	root.add_child(top)

	# --- Karakter seçici (vitrinin altında)
	var pick := HBoxContainer.new()
	pick.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	pick.anchor_left = 0.0
	pick.anchor_right = 0.5
	pick.offset_top = -120
	pick.offset_bottom = 0
	pick.offset_left = 40
	pick.offset_right = -10
	pick.alignment = BoxContainer.ALIGNMENT_CENTER
	pick.add_theme_constant_override("separation", 16)
	var prev := UI.icon_button("left", UI.PAPER, UI.NAVY, 76)
	prev.pressed.connect(func(): _show(index - 1))
	pick.add_child(prev)
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", UI.card(30))
	plate.custom_minimum_size = Vector2(270, 0)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", -6)
	_name = UI.label("", 40, UI.NAVY, false)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(_name)
	_species = UI.label("", 22, UI.NAVY.lerp(UI.KNIT, 0.45), false)
	_species.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(_species)
	plate.add_child(pv)
	pick.add_child(plate)
	var next := UI.icon_button("right", UI.PAPER, UI.NAVY, 76)
	next.pressed.connect(func(): _show(index + 1))
	pick.add_child(next)
	root.add_child(pick)

	# --- Sağ: parti kartı
	var cardp := PanelContainer.new()
	cardp.add_theme_stylebox_override("panel", UI.card(40))
	cardp.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	cardp.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	cardp.offset_left = -560
	cardp.offset_top = 112
	cardp.offset_bottom = -6
	root.add_child(cardp)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	cardp.add_child(col)
	var tag := HBoxContainer.new()
	tag.add_theme_constant_override("separation", 10)
	for c in [UI.PINK, UI.SKY, UI.ORANGE, UI.GREEN]:
		var dot := Panel.new()
		var ds := StyleBoxFlat.new()
		ds.bg_color = c
		ds.set_corner_radius_all(8)
		dot.add_theme_stylebox_override("panel", ds)
		dot.custom_minimum_size = Vector2(28, 12)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tag.add_child(dot)
	tag.add_child(UI.label("  PARTİ MODU", 24, UI.SKY, false))
	col.add_child(tag)
	col.add_child(UI.label("3 Rastgele Mini Oyun", 44, UI.NAVY, false))
	var sub := UI.label("%d oyun arasından sırayla 3 tanesi. En çok kazanan şampiyon!" % MiniGames.LIST.size(), 22, UI.NAVY.lerp(UI.KNIT, 0.4), false)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size = Vector2(480, 0)
	col.add_child(sub)
	# Oyun ikonları şeridi
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 10)
	for g in MiniGames.LIST.slice(0, 7):
		strip.add_child(_game_badge(g, 56))
	var more := UI.label("+%d" % (MiniGames.LIST.size() - 7), 26, UI.NAVY.lerp(UI.KNIT, 0.35), false)
	more.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	more.size_flags_vertical = Control.SIZE_FILL
	strip.add_child(more)
	col.add_child(strip)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(sp)
	var play := UI.button("OYNA", UI.GREEN, Color.WHITE, "", "play", 58)
	play.custom_minimum_size.y = 124
	play.pressed.connect(_play)
	col.add_child(play)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var choose := UI.button("OYUN SEÇ", UI.SKY, Color.WHITE, "", "grid", 30)
	choose.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choose.custom_minimum_size.y = 92
	choose.pressed.connect(_open_picker)
	row.add_child(choose)
	var shop := UI.button("MAĞAZA", UI.PINK, Color.WHITE, "", "bag", 30)
	shop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop.custom_minimum_size.y = 92
	shop.pressed.connect(_open_shop)
	row.add_child(shop)
	col.add_child(row)
	# Açılış animasyonu
	cardp.modulate.a = 0.0
	var tw := cardp.create_tween().set_parallel()
	tw.tween_property(cardp, "modulate:a", 1.0, 0.35)
	tw.tween_property(cardp, "offset_left", -560.0, 0.45).from(-500.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Oyun rozetiː renkli yuvarlak + beyaz ikon.
func _game_badge(g: Dictionary, size: float) -> Control:
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = g.color
	s.set_corner_radius_all(int(size / 2))
	s.border_width_bottom = 4
	s.border_color = (g.color as Color).darkened(0.25)
	s.anti_aliasing = true
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size = Vector2(size, size)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var iv := Icons.View.new(g.icon, size * 0.6, Color.WHITE)
	iv.position = Vector2(size * 0.2, size * 0.17)
	iv.size = Vector2(size * 0.6, size * 0.6)
	p.add_child(iv)
	return p


func _play() -> void:
	Profile.look_index = index
	Profile.save()
	_open_modes()


## OYNA'ya basınca: Online / Arkadaşlarla / Botlara Karşı seçimi.
func _open_modes() -> void:
	var v := UI.modal(_ui, "Nasıl oynamak istersin?", UI.GREEN)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	v.add_child(row)
	var opts := [
		["online", "ONLINE", "Dünyadan oyunculara karşı", UI.GREEN, "star"],
		["friends", "ARKADAŞLARLA", "Oda kur, kodla davet et", UI.PINK, "person"],
		["bots", "BOTLARA KARŞI", "Çevrim dışı, hemen başla", UI.SKY, "gear"],
	]
	for o in opts:
		var b := UI.button(o[1], o[3], Color.WHITE, o[2], o[4], 30)
		b.custom_minimum_size = Vector2(330, 230)
		var mid: String = o[0]
		b.pressed.connect(func(): _start_mode(mid))
		row.add_child(b)
	var note := UI.label("Her turdan önce rulet döner ve 3 mini oyun seçer.", 24, UI.NAVY.lerp(UI.KNIT, 0.3), false)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(note)


func _start_mode(mid: String) -> void:
	play_requested.emit(index, "party:" + mid)


func _refresh_gems() -> void:
	_gem_label.text = str(Profile.diamonds)


# ------------------------------------------------------------ Pencereler

func _open_picker() -> void:
	var v := UI.modal(_ui, "Oyun Seç", UI.SKY)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	for g in MiniGames.LIST:
		var b := Button.new()
		b.custom_minimum_size = Vector2(268, 118)
		var n := UI.box(Color("f6efe2"), 24, 5, Color("e2d6c0"))
		var h := UI.box(Color("fdf6ea"), 24, 5, g.color)
		b.add_theme_stylebox_override("normal", n)
		b.add_theme_stylebox_override("hover", h)
		b.add_theme_stylebox_override("pressed", UI.box(Color("efe5d4"), 24, 2))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var row := HBoxContainer.new()
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 14
		row.offset_right = -10
		row.offset_bottom = -5
		row.add_theme_constant_override("separation", 12)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var badge := _game_badge(g, 66)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(badge)
		var tv := VBoxContainer.new()
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.add_theme_constant_override("separation", -2)
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_child(UI.label(g.name, 22, UI.NAVY, false))
		var sl := UI.label(g.sub, 17, UI.NAVY.lerp(UI.KNIT, 0.4), false)
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tv.add_child(sl)
		row.add_child(tv)
		b.add_child(row)
		var id: String = g.id
		b.pressed.connect(func():
			Sfx.play("click")
			Profile.look_index = index
			Profile.save()
			play_requested.emit(index, id))
		grid.add_child(b)
	v.add_child(grid)


## Piksel emote paketi (oyun içi elmasla).
func _open_shop() -> void:
	var v := UI.modal(_ui, "Mağaza", UI.PINK)
	var info := UI.label("Piksel Emote Paketi  ·  Maçta bas, karakterinin başında patlasın!", 24, UI.NAVY.lerp(UI.KNIT, 0.3), false)
	v.add_child(info)
	var grid := HBoxContainer.new()
	grid.alignment = BoxContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("separation", 16)
	for e in Pixel.EMOTES:
		var cell := VBoxContainer.new()
		var tile := PanelContainer.new()
		var cs := UI.box(Color("f6efe2"), 22, 4, Color("e2d6c0"))
		cs.set_content_margin_all(14)
		cs.content_margin_bottom = 18
		tile.add_theme_stylebox_override("panel", cs)
		tile.add_child(Pixel.rect(Pixel.emote(e), 92))
		cell.add_child(tile)
		var l := UI.label(Pixel.EMOTES[e].label, 20, UI.NAVY, false)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(l)
		grid.add_child(cell)
	v.add_child(grid)
	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	var buy: Button
	if Profile.emote_pack:
		buy = UI.button("SAHİPSİN", UI.GREEN, Color.WHITE, "", "star", 32)
		buy.disabled = true
	else:
		buy = UI.button("AL  ·  %d" % Profile.EMOTE_PACK_PRICE, UI.SKY, Color.WHITE, "", "gem", 32)
		buy.pressed.connect(func():
			if Profile.buy_emote_pack():
				Sfx.play("coin")
				(v.get_meta("dim") as Node).queue_free()
				_refresh_gems()
				UI.toast(_ui, "Emote paketi açıldı!")
			else:
				UI.toast(v.get_meta("dim"), "Yeterli elmas yok. Oyun kazanarak elmas topla!"))
	brow.add_child(buy)
	v.add_child(brow)
	var note := UI.label("Elmaslar yalnızca oyun oynayarak kazanılır; gerçek para ile satış yoktur.", 18, UI.NAVY.lerp(UI.KNIT, 0.45), false)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(note)


func _open_profile() -> void:
	var v := UI.modal(_ui, "Profil", UI.PINK)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.add_child(UI.label("İsim", 26, UI.NAVY, false))
	var name_edit := LineEdit.new()
	name_edit.text = Profile.player_name
	name_edit.max_length = 14
	name_edit.custom_minimum_size = Vector2(360, 64)
	name_edit.add_theme_font_size_override("font_size", 30)
	name_edit.add_theme_color_override("font_color", UI.NAVY)
	var es := UI.box(Color("f6efe2"), 18, 0, Color("e2d6c0"))
	es.set_border_width_all(2)
	name_edit.add_theme_stylebox_override("normal", es)
	name_edit.add_theme_stylebox_override("focus", es)
	name_edit.text_changed.connect(func(t: String):
		var clean := t.strip_edges()
		if clean != "":
			Profile.player_name = clean
			Profile.save())
	row.add_child(name_edit)
	v.add_child(row)
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 14)
	var rate := 0 if Profile.played == 0 else int(100.0 * Profile.wins / Profile.played)
	for s in [["Oynanan", str(Profile.played), UI.SKY], ["Kazanılan", str(Profile.wins), UI.GREEN],
			["Başarı", "%%%d" % rate, UI.ORANGE], ["Elmas", str(Profile.diamonds), UI.PINK]]:
		var p := PanelContainer.new()
		var ps := UI.box(s[2], 24, 6)
		ps.content_margin_left = 26
		ps.content_margin_right = 26
		p.add_theme_stylebox_override("panel", ps)
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", -6)
		var n := UI.label(s[1], 46, Color.WHITE, false)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(n)
		var l := UI.label(s[0], 20, Color.WHITE, false)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(l)
		p.add_child(c)
		p.custom_minimum_size = Vector2(150, 0)
		stats.add_child(p)
	v.add_child(stats)


func _open_settings() -> void:
	var v := UI.modal(_ui, "Ayarlar", UI.NAVY)
	v.add_child(_toggle_row("sound", "Ses efektleri", Profile.sound, func(on: bool):
		Profile.sound = on
		Profile.save()
		Sfx.play("click")))
	v.add_child(_toggle_row("vibrate", "Titreşim", Profile.vibrate, func(on: bool):
		Profile.vibrate = on
		Profile.save()
		Sfx.buzz(40)))
	var priv := PanelContainer.new()
	var ps := UI.box(Color("f6efe2"), 20, 0, Color("e2d6c0"))
	ps.set_border_width_all(2)
	priv.add_theme_stylebox_override("panel", ps)
	var pl := UI.label("Gizlilik: Bu oyun kişisel veri toplamaz, reklam ve takip içermez.\nİlerlemen yalnızca bu cihazda saklanır.", 20, UI.NAVY, false)
	priv.add_child(pl)
	v.add_child(priv)
	var reset := UI.button("İlerlemeyi sıfırla", Color("e8dfcf"), UI.NAVY, "", "", 22)
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	reset.pressed.connect(func():
		Profile.diamonds = 265
		Profile.emote_pack = false
		Profile.played = 0
		Profile.wins = 0
		Profile.save()
		_refresh_gems()
		UI.toast(_ui, "İlerleme sıfırlandı"))
	var foot := HBoxContainer.new()
	foot.add_child(reset)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp)
	var ver := UI.label("EMU Labs  ·  Sürüm %s" % ProjectSettings.get_setting("application/config/version", "1.0"), 18, UI.NAVY.lerp(UI.KNIT, 0.45), false)
	ver.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ver.size_flags_vertical = Control.SIZE_FILL
	foot.add_child(ver)
	v.add_child(foot)


func _toggle_row(icon: String, text: String, on: bool, cb: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.custom_minimum_size = Vector2(620, 0)
	row.add_child(Icons.View.new(icon, 46, UI.NAVY))
	var l := UI.label(text, 30, UI.NAVY, false)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_FILL
	row.add_child(l)
	var sw := Switch.new(on)
	sw.toggled_to.connect(cb)
	row.add_child(sw)
	return row


func _show(i: int) -> void:
	index = wrapi(i, 0, Plush.LOOKS.size())
	if _display:
		_display.queue_free()
	_display = Node3D.new()
	add_child(_display)
	var look: Dictionary = Plush.LOOKS[index]
	Plush.build_body(_display, look)
	Plush.build_display_limbs(_display, look)
	_display.rotation.y = PI + 0.5
	_display.scale = Vector3.ONE * 0.85
	create_tween().tween_property(_display, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_name.text = look.name
	_species.text = SPECIES.get(look.species, "")
	Profile.look_index = index


func _process(delta: float) -> void:
	_t += delta
	if _display:
		_display.rotation.y += delta * 0.5
		_display.position.y = sin(_t * 2.2) * 0.04
	if _rug:
		_rug.rotation.y -= delta * 0.15


## Yuvarlak aç/kapa anahtarı.
class Switch extends Control:
	signal toggled_to(on: bool)
	var on := true
	var _k := 1.0

	func _init(p_on: bool) -> void:
		on = p_on
		_k = 1.0 if on else 0.0
		custom_minimum_size = Vector2(108, 58)

	func _gui_input(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
			on = not on
			toggled_to.emit(on)
			create_tween().tween_property(self, "_k", 1.0 if on else 0.0, 0.15)
			accept_event()

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var h := size.y
		var col := Color("d9cfbe").lerp(UI.GREEN, _k)
		draw_circle(Vector2(h / 2, h / 2), h / 2, col)
		draw_circle(Vector2(size.x - h / 2, h / 2), h / 2, col)
		draw_rect(Rect2(h / 2, 0, size.x - h, h), col)
		var x := lerpf(h / 2, size.x - h / 2, _k)
		draw_circle(Vector2(x, h / 2 + 2), h / 2 - 5, Color(0, 0, 0, 0.12))
		draw_circle(Vector2(x, h / 2), h / 2 - 6, Color.WHITE)
