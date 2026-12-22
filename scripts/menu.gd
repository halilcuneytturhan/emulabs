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
	# Rütbe: rozet + kupa sayısı (dokununca profil)
	var rank_btn := Button.new()
	var rs := UI.box(UI.PAPER, 34, 4, Color("e2d6c0"))
	for k in ["normal", "hover", "pressed", "focus"]:
		rank_btn.add_theme_stylebox_override(k, rs)
	rank_btn.custom_minimum_size = Vector2(196, 66)
	rank_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rank_btn.pressed.connect(_open_profile)
	var rb := Rank.Badge.new(Profile.trophies, 54)
	rb.position = Vector2(8, 4)
	rank_btn.add_child(rb)
	var rl := UI.label("%d kupa" % Profile.trophies, 22, UI.NAVY, false)
	rl.position = Vector2(66, 2)
	rank_btn.add_child(rl)
	var rn := UI.label(Rank.tier(Profile.trophies).name, 15, (Rank.tier(Profile.trophies).color as Color).darkened(0.3), false)
	rn.position = Vector2(66, 30)
	rank_btn.add_child(rn)
	top.add_child(rank_btn)
	var clan_b := UI.icon_button("shield", UI.SKY, Color.WHITE, 70)
	clan_b.pressed.connect(_open_clan)
	top.add_child(clan_b)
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
	if not Profile.look_unlocked(index):
		_open_shop("look")
		return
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
const SHOP_UI := preload("res://scripts/shop_ui.gd")


func _open_shop(tab := "hat") -> void:
	var v := UI.modal(_ui, "Mağaza", UI.PINK)
	var sh := SHOP_UI.new()
	sh.look_index = index
	sh.tab = tab
	sh.changed.connect(func():
		_refresh_gems()
		_show(Profile.look_index if Profile.look_unlocked(Profile.look_index) else index))
	v.add_child(sh)
	var note := UI.label("Elmaslar yalnızca oyun oynayarak kazanılır; gerçek para ile satış yoktur. Markalar EMU'ya özgüdür.", 17, UI.NAVY.lerp(UI.KNIT, 0.45), false)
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
	# Rütbe yolu
	var rp := PanelContainer.new()
	var rps := UI.box(Color("f6efe2"), 22, 0, Color("e2d6c0"))
	rps.set_border_width_all(2)
	rps.set_content_margin_all(14)
	rp.add_theme_stylebox_override("panel", rps)
	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 10)
	rh.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in Rank.TIERS.size():
		var t: Dictionary = Rank.TIERS[i]
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 0)
		var bd := Rank.Badge.new(int(t.min), 58)
		bd.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		bd.modulate = Color.WHITE if Profile.trophies >= int(t.min) else Color(1, 1, 1, 0.35)
		cv.add_child(bd)
		var tl := UI.label(t.name, 16, UI.NAVY, false)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(tl)
		var ml := UI.label("%d kupa" % int(t.min), 14, UI.NAVY.lerp(UI.KNIT, 0.4), false)
		ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(ml)
		cv.custom_minimum_size = Vector2(112, 0)
		rh.add_child(cv)
	rp.add_child(rh)
	v.add_child(rp)
	var note := UI.label("Kupalarım: %d  ·  Partide 1. olan +30, 2. olan +12, 3. olan -8 kupa alır." % Profile.trophies, 18, UI.NAVY.lerp(UI.KNIT, 0.35), false)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(note)


## KLAN: kur, amblem seç, davet kodu. Şimdilik cihazda saklanır.
const CLAN_ICONS := ["shield", "star", "trophy", "bolt", "tower", "scissors", "ball", "gem"]
const CLAN_COLORS := [Color("f27bb0"), Color("3a9be0"), Color("34c474"), Color("ee7e32"), Color("8b6cf0"), Color("322e4d")]


