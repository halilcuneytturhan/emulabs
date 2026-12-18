extends Node3D
## Ana menü (Emo uygulaması tarzı): üst bar, 3D karakter vitrini, oyun modu
## kartı, piksel emote paketi mağazası, HEMEN OYNA, alt gezinme çubuğu.

signal play_requested(look_index: int, mode_id: String)


var index := 0
var _display: Node3D
var _name: Label
var _ui: Control
var _mode_title: Label
var _mode_sub: Label
var _gem_label: Label
var _pack_btn: Button


func _ready() -> void:
	Profile.load_data()
	# Arka plan: Emo turuncu-mor geçişi; 3D sahne üstüne çizilir
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -1
	bg_layer.add_child(UI.background())
	add_child(bg_layer)
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = -1
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.85, 0.8)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-40), deg_to_rad(-25), 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)

	# Minder
	Plush.add_mesh(self, Plush.cylinder(1.5, 0.5), Plush.wool(Color(0.93, 0.4, 0.62), 5.0), Vector3(0, -1.75, 0))
	var tor := TorusMesh.new()
	tor.inner_radius = 1.35
	tor.outer_radius = 1.75
	Plush.add_mesh(self, tor, Plush.wool(Color(0.98, 0.62, 0.24), 6.0), Vector3(0, -1.55, 0))

	var cam := Camera3D.new()
	cam.fov = 50
	cam.position = Vector3(3.0, 0.5, 6.4)
	add_child(cam)
	cam.look_at(Vector3(3.0, -0.25, 0))

	_build_ui()
	_show(0)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)

	# --- Üst bar
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 28
	top.offset_right = -28
	top.offset_top = 18
	top.add_theme_constant_override("separation", 16)
	_ui.add_child(top)
	var avatar := PanelContainer.new()
	var av_style := UI.box(Color("8fd08a"), 40, 0)
	av_style.set_border_width_all(4)
	av_style.border_color = UI.GOLD.darkened(0.2)
	av_style.content_margin_left = 8
	av_style.content_margin_right = 8
	av_style.content_margin_top = 6
	av_style.content_margin_bottom = 6
	avatar.add_theme_stylebox_override("panel", av_style)
	avatar.add_child(Pixel.rect(Pixel.icon("alien"), 52))
	top.add_child(avatar)
	var inf := "∞" if UI.font().has_char(0x221E) else "99"
	top.add_child(UI.pill("bolt", inf))
	var gems := UI.pill("gem", str(Profile.diamonds))
	_gem_label = gems.get_meta("label")
	top.add_child(gems)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	var title := HBoxContainer.new()
	title.add_theme_constant_override("separation", 12)
	title.add_child(UI.label("EMO", 54, UI.GOLD))
	title.add_child(UI.label("Mini Oyunlar", 40))
	top.add_child(title)

	# --- Karakter seçimi (sol alt)
	var pick := HBoxContainer.new()
	pick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	pick.offset_left = 40
	pick.offset_top = -230
	pick.offset_bottom = -140
	pick.add_theme_constant_override("separation", 14)
	var prev := UI.button("<", UI.CREAM, UI.DARK, "", "", 36)
	prev.custom_minimum_size = Vector2(80, 76)
	prev.pressed.connect(func(): _show(index - 1))
	_name = UI.label("", 44)
	_name.custom_minimum_size = Vector2(230, 0)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var next := UI.button(">", UI.CREAM, UI.DARK, "", "", 36)
	next.custom_minimum_size = Vector2(80, 76)
	next.pressed.connect(func(): _show(index + 1))
	pick.add_child(prev)
	pick.add_child(_name)
	pick.add_child(next)
	_ui.add_child(pick)

	# --- Sağ sütun
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	col.offset_left = -660
	col.offset_right = -36
	col.offset_top = 112
	col.offset_bottom = -150
	col.add_theme_constant_override("separation", 18)
	_ui.add_child(col)

	# Oyun modu kartı
	var card := PanelContainer.new()
	var cs := UI.box(Color("2b1d1d"), 30, 8, UI.GOLD.darkened(0.35))
	cs.set_border_width_all(4)
	cs.border_width_bottom = 10
	card.add_theme_stylebox_override("panel", cs)
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 18)
	crow.add_child(Pixel.rect(Pixel.icon("swords"), 72))
	var ccol := VBoxContainer.new()
	ccol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ccol.add_theme_constant_override("separation", -2)
	ccol.add_child(UI.label("P A R T İ   M O D U", 20, UI.GOLD, false))
	_mode_title = UI.label("", 40, Color.WHITE, false)
	ccol.add_child(_mode_title)
	_mode_sub = UI.label("", 20, Color(1, 1, 1, 0.75), false)
	ccol.add_child(_mode_sub)
	crow.add_child(ccol)
	var change := UI.button("OYUN SEÇ", UI.GOLD, UI.DARK, "", "", 24)
	change.pressed.connect(_open_picker)
	crow.add_child(change)
	card.add_child(crow)
	col.add_child(card)

	# Emote paketi + oda kur
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_pack_btn = UI.button("EMOTE PAKETİ", UI.PURPLE, Color.WHITE, "", "chest", 30)
	_pack_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pack_btn.custom_minimum_size = Vector2(0, 110)
	_pack_btn.pressed.connect(_open_shop)
	row.add_child(_pack_btn)
	var room := UI.button("ODA KUR", UI.GOLD, UI.DARK, "Yakında", "", 30)
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.pressed.connect(func(): UI.toast(_ui, "Arkadaşla oynama yakında!"))
	row.add_child(room)
	col.add_child(row)

	# Hemen oyna
	var play := UI.button("HEMEN OYNA", UI.MINT, Color("1e4a3c"), "", "", 54)
	play.custom_minimum_size = Vector2(0, 130)
	play.pressed.connect(_play)
	col.add_child(play)
	_update_pack_button()

	# --- Alt gezinme çubuğu
	var nav := PanelContainer.new()
	nav.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	nav.grow_horizontal = Control.GROW_DIRECTION_BOTH
	nav.offset_left = -330
	nav.offset_right = 330
	nav.offset_top = -120
	nav.offset_bottom = -18
	var ns := UI.box(Color("2a1620"), 50, 0)
	nav.add_theme_stylebox_override("panel", ns)
	var nrow := HBoxContainer.new()
	nrow.alignment = BoxContainer.ALIGNMENT_CENTER
	nrow.add_theme_constant_override("separation", 46)
	for n in ["trophy", "star", "house", "chest", "alien"]:
		var holder := PanelContainer.new()
		var hs := StyleBoxFlat.new()
		hs.bg_color = Color(1, 1, 1, 0.12) if n == "house" else Color(0, 0, 0, 0)
		hs.set_corner_radius_all(36)
		hs.content_margin_left = 24
		hs.content_margin_right = 24
		holder.add_theme_stylebox_override("panel", hs)
		holder.add_child(Pixel.rect(Pixel.icon(n), 60))
		nrow.add_child(holder)
	nav.add_child(nrow)
	_ui.add_child(nav)
	_apply_mode()