func _open_clan() -> void:
	var v := UI.modal(_ui, "Klan", UI.SKY)
	if Profile.clan.is_empty():
		_clan_create(v)
	else:
		_clan_view(v)


func _clan_create(v: VBoxContainer) -> void:
	var sel := {"icon": "shield", "color": CLAN_COLORS[0]}
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	v.add_child(row)
	var prev := _ClanEmblem.new()
	prev.custom_minimum_size = Vector2(170, 190)
	row.add_child(prev)
	var form := VBoxContainer.new()
	form.add_theme_constant_override("separation", 10)
	row.add_child(form)
	var name_e := _line("Klan adı", 18)
	var tag_e := _line("ETİKET", 4)
	form.add_child(UI.label("Klan adı", 22, UI.NAVY, false))
	form.add_child(name_e)
	form.add_child(UI.label("Etiket (2-4 harf)", 22, UI.NAVY, false))
	form.add_child(tag_e)
	var ir := HBoxContainer.new()
	ir.add_theme_constant_override("separation", 8)
	for ic in CLAN_ICONS:
		var b := UI.icon_button(ic, Color("efe6d6"), UI.NAVY, 52)
		var icn: String = ic
		b.pressed.connect(func():
			sel.icon = icn
			prev.icon = icn
			prev.queue_redraw())
		ir.add_child(b)
	form.add_child(ir)
	var cr := HBoxContainer.new()
	cr.add_theme_constant_override("separation", 8)
	for c in CLAN_COLORS:
		var b2 := UI.icon_button("star", c, Color(1, 1, 1, 0.0), 46)
		var cc: Color = c
		b2.pressed.connect(func():
			sel.color = cc
			prev.color = cc
			prev.queue_redraw())
		cr.add_child(b2)
	form.add_child(cr)
	var upd := func(_t := ""):
		prev.tag = tag_e.text.to_upper()
		prev.queue_redraw()
	name_e.text_changed.connect(upd)
	tag_e.text_changed.connect(upd)
	var go := UI.button("KLAN KUR", UI.GREEN, Color.WHITE, "", "shield", 30)
	go.pressed.connect(func():
		var nm := name_e.text.strip_edges()
		var tg := tag_e.text.strip_edges().to_upper()
		if nm.length() < 3 or tg.length() < 2:
			UI.toast(v.get_meta("dim"), "Ad en az 3, etiket en az 2 harf olmalı")
			return
		var chars := "ABCDEFGHJKLMNPRSTUVYZ23456789"
		var code := ""
		for i in 6:
			code += chars[randi() % chars.length()]
		Profile.clan = {"name": nm, "tag": tg, "icon": sel.icon, "color": sel.color, "code": code}
		Profile.save()
		Sfx.play("win", -6.0)
		(v.get_meta("dim") as Node).queue_free()
		_open_clan())
	form.add_child(go)


func _clan_view(v: VBoxContainer) -> void:
	var c: Dictionary = Profile.clan
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	v.add_child(row)
	var em := _ClanEmblem.new()
	em.icon = c.icon
	em.color = c.color
	em.tag = c.tag
	em.custom_minimum_size = Vector2(170, 190)
	row.add_child(em)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 8)
	row.add_child(info)
	info.add_child(UI.label("%s  [%s]" % [c.name, c.tag], 40, UI.NAVY, false))
	var kp := HBoxContainer.new()
	kp.add_theme_constant_override("separation", 10)
	kp.add_child(Rank.Badge.new(Profile.trophies, 44))
	kp.add_child(UI.label("Klan kupası: %d" % Profile.trophies, 24, UI.NAVY, false))
	info.add_child(kp)
	# Üyeler
	var mem := PanelContainer.new()
	var ms := UI.box(Color("f6efe2"), 20, 0, Color("e2d6c0"))
	ms.set_border_width_all(2)
	ms.set_content_margin_all(12)
	mem.add_theme_stylebox_override("panel", ms)
	var mv := VBoxContainer.new()
	mem.add_child(mv)
	var me := HBoxContainer.new()
	me.add_theme_constant_override("separation", 10)
	me.add_child(Icons.View.new("person", 30, UI.PINK))
	var ml := UI.label(Profile.player_name, 24, UI.NAVY, false)
	ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	me.add_child(ml)
	me.add_child(UI.label("LİDER", 20, UI.ORANGE, false))
	mv.add_child(me)
	var wait := UI.label("Üyeler: 1 / 30  ·  Online açılınca arkadaşların kodla katılabilecek.", 18, UI.NAVY.lerp(UI.KNIT, 0.35), false)
	mv.add_child(wait)
	mem.custom_minimum_size = Vector2(520, 0)
	info.add_child(mem)
	var code := HBoxContainer.new()
	code.add_theme_constant_override("separation", 12)
	code.add_child(UI.label("Davet kodu:", 24, UI.NAVY, false))
	code.add_child(UI.pill("person", c.code, false))
	info.add_child(code)
	var leave := UI.button("Klandan ayrıl", Color("e8dfcf"), UI.NAVY, "", "close", 20)
	leave.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	leave.pressed.connect(func():
		Profile.clan = {}
		Profile.save()
		(v.get_meta("dim") as Node).queue_free()
		UI.toast(_ui, "Klandan ayrıldın"))
	info.add_child(leave)


func _line(ph: String, maxlen: int) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = ph
	e.max_length = maxlen
	e.custom_minimum_size = Vector2(380, 56)
	e.add_theme_font_size_override("font_size", 26)
	e.add_theme_color_override("font_color", UI.NAVY)
	var es := UI.box(Color("f6efe2"), 16, 0, Color("e2d6c0"))
	es.set_border_width_all(2)
	es.content_margin_left = 14
	e.add_theme_stylebox_override("normal", es)
	e.add_theme_stylebox_override("focus", es)
	return e