func _apply_mode() -> void:
	var ready := 0
	for g in MiniGames.LIST:
		if g.ready:
			ready += 1
	_mode_title.text = "3 RASTGELE OYUN"
	_mode_sub.text = "%d mini oyundan 3'ü seçilir" % MiniGames.LIST.size()


func _play() -> void:
	play_requested.emit(index, "party")


## 10 mini oyunun ızgarası: istediğini tek başına oyna.
func _open_picker() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(dim)
	var panel := PanelContainer.new()
	var ps := UI.box(Color("2b1d1d"), 36, 12, UI.GOLD.darkened(0.35))
	ps.set_border_width_all(5)
	ps.border_width_bottom = 14
	ps.content_margin_left = 26
	ps.content_margin_right = 26
	ps.content_margin_top = 14
	ps.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", ps)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	dim.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	panel.add_child(v)
	var head := UI.label("OYUN SEÇ", 46, UI.GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	for g in MiniGames.LIST:
		var card := Button.new()
		card.custom_minimum_size = Vector2(186, 150)
		var col: Color = g.color
		for st in ["normal", "hover", "pressed", "focus"]:
			var bx := UI.box(col if st != "pressed" else col.darkened(0.15), 24, 8, col.darkened(0.45))
			if st == "hover":
				bx.bg_color = col.lightened(0.1)
			card.add_theme_stylebox_override(st, bx)
		var cv := VBoxContainer.new()
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_theme_constant_override("separation", 2)
		var ic := Pixel.rect(Pixel.icon(g.icon), 52)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not g.ready:
			ic.modulate = Color(1, 1, 1, 0.45)
		cv.add_child(ic)
		var nl := UI.label(g.name.to_upper(), 18)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(nl)
		var sl := UI.label(g.sub if g.ready else "YAKINDA", 15, Color(1, 1, 1, 0.9) if g.ready else UI.DARK, g.ready)
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(sl)
		card.add_child(cv)
		var id: String = g.id
		var ok: bool = g.ready
		card.pressed.connect(func():
			if ok:
				play_requested.emit(index, id)
			else:
				UI.toast(dim, "%s yakında geliyor!" % MiniGames.info(id).name))
		grid.add_child(card)
	v.add_child(grid)
	var close := UI.button("KAPAT", UI.CREAM, UI.DARK, "", "", 30)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(dim.queue_free)
	v.add_child(close)


func _update_pack_button() -> void:
	var sub := "Sahipsin" if Profile.emote_pack else "200 elmas"
	var title: Label = _pack_btn.get_meta("title")
	title.text = "EMOTE PAKETİ\n" + sub
	title.label_settings.line_spacing = -8
	_gem_label.text = str(Profile.diamonds)


## Piksel emote paketi mağaza penceresi.
func _open_shop() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(dim)
	var panel := PanelContainer.new()
	var ps := UI.box(Color("3a2350"), 36, 12, UI.PURPLE.darkened(0.4))
	ps.set_border_width_all(5)
	ps.border_width_bottom = 14
	ps.content_margin_left = 40
	ps.content_margin_right = 40
	ps.content_margin_top = 26
	panel.add_theme_stylebox_override("panel", ps)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	dim.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(v)
	var head := UI.label("PİKSEL EMOTE PAKETİ", 46, UI.GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	var info := UI.label("Maçta bas, karakterinin başında patlasın!", 24, Color(1, 1, 1, 0.85), false)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(info)
	var grid := HBoxContainer.new()
	grid.alignment = BoxContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("separation", 20)
	for e in Pixel.EMOTES:
		var cell := VBoxContainer.new()
		var bgp := PanelContainer.new()
		var cs := UI.box(Color(1, 1, 1, 0.1), 20, 0)
		cs.content_margin_left = 10
		cs.content_margin_right = 10
		bgp.add_theme_stylebox_override("panel", cs)
		bgp.add_child(Pixel.rect(Pixel.emote(e), 96))
		cell.add_child(bgp)
		var l := UI.label(Pixel.EMOTES[e].label, 22, Color.WHITE, false)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(l)
		grid.add_child(cell)
	v.add_child(grid)
	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 24)
	var buy: Button
	if Profile.emote_pack:
		buy = UI.button("SAHİPSİN", UI.MINT, Color("1e4a3c"), "", "star", 34)
		buy.disabled = true
	else:
		buy = UI.button("SATIN AL  ·  200", UI.GOLD, UI.DARK, "", "gem", 34)
		buy.pressed.connect(func():
			if Profile.buy_emote_pack():
				dim.queue_free()
				_update_pack_button()
				UI.toast(_ui, "Emote paketi açıldı!")
			else:
				UI.toast(dim, "Yeterli elmas yok"))
	brow.add_child(buy)
	var close := UI.button("KAPAT", UI.CREAM, UI.DARK, "", "", 34)
	close.pressed.connect(dim.queue_free)
	brow.add_child(close)
	v.add_child(brow)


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
	_name.text = look.name


func _process(delta: float) -> void:
	if _display:
		_display.rotation.y += delta * 0.6