## Klan amblemi: renkli flama + ikon + etiket.
class _ClanEmblem extends Control:
	var icon := "shield"
	var color := Color("f27bb0")
	var tag := ""

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var pts := PackedVector2Array([Vector2(w * 0.12, 0), Vector2(w * 0.88, 0), Vector2(w * 0.88, h * 0.78),
			Vector2(w * 0.5, h), Vector2(w * 0.12, h * 0.78)])
		var sh := PackedVector2Array()
		for p in pts:
			sh.append(p + Vector2(0, 6))
		draw_colored_polygon(sh, Color(0, 0, 0, 0.2))
		draw_colored_polygon(pts, UI.NAVY)
		var inner := PackedVector2Array()
		var c := Vector2(w / 2.0, h * 0.45)
		for p in pts:
			inner.append(c + (p - c) * 0.88)
		draw_colored_polygon(inner, color)
		for i in 9:
			var x := w * 0.18 + i * w * 0.08
			draw_line(Vector2(x, h * 0.06), Vector2(x + 6, h * 0.12), Color(1, 1, 1, 0.3), 2.0)
		Icons.draw(self, icon, c - Vector2(0, h * 0.06), w * 0.42, Color.WHITE)
		if tag != "":
			var f := UI.font_bold()
			var fs := 30
			var tw := f.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var p2 := Vector2((w - tw) / 2.0, h * 0.74)
			draw_string_outline(f, p2, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, UI.NAVY)
			draw_string(f, p2, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


func _open_settings() -> void:
	var v0 := UI.modal(_ui, "Ayarlar", UI.NAVY)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 30)
	v0.add_child(cols)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	cols.add_child(v)
	# Sağ sütun: joystick ayarları
	var js := PanelContainer.new()
	var jss := UI.box(Color("f6efe2"), 24, 0, Color("e2d6c0"))
	jss.set_border_width_all(2)
	jss.set_content_margin_all(18)
	js.add_theme_stylebox_override("panel", jss)
	cols.add_child(js)
	var jv := VBoxContainer.new()
	jv.add_theme_constant_override("separation", 10)
	js.add_child(jv)
	var jh := HBoxContainer.new()
	jh.add_theme_constant_override("separation", 10)
	jh.add_child(Icons.View.new("target", 36, UI.SKY))
	jh.add_child(UI.label("Joystick", 30, UI.NAVY, false))
	jv.add_child(jh)
	jv.add_child(_slider_row("Hassasiyet", 0.6, 1.6, Profile.stick_sens, func(x: float): Profile.stick_sens = x, "%.1fx"))
	jv.add_child(_slider_row("Boyut", 0.8, 1.3, Profile.stick_size, func(x: float): Profile.stick_size = x, "%d%%", 100.0))
	jv.add_child(_slider_row("Ölü bölge", 0.0, 0.3, Profile.stick_dead, func(x: float): Profile.stick_dead = x, "%d%%", 100.0))
	var fr := _toggle_row("person", "Serbest joystick", Profile.stick_float, func(on: bool):
		Profile.stick_float = on
		Profile.save())
	fr.custom_minimum_size = Vector2(380, 0)
	jv.add_child(fr)
	var hint := UI.label("Serbest: ekranın soluna nereye dokunursan joystick orada açılır.", 17, UI.NAVY.lerp(UI.KNIT, 0.4), false)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(380, 0)
	jv.add_child(hint)
	v.add_child(_toggle_row("sound", "Ses ve müzik", Profile.sound, func(on: bool):
		Profile.sound = on
		Sfx.music("menu")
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
	v0.add_child(foot)


## Etiketli kaydırıcı: değişince Profile'a yazar.
func _slider_row(text: String, lo: float, hi: float, val: float, cb: Callable, fmt: String, mul := 1.0) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	var top := HBoxContainer.new()
	var l := UI.label(text, 22, UI.NAVY, false)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(l)
	var vl := UI.label("", 22, UI.SKY.darkened(0.2), false)
	top.add_child(vl)
	col.add_child(top)
	var sl := HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = 0.05 if hi - lo > 0.4 else 0.01
	sl.value = val
	sl.custom_minimum_size = Vector2(380, 40)
	var track := UI.box(Color("e2d6c0"), 10, 0)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	var fill := UI.box(UI.SKY, 10, 0)
	fill.content_margin_top = 6
	fill.content_margin_bottom = 6
	sl.add_theme_stylebox_override("slider", track)
	sl.add_theme_stylebox_override("grabber_area", fill)
	sl.add_theme_stylebox_override("grabber_area_highlight", fill)
	var img := Image.create(36, 36, false, Image.FORMAT_RGBA8)
	for y in 36:
		for x in 36:
			var d := Vector2(x - 17.5, y - 17.5).length()
			if d < 17.5:
				img.set_pixel(x, y, UI.NAVY if d > 13.0 else Color.WHITE)
	var tex := ImageTexture.create_from_image(img)
	sl.add_theme_icon_override("grabber", tex)
	sl.add_theme_icon_override("grabber_highlight", tex)
	var upd := func(x: float):
		vl.text = fmt % (x * mul) if mul != 1.0 else fmt % x
	upd.call(val)
	sl.value_changed.connect(func(x: float):
		cb.call(x)
		upd.call(x)
		Profile.save())
	col.add_child(sl)
	return col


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
	var look: Dictionary = Plush.player_look(index)
	Plush.build_body(_display, look)
	Plush.build_display_limbs(_display, look)
	_display.rotation.y = PI + 0.5
	_display.scale = Vector3.ONE * 0.85
	create_tween().tween_property(_display, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_name.text = look.name
	if Profile.look_unlocked(index):
		_species.text = SPECIES.get(look.species, "")
		Profile.look_index = index
	else:
		_species.text = "Kilitli · Mağazada %d elmas" % Shop.LOOK_PRICE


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
