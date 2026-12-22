extends Node3D
## Ana menü: krem örgü zemin, EMU Labs logosu, döner minder üstünde 3B
## karakter vitrini, parti kartı (OYNA / OYUN SEÇ / MAĞAZA), profil ve ayarlar.

signal play_requested(look_index: int, mode_id: String)

const SHOW_SCALE := 1.18   ## vitrindeki karakter boyu
const CARD_W := 560.0      ## sağdaki parti kartı
const LEFT_H := 78.0       ## sol sütundaki her kutunun boyu
const LEFT_GAP := 14.0
const PASS_H := 66.0       ## üst ortadaki 30 dakikalık Plus düğmesi
const QUEST_W := 200.0     ## parti kartının üst satırındaki görev düğmesi
const LEFT_W := 236.0      ## sol sütun: can, envanter, Plus
const SPECIES := {"tavsan": "Tavşan", "ayi": "Ayı", "kedi": "Kedi", "tilki": "Tilki", "kurbaga": "Kurbağa"}

var index := 0
var _display: Node3D
var _rug: Node3D
var _cam: Camera3D
var _pick: Control
var _plate: Control
var _name: Label
var _species: Label
var _ui: Control
var _gem_label: Label
var _heart_label: Label
var _top: HBoxContainer
var _pass_b: Button
var _heart_time: Label
var _quest_b: Button
var _rank_dot: Control
var _heart_wait: Control
var _t := 0.0


func _ready() -> void:
	Profile.load_data()
	Profile.tick_passes()   # süresi dolan denemeler menü kurulmadan kalksın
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
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.2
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
	_rug.position = Vector3(0, -2.02, 0)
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
	cam.position = Vector3(0.0, 1.0, 9.3)
	add_child(cam)
	cam.look_at(Vector3(0.0, -0.55, 0))
	_cam = cam

	_build_ui()
	get_viewport().size_changed.connect(_place_showcase)
	_offer_gems()
	get_tree().create_timer(0.6).timeout.connect(_moment)
	_show(index)
	_plus_gift()


## Vitrin, sol sütun ile parti kartı arasındaki boşluğa sığan en büyük boyda durur:
## minder isim kartının üstünde biter, kart minderin tam altında ortalanır.
func _place_showcase() -> void:
	var vs := get_viewport().get_visible_rect().size
	var ins := UI.safe_insets(get_viewport())
	var x0 := ins.x + 30.0 + LEFT_W + 4.0
	var x1 := vs.x - ins.z - 30.0 - CARD_W - 4.0
	# 30 dakikalık Plus düğmesi varken kulaklar onun altında kalır
	var head := ins.y + 4.0 + (PASS_H + 20.0 if is_instance_valid(_pass_b) and _pass_b.visible else 0.0)
	_place_pass()
	_plate.custom_minimum_size.x = minf(270.0, x1 - x0 - 180.0)   # oklar kartın altına girmesin
	var floor_y := vs.y - ins.w - 10.0 - _pick.get_combined_minimum_size().y - 2.0
	var mid := _rug.position
	var front := _rug.position + Vector3(0, -0.2, 1.9)
	_cam.h_offset = 0.0
	_cam.v_offset = 0.0
	for i in 60:
		_cam.position = Vector3(0, 0.45, 7.0 + i * 0.1)
		_cam.look_at(Vector3(0.0, -0.4, 0))
		var wide := _cam.unproject_position(Vector3(2.04, -1.85, 0)).x - _cam.unproject_position(Vector3(-2.04, -1.85, 0)).x
		var high := _cam.unproject_position(front).y - _cam.unproject_position(Vector3(0, 2.0, 0)).y
		if wide <= x1 - x0 and high <= floor_y - head:
			break
	# Kamerayı kaydırınca resim aynı oranda kayar: bir birimin kaç piksel ettiğini ölç, hedefe götür
	var at := Vector2(_cam.unproject_position(mid).x, _cam.unproject_position(front).y)
	_cam.h_offset = 1.0
	_cam.v_offset = 1.0
	var per := Vector2(_cam.unproject_position(mid).x, _cam.unproject_position(front).y) - at
	_cam.h_offset = ((x0 + x1) / 2.0 - at.x) / per.x
	_cam.v_offset = (floor_y - at.y) / per.y
	var x := (x0 + x1) / 2.0 - ins.x - 30.0
	_pick.offset_left = x - 300
	_pick.offset_right = x + 300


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
	logo.custom_minimum_size = Vector2(150, 130)
	logo.size = Vector2(150, 130)
	logo.position = Vector2(14, 6)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(logo)

	# --- Logonun altında: canlar (dokununca pencere)
	var hb := Button.new()
	var hs := UI.box(UI.PAPER, 42, 5, Color("e2d6c0"))
	for k in ["normal", "hover", "pressed", "focus"]:
		hb.add_theme_stylebox_override(k, hs)
	hb.position = Vector2(0, 198)
	hb.size = Vector2(LEFT_W, LEFT_H)
	hb.custom_minimum_size = hb.size
	hb.pressed.connect(func():
		Sfx.play("click")
		_open_hearts())
	var hrow := HBoxContainer.new()
	hrow.set_anchors_preset(Control.PRESET_FULL_RECT)
	hrow.offset_bottom = -4
	hrow.offset_left = 16   # kalp, alttaki düğmelerin ikonlarıyla aynı hizada
	hrow.add_theme_constant_override("separation", 10)
	hrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(hrow)
	hrow.add_child(Icons.View.new("heart", 46, UI.RED))
	_heart_label = UI.label("", 36, UI.NAVY, false)
	hrow.add_child(_heart_label)
	_heart_time = UI.label("", 24, UI.NAVY.lerp(UI.KNIT, 0.35), false)
	_heart_time.custom_minimum_size = Vector2(74, 0)
	hrow.add_child(_heart_time)
	root.add_child(hb)
	_refresh_hearts()

	# --- Canların altında: envanter ve üyelik
	var y := 198.0 + LEFT_H + LEFT_GAP
	for q in [["ENVANTER", UI.SKY, "shirt", _open_inventory], ["PLUS", UI.ORANGE, "star", func(): PlusUI.open(_ui)]]:
		_left_button(root, y, q[0], "", q[1], q[2]).pressed.connect(q[3])
		y += LEFT_H + LEFT_GAP
	_gem_ad(root, y)
	_plus_pass(root)

	# --- Sağ üst: elmas, profil, ayarlar
	var top := HBoxContainer.new()
	_top = top
	top.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	top.add_theme_constant_override("separation", 14)
	# Rütbe: rozet + kupa sayısı (dokununca Kupa Yolu)
	var rank_btn := Button.new()
	var rs := UI.box(UI.PAPER, 34, 4, Color("e2d6c0"))
	for k in ["normal", "hover", "pressed", "focus"]:
		rank_btn.add_theme_stylebox_override(k, rs)
	rank_btn.custom_minimum_size = Vector2(196, 66)
	rank_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rank_btn.pressed.connect(_open_rank)
	var rb := Rank.Badge.new(Profile.trophies, 54)
	rb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var rrow := HBoxContainer.new()
	rrow.set_anchors_preset(Control.PRESET_FULL_RECT)
	rrow.offset_bottom = -4   # kartın alt dudağı
	rrow.alignment = BoxContainer.ALIGNMENT_CENTER
	rrow.add_theme_constant_override("separation", 10)
	rrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rank_btn.add_child(rrow)
	rrow.add_child(rb)
	var rtxt := VBoxContainer.new()
	rtxt.alignment = BoxContainer.ALIGNMENT_CENTER
	rtxt.add_theme_constant_override("separation", -9)
	rtxt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rrow.add_child(rtxt)
	var rl := UI.label(Tr.t("%d kupa") % Profile.trophies, 22, UI.NAVY, false)
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rtxt.add_child(rl)
	var rn := UI.label(Rank.tier(Profile.trophies).name, 15, (Rank.tier(Profile.trophies).color as Color).darkened(0.3), false)
	rn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rtxt.add_child(rn)
	_rank_dot = Panel.new()   # alınmamış lig ödülü var
	var dot_s := UI.box(UI.RED, 11, 0)
	dot_s.set_border_width_all(3)
	dot_s.border_color = Color.WHITE
	_rank_dot.add_theme_stylebox_override("panel", dot_s)
	_rank_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rank_dot.position = Vector2(174, -4)
	_rank_dot.size = Vector2(24, 24)
	rank_btn.add_child(_rank_dot)
	_refresh_league()
	top.add_child(rank_btn)
	var clan_b := UI.icon_button("shield", UI.SKY, Color.WHITE, 70)
	clan_b.pressed.connect(_open_clan)
	top.add_child(clan_b)
	var lb_b := UI.icon_button("trophy", UI.GOLD, Color.WHITE, 70)
	lb_b.pressed.connect(_open_leaderboard)
	top.add_child(lb_b)
	var gems := UI.pill("gem", str(Profile.diamonds))
	gems.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gem_label = gems.get_meta("label")
	gems.mouse_filter = Control.MOUSE_FILTER_STOP
	gems.gui_input.connect(func(e: InputEvent):
		# Dokunma da fare olayı olarak gelir; yalnız onu dinle ki iki kez açılmasın
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed \
				and Rect2(Vector2.ZERO, gems.size).has_point(e.position):
			Sfx.play("click")
			_open_shop("gems"))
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
	pick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_pick = pick
	pick.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pick.offset_top = 12
	pick.offset_bottom = 12
	pick.alignment = BoxContainer.ALIGNMENT_CENTER
	pick.add_theme_constant_override("separation", 16)
	var prev := UI.icon_button("left", UI.PAPER, UI.NAVY, 70)
	prev.pressed.connect(func(): _show(index - 1))
	pick.add_child(prev)
	var plate := PanelContainer.new()
	var ps := UI.card(30)
	ps.content_margin_top = 2
	ps.content_margin_bottom = 8
	plate.add_theme_stylebox_override("panel", ps)
	plate.custom_minimum_size = Vector2(270, 0)
	_plate = plate
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", -12)
	_name = UI.label("", 34, UI.NAVY, false)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(_name)
	_species = UI.label("", 19, UI.NAVY.lerp(UI.KNIT, 0.45), false)
	_species.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(_species)
	plate.add_child(pv)
	pick.add_child(plate)
	var next := UI.icon_button("right", UI.PAPER, UI.NAVY, 70)
	next.pressed.connect(func(): _show(index + 1))
	pick.add_child(next)
	root.add_child(pick)
	_place_showcase()

	# --- Sağ: parti kartı
	var cardp := PanelContainer.new()
	cardp.add_theme_stylebox_override("panel", UI.card(40))
	cardp.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	cardp.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	cardp.offset_left = -CARD_W
	# Uzun ekranlarda (tablet) kart uzayıp ortası boş kalmasın: en fazla 720'deki boy.
	var extra := maxf(0.0, (get_viewport().get_visible_rect().size.y - 720.0) / 2.0)
	cardp.offset_top = 112 + extra
	cardp.offset_bottom = -6 - extra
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
		dot.custom_minimum_size = Vector2(20, 12)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tag.add_child(dot)
	tag.add_child(UI.label("  PARTİ MODU", 24, UI.SKY, false))
	var tag_sp := Control.new()
	tag_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tag.add_child(tag_sp)
	_quest_b = UI.button("GÖREVLER", UI.ORANGE, Color.WHITE, "", "check", 20)
	_quest_b.custom_minimum_size = Vector2(QUEST_W, 52)
	_quest_b.pressed.connect(_open_quests)
	tag.add_child(_quest_b)
	_refresh_quests()
	col.add_child(tag)
	col.add_child(UI.label("3 Rastgele Mini Oyun", 44, UI.NAVY, false))
	var sub := UI.label(Tr.t("%d oyundan 3'ü seçilir. En çok kazanan şampiyon!") % MiniGames.LIST.size(), 22, UI.NAVY.lerp(UI.KNIT, 0.4), false)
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
	play.custom_minimum_size.y = 108
	play.pressed.connect(_play)
	# Yumuşak "nefes alan" parlama: dikkat çeker ama göz yormaz
	var breathe := play.create_tween().set_loops()
	breathe.tween_property(play, "modulate", Color(1.07, 1.07, 1.03), 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	breathe.tween_property(play, "modulate", Color.WHITE, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	col.add_child(play)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var choose := UI.button("OYUN SEÇ", UI.SKY, Color.WHITE, "", "grid", 30)
	choose.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choose.custom_minimum_size.y = 92
	choose.pressed.connect(func(): _open_picker())
	row.add_child(choose)
	var shop := UI.button("MAĞAZA", UI.PINK, Color.WHITE, "", "bag", 30)
	shop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop.custom_minimum_size.y = 92
	shop.pressed.connect(func(): _open_shop())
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
	row.add_theme_constant_override("separation", 20)
	v.add_child(row)
	var opts := [
		["online", "Online", "Dünyanın her yerinden gerçek oyuncularla yarış.", UI.GREEN, "globe", "RAKİP BUL"],
		["friends", "Arkadaşlarla", "Oda kur ya da arkadaşının koduyla odasına katıl.", UI.PINK, "people", "ODA AÇ"],
		["bots", "Botlara karşı", "Oyunu ve zorluğu sen seç. İnternet gerekmez.", UI.SKY, "robot", "OYUN SEÇ"],
	]
	for o in opts:
		var b := _mode_card(o[1], o[2], o[3], o[4], o[5])
		var mid: String = o[0]
		b.pressed.connect(func(): _start_mode(mid))
		row.add_child(b)


## Oynama şekli kartı: renkli başlıkta büyük simge, altında ad, açıklama ve düğme.
func _mode_card(title: String, text: String, color: Color, icon: String, go: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(336, 398)
	b.focus_mode = Control.FOCUS_NONE
	var n := UI.box(Color("fffdf8"), 30, 7, Color("e2d6c0"))
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", UI.box(Color("fffdf8"), 30, 7, color))
	b.add_theme_stylebox_override("pressed", UI.box(Color("f6efe2"), 30, 7, color))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UI._juice(b, 1.02)
	var head := Panel.new()
	var hs := StyleBoxFlat.new()
	hs.bg_color = color
	hs.corner_radius_top_left = 30
	hs.corner_radius_top_right = 30
	head.add_theme_stylebox_override("panel", hs)
	head.set_anchors_preset(Control.PRESET_TOP_WIDE)
	head.offset_bottom = 136
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(head)
	# Simge açık bir daire içinde, başlığın tam ortasında
	var disc := Panel.new()
	var ds := StyleBoxFlat.new()
	ds.bg_color = Color(1, 1, 1, 0.22)
	ds.set_corner_radius_all(52)
	disc.add_theme_stylebox_override("panel", ds)
	disc.set_anchors_preset(Control.PRESET_CENTER)
	disc.offset_left = -52
	disc.offset_right = 52
	disc.offset_top = -52
	disc.offset_bottom = 52
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(disc)
	var iv := Icons.View.new(icon, 76, Color.WHITE)
	iv.set_anchors_preset(Control.PRESET_FULL_RECT)
	iv.offset_left = 14
	iv.offset_top = 14
	iv.offset_right = -14
	iv.offset_bottom = -14
	disc.add_child(iv)
	var tv := VBoxContainer.new()
	tv.set_anchors_preset(Control.PRESET_FULL_RECT)
	tv.offset_left = 20
	tv.offset_right = -20
	tv.offset_top = 146
	tv.offset_bottom = -24
	tv.add_theme_constant_override("separation", 2)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(tv)
	var t := UI.label(title, UI.fit_size(Tr.t(title), 36, 290), UI.NAVY, false)
	t.label_settings.font = UI.font_bold()
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tv.add_child(t)
	var d := UI.label(text, 23, UI.NAVY.lerp(UI.KNIT, 0.2), false)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tv.add_child(d)
	var pill := PanelContainer.new()
	var ps := UI.box(color.darkened(0.06), 22, 5)
	ps.content_margin_top = 6
	ps.content_margin_bottom = 10
	ps.shadow_size = 0
	pill.add_theme_stylebox_override("panel", ps)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gl := UI.label(go, 25, Color.WHITE, false)
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gl.label_settings.outline_size = 5
	gl.label_settings.outline_color = color.darkened(0.4)
	pill.add_child(gl)
	tv.add_child(pill)
	b.pressed.connect(func():
		Sfx.play("click")
		Sfx.buzz(10))
	return b


func _start_mode(mid: String) -> void:
	if mid == "bots":
		_open_picker("Botlara karşı")
		return
	if not Online.enabled():
		UI.toast(_ui, "Online şu an kapalı. Botlara karşı oynayabilirsin.")
		return
	if mid == "online":
		play_requested.emit(index, "lobby:online")
	else:
		_open_friends()


## LİDERLİK: bu hafta en çok kupa kazananlar ve tüm zamanlar (online); iPhone'da Game Center düğmesi.
func _open_leaderboard() -> void:
	var v := UI.modal(_ui, "Liderlik", UI.GOLD)
	if Online.enabled():
		var tabs := HBoxContainer.new()
		tabs.add_theme_constant_override("separation", 12)
		v.add_child(tabs)
		var body := VBoxContainer.new()
		body.custom_minimum_size = Vector2(640, 0)
		body.add_theme_constant_override("separation", 10)
		v.add_child(body)
		var turn := [0]   # hızlı sekme değişince eski cevap çizilmesin
		var bs := []
		for t in [["BU HAFTA", true], ["TÜM ZAMANLAR", false]]:
			var b := UI.button(t[0], UI.GOLD, Color.WHITE, "", "", 24)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size.y = 60
			tabs.add_child(b)
			bs.append(b)
			b.pressed.connect(func():
				for x in bs:
					x.modulate = Color.WHITE if x == b else Color(1, 1, 1, 0.5)
				turn[0] += 1
				_fill_board(body, t[1], turn))
		bs[1].modulate = Color(1, 1, 1, 0.5)
		_fill_board(body, true, turn)
	else:
		v.add_child(UI.label("Online kurulunca dünya sıralaması burada görünür.", 26, UI.NAVY, false))
	if Native.available():
		var gc := UI.button("GAME CENTER", UI.NAVY, Color.WHITE, "", "trophy", 24)
		gc.custom_minimum_size.y = 60
		gc.pressed.connect(func():
			if not Native.gc_open():
				UI.toast(_ui, "iPhone Ayarlar'da Game Center'a giriş yap, sonra tekrar dene."))
		v.add_child(gc)


func _fill_board(body: VBoxContainer, week: bool, turn: Array) -> void:
	var mine: int = turn[0]
	for c in body.get_children():
		c.queue_free()
	var high := clampf(get_viewport().get_visible_rect().size.y - 400.0, 200.0, 400.0)
	var st := UI.label("Yükleniyor...", 26, UI.NAVY, false)
	st.custom_minimum_size = Vector2(0, high)   # liste gelince pencere zıplamasın
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	body.add_child(st)
	await Online.inst.sync_profile()
	var r: Dictionary = await Online.inst.call_rpc("weekly_leaderboard" if week else "leaderboard")
	if not is_instance_valid(body) or turn[0] != mine:
		return
	if week and int(r.get("code", 0)) == 404:   # sunucuya yeni şema daha yüklenmemiş
		st.text = "Haftalık sıralama yakında açılıyor."
		return
	var rows = r.data.get("rows") if week and r.data is Dictionary else r.data
	if not r.ok or not (rows is Array):
		st.text = Tr.t("Yüklenemedi: %s") % Tr.t(r.error)
		return
	if rows.is_empty():
		st.text = "Bu hafta henüz kupa kazanan yok.\nİlk sen ol!"
	else:
		st.queue_free()
		var sc := ScrollContainer.new()
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.custom_minimum_size = Vector2(640, high)
		body.add_child(sc)
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation", 6)
		sc.add_child(list)
		for i in rows.size():
			list.add_child(_board_row(i + 1, rows[i]))
	if week:
		var me = r.data.get("me")
		var left := maxi(0, int(r.data.get("secs", 0)))
		var when := Tr.t("%d gün") % ceili(left / 86400.0) if left > 86400 else Tr.t("%d saat") % ceili(left / 3600.0)
		var text := Tr.t("Sıran: %d  ·  %d kupa") % [int(me.rank), int(me.trophies)] if me is Dictionary else Tr.t("Parti kazan, listeye gir")
		var foot := UI.label(text + "  ·  " + Tr.t("Sıfırlanmasına %s") % when, 20, UI.NAVY.lerp(UI.KNIT, 0.35), false)
		foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(foot)


func _board_row(n: int, p: Dictionary) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.custom_minimum_size = Vector2(0, 50)
	var no := UI.label("%d." % n, 28, UI.GOLD.darkened(0.3), false)
	no.custom_minimum_size = Vector2(50, 0)
	h.add_child(no)
	var pid := str(p.get("id", ""))
	var nm := UI.label(Online.display_name(pid, str(p.name)), 28, UI.PINK if pid == Online.uid() else UI.NAVY, false)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(nm)
	h.add_child(UI.label(Tr.t("%d kupa") % int(p.trophies), 24, UI.NAVY.lerp(UI.KNIT, 0.2), false))
	h.add_child(Online.player_menu_button(_ui, pid, str(p.name),
		func(): nm.text = Online.display_name(pid, str(p.name))))
	return h


## ARKADAŞLARLA: solda oda kur, sağda 5 harfli kodla katıl.
func _open_friends() -> void:
	var v := UI.modal(_ui, "Arkadaşlarla", UI.PINK)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	v.add_child(row)
	var left := _friend_card(row, "star", UI.PINK, "Oda kur", "Sana 5 harfli bir kod verilir. Kodu arkadaşlarına gönder, gelince oyunu başlat.")
	var create := UI.button("ODA KUR", UI.PINK, Color.WHITE, "", "", 32)
	create.pressed.connect(func(): play_requested.emit(index, "lobby:create"))
	left.add_child(create)
	var right := _friend_card(row, "person", UI.GREEN, "Odaya katıl", "Arkadaşının gönderdiği kodu yaz ve odasına gir.")
	var code := _line("KOD", 5)
	code.custom_minimum_size = Vector2(0, 70)
	code.alignment = HORIZONTAL_ALIGNMENT_CENTER
	code.set_meta("below", 96.0)   # klavye açıkken KATIL düğmesi de görünsün
	code.add_theme_font_size_override("font_size", 38)
	_limit(code, true)
	code.get_theme_stylebox("normal").content_margin_left = 70   # sayaç payı kadar: kod tam ortada
	code.text_changed.connect(func(_t: String):
		if code.text != code.text.to_upper():
			var at := code.caret_column
			code.text = code.text.to_upper()
			code.caret_column = at)
	right.add_child(code)
	var join := UI.button("KATIL", UI.GREEN, Color.WHITE, "", "", 32)
	var go := func(_x := ""):
		var c := code.text.strip_edges().to_upper()
		if c.length() != 5:
			UI.toast(_ui, "Kod 5 harf olmalı")
			return
		play_requested.emit(index, "lobby:join:" + c)
	join.pressed.connect(go)
	code.text_submitted.connect(go)
	right.add_child(join)
	var note := UI.label("En fazla 4 kişi oynar, boş yerleri botlar doldurur.", 20, UI.NAVY.lerp(UI.KNIT, 0.35), false)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(note)


func _friend_card(row: Control, icon: String, color: Color, title: String, text: String) -> VBoxContainer:
	var p := PanelContainer.new()
	var st := UI.box(Color("f6efe2"), 28, 0, Color("e2d6c0"))
	st.set_border_width_all(2)
	st.set_content_margin_all(22)
	p.add_theme_stylebox_override("panel", st)
	p.custom_minimum_size = Vector2(430, 370)
	row.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var b := _game_badge({"icon": icon, "color": color}, 72)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	var t := UI.label(title, 32, UI.NAVY, false)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var d := UI.label(text, 20, UI.NAVY.lerp(UI.KNIT, 0.35), false)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(380, 0)
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(d)
	return v


func _refresh_hearts() -> void:
	var wait := Profile.tick_hearts()
	var clock := "%d:%02d" % [int(ceil(wait)) / 60, int(ceil(wait)) % 60]
	_heart_label.text = "%d/%d" % [Profile.hearts, Profile.heart_cap()]
	_heart_time.visible = wait > 0.0
	_heart_time.text = clock
	if is_instance_valid(_heart_wait):
		_heart_wait.call("show_wait", Profile.hearts, clock if wait > 0.0 else "")


## Pencerenin canlı kısmı: kalpler (5, Plus'ta 8) ve sıradaki cana kalan süre.
class _HeartRow extends VBoxContainer:
	var _views: Array = []
	var _text: Label

	func _init() -> void:
		add_theme_constant_override("separation", 8)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 14)
		add_child(row)
		for i in Profile.heart_cap():
			var iv := Icons.View.new("heart", 78 if Profile.heart_cap() <= 5 else 62, UI.RED)
			row.add_child(iv)
			_views.append(iv)
		_text = UI.label("", 26, UI.NAVY, false)
		_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(_text)

	func show_wait(n: int, clock: String) -> void:
		for i in _views.size():
			_views[i].color = UI.RED if i < n else Color("e2d6c0")
			_views[i].queue_redraw()
		_text.text = "Canların dolu" if clock == "" else Tr.t("Sıradaki can: %s") % clock


func _open_hearts() -> void:
	Profile.tick_hearts()
	var v := UI.modal(_ui, "Canın bitti" if Profile.hearts == 0 else "Canların", UI.RED)
	var dim: Control = v.get_meta("dim")
	var hr := _HeartRow.new()
	_heart_wait = hr
	v.add_child(hr)
	_refresh_hearts()
	var t := UI.label("Her oyun, parti ya da online maç 1 can ister. Madalya kazanırsan, partide ilk ikiye girersen ya da iki kişilik maçı kazanırsan canın sende kalır. 15 dakikada bir can dolar.", 22, UI.NAVY, false)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.custom_minimum_size = Vector2(640, 0)
	v.add_child(t)
	if Profile.hearts >= Profile.heart_cap():
		return
	# Canı erken doldurmanın iki yolu: reklam (+2) ya da elmas (hepsi)
	var watch := UI.button(_heart_ad_text(), UI.PINK, Color.WHITE, "", "heart", 28)
	v.add_child(watch)
	var note := UI.label("Şu an hazır reklam yok, biraz sonra tekrar dene.", 20, UI.NAVY.lerp(UI.KNIT, 0.35), false)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(note)
	var show_it := func():
		var left := Ads.hearts_left() > 0
		watch.visible = left and Ads.hearts_ready() and Ads.heart_gain() > 0
		note.visible = not watch.visible and Ads.heart_gain() > 0
		note.text = "Şu an hazır reklam yok, biraz sonra tekrar dene." if left else "Bugünkü can hakkın bitti, yarın yenilenir."
	show_it.call()
	var tm := Timer.new()   # reklam pencere açıkken de hazır olabilir
	tm.wait_time = 0.5
	tm.autostart = true
	v.add_child(tm)
	tm.timeout.connect(show_it)
	watch.pressed.connect(func():
		watch.disabled = true
		tm.stop()
		Ads.reward_hearts(func(won: bool):
			var got := Ads.take_hearts() if won else 0
			if not is_inside_tree():
				return
			_refresh_hearts()
			if got > 0:
				Sfx.play("coin")
				UI.toast(_ui, Tr.t("+%d kalp kazandın!") % got)
			if is_instance_valid(dim):
				dim.queue_free()))
	var fill := UI.button(Tr.t("HEPSİNİ DOLDUR  ·  %d") % Profile.HEARTS_PRICE, UI.GREEN, Color.WHITE, "", "gem", 28)
	fill.pressed.connect(func():
		if Profile.refill_hearts():
			Sfx.play("coin")
			_refresh_gems()
			_refresh_hearts()
			dim.queue_free()
			UI.bought(_ui, "Canların doldu!")
		elif Profile.diamonds < Profile.HEARTS_PRICE:
			UI.gem_short(_ui, Profile.HEARTS_PRICE, "MAĞAZAYA GİT", "bag", func():
				_close_all()
				_open_shop("gems"), "TAMAM", "", _refresh_gems))
	v.add_child(fill)
	if Native.available() and not Profile.notify:
		var bell := UI.button("CANLARIM DOLUNCA HABER VER", Color("e8dfcf"), UI.NAVY, "", "", 22)
		bell.pressed.connect(func():
			bell.disabled = true
			Native.ask_notify(func(ok: bool):
				Profile.notify = ok
				Profile.save()
				if is_instance_valid(bell):
					bell.visible = false
				if is_inside_tree():
					UI.toast(_ui, "Canların dolunca haber vereceğiz!" if ok else "Bildirim izni kapalı. iPhone Ayarlar'dan açabilirsin.")))
		v.add_child(bell)


func _heart_ad_text() -> String:
	return Tr.t("+%d KALP AL" if Profile.plus else "REKLAM İZLE  ·  +%d KALP") % Ads.heart_gain()


## Sol sütun düğmesi: hepsi aynı boyda, ikonlar ve yazılar alt alta aynı hizada.
func _left_button(root: Control, y: float, title: String, sub: String, color: Color, icon: String) -> Button:
	var room := LEFT_W - 68.0 - 14.0
	var b := UI.button(title, color, Color.WHITE, sub, "", UI.fit_size(Tr.t(title), 26 if sub == "" else 23, room))
	var row: HBoxContainer = b.get_children().filter(func(c): return c is HBoxContainer)[0]
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.offset_left = 22
	var iv := UI.icon_view(icon, 32, Color.WHITE)
	row.add_child(iv)
	row.move_child(iv, 0)
	b.position = Vector2(0, y)
	b.custom_minimum_size = Vector2(LEFT_W, LEFT_H)
	root.add_child(b)
	b.set_deferred("size", b.custom_minimum_size)   # iki satırlı düğmenin eski, büyük boyu kalmasın
	return b


## Plus üyesinin günlük elması: ana sayfa açılınca kendiliğinden gelir. Üyelik ana sayfadayken açılırsa da.
func _plus_gift() -> void:
	if Iap.inst and not Iap.inst.changed.is_connected(_plus_gift):
		Iap.inst.changed.connect(_plus_gift)
	var n := Profile.claim_plus()
	_refresh_gems()
	_refresh_hearts()
	if n > 0:
		Sfx.play("coin")
		UI.bought(_ui, Tr.t("+%d elmas kazandın!") % n, "Plus günlük hediyen")


## Ana sayfaya dönünce en çok bir pencere: 30 dakikalık Plus bitti, az önce reklam çıktı ya da altın madalya sonrası puan.
func _moment() -> void:
	if _ui.get_children().any(func(c): return c is ColorRect):
		return   # açık pencerenin üstüne çıkmaz
	if Profile.pass_over:
		Profile.pass_over = false
		if Iap.can_offer_plus():
			PlusUI.open(_ui, "Plus süren doldu, devam edelim mi?")
			return
	if Ads.upsell_due() and Iap.can_offer_plus():
		Ads.upsell_shown()
		PlusUI.open(_ui, "Reklamsız oynamak ister misin?")
	elif Native.review_due():
		Native.review()


## Arada bir ana sayfada çıkan teklif: "Reklam izle, %d elmas kazan".
func _offer_gems() -> void:
	await get_tree().create_timer(0.9).timeout
	if not is_inside_tree() or _ui.get_children().any(func(c): return c is ColorRect) or not Ads.offer_due():
		return
	var v := UI.modal(_ui, "Bedava elmas", UI.GREEN)
	var dim: Control = v.get_meta("dim")
	var iv := Icons.View.new("gem", 110, UI.SKY)
	iv.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(iv)
	var t := UI.label(Tr.t("Kısa bir reklam izle, %d elmas kazan!") % Ads.FREE_GEMS, 28, UI.NAVY, false)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.custom_minimum_size = Vector2(560, 0)
	v.add_child(t)
	var n := UI.label(Tr.t("Bugün %d hak") % Ads.free_left(), 20, UI.NAVY.lerp(UI.KNIT, 0.35), false)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(n)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	var no := UI.button("ŞİMDİ DEĞİL", Color("efe6d6"), UI.NAVY, "", "", 26)
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	no.pressed.connect(dim.queue_free)
	row.add_child(no)
	var ok := UI.watch_button(_ui, dim, _refresh_gems)
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(ok)


## En üstte, ortada: reklam izle, 30 dakika Plus ol (günde 1). Açıkken kalan süreyi gösterir.
func _plus_pass(root: Control) -> void:
	var b := UI.button("30 DAKİKA PLUS OL", UI.ORANGE, Color.WHITE, "Reklam izle", "star", 26)
	_pass_b = b
	b.set_meta("pass", true)
	root.add_child(b)
	var tl: Label = b.get_meta("title")
	var sub: Label = tl.get_parent().get_child(1)
	tl.label_settings = tl.label_settings.duplicate()
	var show_it := func():
		var left := Profile.pass_left()
		var active := left > 0.0 and not Profile.member
		tl.text = "PLUS AÇIK" if active else "30 DAKİKA PLUS OL"
		sub.text = "%d:%02d" % [int(left) / 60, int(left) % 60] if active else ("Reklam izle" if Ads.reward_ready() else "Hazırlanıyor...")
		var was := b.visible
		b.visible = active or (Profile.pass_free() and (Ads.reward_ready() or Ads.reward_soon()))
		b.disabled = not active and not Ads.reward_ready()
		if was != b.visible:
			_place_showcase()
	show_it.call_deferred()
	var tm := Timer.new()
	tm.wait_time = 0.5
	tm.autostart = true
	b.add_child(tm)
	tm.timeout.connect(show_it)
	b.pressed.connect(func():
		if Profile.pass_left() > 0.0:
			PlusUI.open(_ui)
		else:
			_open_pass())


## Düğme, logo ile sağ üstteki kümenin arasındaki boşluğa sığar.
func _place_pass() -> void:
	if not is_instance_valid(_pass_b) or not is_instance_valid(_top):
		return
	var ins := UI.safe_insets(get_viewport())
	var wide := get_viewport().get_visible_rect().size.x - ins.x - ins.z - 60.0
	var x0 := 236.0
	var x1 := wide - _top.get_combined_minimum_size().x - 12.0
	var w := minf(340.0, x1 - x0)
	var tl: Label = _pass_b.get_meta("title")
	tl.label_settings.font_size = UI.fit_size(Tr.t("30 DAKİKA PLUS OL"), 24, w - 86.0)
	_pass_b.custom_minimum_size = Vector2(w, PASS_H)
	_pass_b.size = _pass_b.custom_minimum_size
	_pass_b.position = Vector2((x0 + x1 - w) / 2.0, 0)


func _open_pass() -> void:
	var v := UI.modal(_ui, "30 dakika Plus ol", UI.ORANGE)
	var dim: Control = v.get_meta("dim")
	for s in ["Oyun aralarında reklam çıkmaz.", Tr.t("%d yerine %d can.") % [Profile.HEARTS_FREE, Profile.HEARTS_PLUS],
			"Adın altın yazılır, okun altın olur.", "Üyelere özel karakterler ve parçalar."]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		h.add_child(Icons.View.new("check", 32, UI.GREEN))
		h.add_child(UI.label(s, 24, UI.NAVY, false))
		v.add_child(h)
	var n := UI.label("Günde 1 kez. Süre bitince kendiliğinden kapanır, ücret alınmaz. Her günkü 50 elmas hediyesi yalnız abonelere gelir.", 19, UI.NAVY.lerp(UI.KNIT, 0.35), false)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.custom_minimum_size = Vector2(600, 0)
	v.add_child(n)
	var ok := UI.button("REKLAM İZLE  ·  30 DAKİKA PLUS", UI.ORANGE, Color.WHITE, "", "play", 28)
	ok.pressed.connect(func():
		ok.disabled = true
		Ads.reward(func(won: bool):
			var got := won and Profile.start_pass()
			if is_instance_valid(dim):
				dim.queue_free()
			if not got or not is_inside_tree():
				return
			Sfx.play("coin")
			_show(index)
			_refresh_hearts()
			UI.toast(_ui, "30 dakika boyunca Plus üyesisin!")))
	v.add_child(ok)


## Ana sayfadaki bedava elmas: mağazadakiyle aynı günlük hak.
func _gem_ad(root: Control, y: float) -> void:
	var gain := Tr.t("+%d elmas") % Ads.FREE_GEMS
	var b := _left_button(root, y, "REKLAM İZLE", gain, UI.GREEN, "play")
	b.set_meta("gem_ad", true)
	# Alt yazı UI.button içindeki ikinci etiket: kazanç ya da "Hazırlanıyor..."
	var sub: Label = b.get_meta("title").get_parent().get_child(1)
	var watching := [false]
	var show_it := func():
		if watching[0]:
			return
		var done := Ads.free_left() <= 0   # hak bitti: kaybolmaz, yarını söyler
		b.visible = done or Ads.reward_ready() or Ads.reward_soon()
		b.disabled = not Ads.free_open()
		sub.text = "Yarın yenilenir" if done else (gain if Ads.reward_ready() else "Hazırlanıyor...")
	show_it.call()
	var tm := Timer.new()   # reklam bu ekran açıkken de hazır olabilir
	tm.wait_time = 0.5
	tm.autostart = true
	b.add_child(tm)
	tm.timeout.connect(show_it)
	b.pressed.connect(func():
		b.disabled = true
		watching[0] = true
		Ads.reward(func(won: bool):
			var got := won and Ads.take_free()
			if not is_instance_valid(b):
				return
			watching[0] = false
			show_it.call()
			if got:
				Sfx.play("coin")
				_refresh_gems()
				UI.toast(_ui, Tr.t("+%d elmas kazandın!") % Ads.FREE_GEMS)))


func _refresh_gems() -> void:
	_gem_label.text = str(Profile.diamonds)


# ------------------------------------------------------------ Pencereler

## Oyun Seç: fotoğraflı kartlar + tür filtreleri, aşağı kaydırılır.
const GAME_KINDS := [
	["Hepsi", Color("322e4d"), []],
	["Savaş", Color("ef5a5a"), ["mizrak", "ponpon", "yumaksavasi", "kalkan", "minder"]],
	["Yarış", Color("3a9be0"), ["ralli", "parkur", "sisormani", "kopru", "kule", "dugme"]],
	["Hayatta Kal", Color("ee7e32"), ["karolar", "sis", "ip", "saklambac", "makasci", "sicakyumak", "renk"]],
	["Beceri", Color("34c474"), ["futbol", "boling", "pasta", "hafiza"]],
]


const RANDOM_CARD := {"id": "party:bots", "name": "Rastgele", "sub": "Rulet seçsin, 3 oyunluk parti", "icon": "dice", "color": Color("8b6cf0")}
const LEVELS := [["Kolay", Color("34c474")], ["Orta", Color("f7a823")], ["Zor", Color("ef5a5a")]]


## Bot zorluğu: Kolay / Orta / Zor. Seçim kaydedilir, bir sonraki oyunda geçerlidir.
func _level_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(Icons.View.new("robot", 40, UI.NAVY))
	var l := UI.label("Bot seviyesi", 22, UI.NAVY, false)
	l.size_flags_vertical = Control.SIZE_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	var btns: Array[Button] = []
	var paint := func() -> void:
		for i in btns.size():
			_chip_style(btns[i], LEVELS[i][1], i == Profile.bot_level)
	for i in LEVELS.size():
		var b := Button.new()
		b.text = LEVELS[i][0]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", UI.font())
		b.add_theme_font_size_override("font_size", 22)
		b.custom_minimum_size = Vector2(96, 52)
		b.pressed.connect(func():
			Sfx.play("click")
			Profile.bot_level = i
			Profile.save()
			paint.call())
		row.add_child(b)
		btns.append(b)
	paint.call()
	return row


func _open_picker(title := "Oyun Seç") -> void:
	var v := UI.modal(_ui, title, UI.SKY)
	var head: HBoxContainer = v.get_child(0)
	var lv := _level_row()
	head.add_child(lv)
	head.move_child(lv, head.get_child_count() - 2)   # kapat düğmesinin solu
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 10)
	v.add_child(chips)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 12
	var ins := UI.safe_insets(get_viewport())
	var room := get_viewport().get_visible_rect().size.y - 2.0 * maxf(ins.y, ins.w) - 250.0
	sc.custom_minimum_size = Vector2(1114, minf(room, 620.0))
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	box.add_child(sc)
	box.add_child(UI.MoreHint.new(sc))   # aşağıda başka oyunlar var
	v.add_child(box)
	var grid := GridContainer.new()
	grid.columns = 3   # büyük kartlar: ikinci sıra yarım görünür, devamı olduğu belli olur
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	sc.add_child(grid)
	var cards := {}
	grid.add_child(_game_card(RANDOM_CARD))   # her türde ilk sırada
	for g in MiniGames.LIST:
		var card := _game_card(g)
		grid.add_child(card)
		cards[g.id] = card
	var buttons: Array[Button] = []
	var pick_kind := func(sel: int) -> void:
		for i in buttons.size():
			_chip_style(buttons[i], GAME_KINDS[i][1], i == sel)
		for id in cards:
			cards[id].visible = sel == 0 or id in GAME_KINDS[sel][2]
		sc.scroll_vertical = 0
	for i in GAME_KINDS.size():
		var b := Button.new()
		b.text = GAME_KINDS[i][0]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", UI.font())
		b.add_theme_font_size_override("font_size", 22)
		b.custom_minimum_size = Vector2(0, 52)
		b.pressed.connect(func():
			Sfx.play("click")
			pick_kind.call(i))
		chips.add_child(b)
		buttons.append(b)
	pick_kind.call(0)


func _chip_style(b: Button, color: Color, on: bool) -> void:
	var st := UI.box(color if on else Color("efe6d6"), 26, 0)
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	st.shadow_size = 0
	for k in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(k, st)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, Color.WHITE if on else UI.NAVY)


func _game_card(g: Dictionary) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(358, 264)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS   # parmakla kaydırma kartın üstünden de çalışsın
	var n := UI.box(Color("fffdf8"), 22, 5, Color("e2d6c0"))
	n.shadow_size = 4
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", UI.box(Color("fffdf8"), 22, 5, g.color))
	b.add_theme_stylebox_override("pressed", UI.box(Color("efe5d4"), 22, 5, g.color))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var photo := _Photo.new()
	photo.tex = MiniGames.preview(g.id)
	photo.back = g.color
	photo.set_anchors_preset(Control.PRESET_TOP_WIDE)
	photo.offset_bottom = 186
	b.add_child(photo)
	var badge := _game_badge(g, 62)
	badge.position = Vector2(12, 114)
	badge.size = Vector2(62, 62)
	b.add_child(badge)
	var tv := VBoxContainer.new()
	tv.set_anchors_preset(Control.PRESET_FULL_RECT)
	tv.offset_top = 188
	tv.offset_bottom = -7
	tv.offset_left = 12
	tv.offset_right = -12
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_theme_constant_override("separation", -8)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.add_child(UI.label(g.name, UI.fit_size(Tr.t(g.name), 29, 326), UI.NAVY, false))
	tv.add_child(UI.label(g.sub, UI.fit_size(Tr.t(g.sub), 20, 326), UI.NAVY.lerp(UI.KNIT, 0.4), false))
	b.add_child(tv)
	var id: String = g.id
	b.pressed.connect(func():
		Sfx.play("click")
		Profile.look_index = index
		Profile.save()
		play_requested.emit(index, id))
	return b


## Üst köşeleri yuvarlak oyun fotoğrafı.
class _Photo extends Control:
	var tex: Texture2D
	var back := Color.GRAY

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := 22.0
		var pts := PackedVector2Array([Vector2(0, size.y)])
		for i in 9:
			var a := PI + PI / 2.0 * i / 8.0
			pts.append(Vector2(r, r) + Vector2(cos(a), sin(a)) * r)
		for i in 9:
			var a := -PI / 2.0 + PI / 2.0 * i / 8.0
			pts.append(Vector2(size.x - r, r) + Vector2(cos(a), sin(a)) * r)
		pts.append(size)
		if tex == null:
			draw_colored_polygon(pts, back)
			return
		# Fotoğrafı oranını bozmadan ortadan kırp
		var ts := tex.get_size()
		var k := maxf(size.x / ts.x, size.y / ts.y)
		var uv := PackedVector2Array()
		for p in pts:
			uv.append(((p - size / 2.0) / k + ts / 2.0) / ts)
		draw_colored_polygon(pts, Color.WHITE, uv, tex)


## Piksel emote paketi (oyun içi elmasla).
const SHOP_UI := preload("res://scripts/shop_ui.gd")


func _close_all() -> void:
	for d in _ui.get_children():
		if d is ColorRect:
			d.queue_free()


func _open_shop(tab := "hat") -> void:
	var sh := _wardrobe("Mağaza", UI.PINK, tab, false)
	sh.play_wanted.connect(func():
		_close_all()
		_open_modes())


## Satın alınan ürünler ve açık karakterler: dokun, giy ya da çıkar.
func _open_inventory() -> void:
	var sh := _wardrobe("Envanter", UI.SKY, "all", true)
	sh.shop_wanted.connect(func():
		_close_all()
		_open_shop())


## Mağaza ve envanterin ortak penceresi; başlıkta elmas sayısı durur.
func _wardrobe(title: String, accent: Color, tab: String, owned: bool) -> Node:
	var v := UI.modal(_ui, title, accent)
	v.add_theme_constant_override("separation", 10)
	var head := v.get_child(0)
	if not owned:
		var note := UI.label("Elmaslar oyun içinde geçer, paraya çevrilemez. Markalar EMU'ya özgüdür.", 15, UI.NAVY.lerp(UI.KNIT, 0.45), false)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		note.size_flags_vertical = Control.SIZE_FILL
		note.custom_minimum_size = Vector2(400, 0)
		head.add_child(note)
	var gems := UI.pill("gem", str(Profile.diamonds))
	gems.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(gems)
	head.move_child(head.get_child(2), -1)   # kapat düğmesi en sağda
	var sh := SHOP_UI.new()
	sh.look_index = index
	sh.tab = tab
	sh.owned = owned
	sh.changed.connect(func():
		_refresh_gems()
		(gems.get_meta("label") as Label).text = str(Profile.diamonds)
		_show(Profile.look_index if Profile.look_unlocked(Profile.look_index) else index))
	v.add_child(sh)
	# Elmas sayısına dokununca doğrudan elmas sekmesi
	gems.mouse_filter = Control.MOUSE_FILTER_STOP
	gems.set_meta("to_gems", true)
	gems.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed \
				and Rect2(Vector2.ZERO, gems.size).has_point(e.position):
			Sfx.play("click")
			if owned:
				_close_all()
				_open_shop("gems")
			else:
				sh._set_tab("gems"))
	return sh


func _open_profile() -> void:
	var v := UI.modal(_ui, "Profil", UI.PINK)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.add_child(UI.label("İsim", 34, UI.NAVY, false))
	var name_edit := _line("İsim", 14)
	name_edit.text = Profile.player_name
	name_edit.custom_minimum_size = Vector2(330, 60)
	name_edit.add_theme_font_size_override("font_size", 30)
	_limit(name_edit, false)
	row.add_child(name_edit)
	var ok := UI.icon_button("check", UI.GREEN, Color.WHITE, 62)
	row.add_child(ok)
	var dim: Node = v.get_meta("dim")
	# Onay düğmesi yalnız değişiklik varken canlı görünür
	var refresh := func(_x := ""):
		ok.modulate.a = 1.0 if name_edit.text.strip_edges() != Profile.player_name else 0.4
	var confirm := func(_x := ""):
		var clean := name_edit.text.strip_edges()
		if clean.length() < 2:
			UI.toast(dim, "İsim en az 2 harf olmalı")
			return
		name_edit.text = clean
		name_edit.release_focus()
		if clean != Profile.player_name:
			Profile.player_name = clean
			Profile.save()
			Sfx.play("click")
			UI.toast(dim, "İsmin kaydedildi")
		refresh.call()
	name_edit.text_changed.connect(refresh)
	name_edit.text_submitted.connect(confirm)
	ok.pressed.connect(confirm)
	refresh.call()
	v.add_child(row)
	var nh := UI.label("Online'da diğer oyunculara görünür. Gerçek adını yazma; uygunsuz adlar \"Emuci\" olur.", 17, UI.NAVY.lerp(UI.KNIT, 0.4), false)
	nh.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nh.custom_minimum_size = Vector2(520, 0)
	v.add_child(nh)
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 14)
	var rate := 0 if Profile.played == 0 else int(100.0 * Profile.wins / Profile.played)
	for s in [["Oynanan", str(Profile.played), UI.SKY], ["Kazanılan", str(Profile.wins), UI.GREEN],
			["Başarı", Tr.t("%%%d") % rate, UI.ORANGE], ["Elmas", str(Profile.diamonds), UI.PINK]]:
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


## KUPA YOLU: şu anki lig, sonraki lige kalan kupa ve bütün ligler.
## Günlük üç görev: ilerleme ve ödül düğmesi.
func _open_quests() -> void:
	var v := UI.modal(_ui, "Günlük Görevler", UI.ORANGE)
	var dim: Control = v.get_meta("dim")
	var list := Quests.today()
	for i in list.size():
		var q: Dictionary = list[i]
		var p := PanelContainer.new()
		var ps := UI.box(Color("f6efe2"), 22, 0)
		ps.set_content_margin_all(14)
		ps.content_margin_left = 22
		p.add_theme_stylebox_override("panel", ps)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 20)
		p.add_child(row)
		var c := VBoxContainer.new()
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.custom_minimum_size = Vector2(460, 0)
		row.add_child(c)
		c.add_child(UI.label(q.text, UI.fit_size(q.text, 26, 460.0), UI.NAVY, false))
		var br := HBoxContainer.new()
		br.add_theme_constant_override("separation", 12)
		c.add_child(br)
		var bar := _bar(float(q.n) / float(q.goal), UI.GREEN if q.n >= q.goal else UI.ORANGE)
		bar.custom_minimum_size = Vector2(380, 16)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		br.add_child(bar)
		br.add_child(UI.label("%d/%d" % [q.n, q.goal], 20, UI.NAVY.lerp(UI.KNIT, 0.35), false))
		row.add_child(_prize("+%d" % int(q.reward), q.ready, q.got, func():
			var n := Quests.claim(i)
			if n > 0:
				Sfx.play("coin")
				_refresh_gems()
				_refresh_quests()
				dim.queue_free()
				_open_quests()
				UI.toast(_ui, Tr.t("+%d elmas kazandın!") % n)))
		v.add_child(p)
	var note := UI.label("Görevler her gün yenilenir. Botlarla da yapabilirsin.", 20, UI.NAVY.lerp(UI.KNIT, 0.35), false)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(note)


func _bar(value: float, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.001
	bar.value = value
	for q in [["background", Color("e2d6c0")], ["fill", color]]:
		var bs := StyleBoxFlat.new()
		bs.bg_color = q[1]
		bs.set_corner_radius_all(10)
		bar.add_theme_stylebox_override(q[0], bs)
	return bar


## Ödül düğmesi: hazırsa yeşil ÖDÜLÜ AL, alındıysa soluk ALINDI, yoksa ödülün ne olduğu.
func _prize(what: String, ready: bool, got: bool, claim: Callable, w := 180.0, icon := "gem") -> Button:
	var text := "ALINDI" if got else ("ÖDÜLÜ AL" if ready else what)
	var ic := "check" if got else icon
	var b := UI.button(text, UI.GREEN if ready else Color("e8dfcf"), Color.WHITE if ready else UI.NAVY, "", ic, UI.fit_size(Tr.t(text), 22, w - 68.0))
	b.custom_minimum_size = Vector2(w, 60)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if ready:
		b.pressed.connect(claim)
	else:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _refresh_quests() -> void:
	var list := Quests.today()
	var ready := list.any(func(q): return q.ready)
	var text := "ÖDÜLÜN HAZIR" if ready else Tr.t("GÖREVLER  ·  %d/3") % list.filter(func(q): return q.got).size()
	var tl: Label = _quest_b.get_meta("title")
	tl.text = text
	tl.label_settings.font_size = UI.fit_size(Tr.t(text), 20, QUEST_W - 65.0)
	var col := UI.GREEN if ready else UI.ORANGE   # ödül bekliyorsa yeşil
	tl.label_settings.outline_color = col.darkened(0.35)
	_quest_b.add_theme_stylebox_override("normal", UI.box(col))
	_quest_b.add_theme_stylebox_override("hover", UI.box(col.lightened(0.06)))


func _refresh_league() -> void:
	_rank_dot.visible = range(Rank.TIERS.size()).any(Profile.league_ready)


func _open_rank() -> void:
	var v := UI.modal(_ui, "Kupa Yolu", UI.GOLD)
	var cup := Profile.trophies
	var ti := Rank.tier_index(cup)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 24)
	v.add_child(top)
	top.add_child(Rank.Badge.new(cup, 120))
	var info := VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 2)
	top.add_child(info)
	var tcol: Color = Rank.TIERS[ti].color
	info.add_child(UI.label(Rank.TIERS[ti].name, 36, tcol.darkened(0.3), false))
	info.add_child(UI.label(Tr.t("%d kupa") % cup, 26, UI.NAVY, false))
	var bar := _bar(Rank.progress(cup), tcol)
	bar.custom_minimum_size = Vector2(420, 20)
	info.add_child(bar)
	var left := "En yüksek ligdesin!"
	if ti < Rank.TIERS.size() - 1:
		left = Tr.t("Sonraki lige %d kupa kaldı") % (int(Rank.TIERS[ti + 1].min) - cup)
	info.add_child(UI.label(left, 20, UI.NAVY.lerp(UI.KNIT, 0.35), false))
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
		var bd := Rank.Badge.new(int(t.min), 72)
		bd.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		bd.modulate = Color.WHITE if Profile.trophies >= int(t.min) else Color(1, 1, 1, 0.35)
		cv.add_child(bd)
		var tl := UI.label(t.name, 20, UI.NAVY, false)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(tl)
		var ml := UI.label(Tr.t("%d kupa") % int(t.min), 17, UI.NAVY.lerp(UI.KNIT, 0.4), false)
		ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(ml)
		cv.custom_minimum_size = Vector2(150, 0)
		if i > 0:
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(0, 8)
			cv.add_child(gap)
			var item: Dictionary = Shop.item(t.get("item", ""))
			cv.add_child(_prize("+%d" % int(t.gems) if t.has("gems") else str(item.name), Profile.league_ready(i), Profile.league_got.has(i), func():
				if Profile.claim_league(i):
					Sfx.play("coin")
					_refresh_gems()
					_refresh_league()
					(v.get_meta("dim") as Control).queue_free()
					_open_rank()
					UI.bought(_ui, Tr.t("+%d elmas kazandın!") % int(t.gems) if t.has("gems") else str(item.name), "Lig ödülün"),
				150.0, "gem" if t.has("gems") else ("trophy" if item.slot == "hat" else "star")))
		rh.add_child(cv)
	rp.add_child(rh)
	v.add_child(rp)
	var note := UI.label(Tr.t("Kupalarım: %d  ·  Partide 1. olan +30, 2. olan +12, 3. olan -8 kupa alır.") % Profile.trophies, 18, UI.NAVY.lerp(UI.KNIT, 0.35), false)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(note)


## KLAN: kur, amblem seç, davet kodu. Şimdilik cihazda saklanır.
const CLAN_ICONS := ["shield", "star", "trophy", "bolt", "tower", "scissors", "ball", "gem"]
const CLAN_COLORS := [Color("f27bb0"), Color("3a9be0"), Color("34c474"), Color("ee7e32"), Color("8b6cf0"), Color("322e4d")]


var _clan_members: Array = []   ## sunucudan gelen üyeler (online klan)
var _clan_trophies := -1        ## sunucudan gelen klan kupası (-1 = yerel)


func _apply_server_clan(d: Dictionary) -> void:
	Profile.clan = {"name": d.name, "tag": d.tag, "icon": d.icon,
		"color": Color.html(str(d.color)), "code": d.code}
	Profile.save()
	_clan_members = d.get("members", [])
	_clan_trophies = int(d.get("trophies", 0))


func _open_clan() -> void:
	var v := UI.modal(_ui, "Klan", UI.SKY)
	if Online.enabled():
		var st := UI.label("Yükleniyor...", 26, UI.NAVY, false)
		v.add_child(st)
		var r: Dictionary = await Online.inst.call_rpc("my_clan")
		if not is_instance_valid(v):
			return
		st.queue_free()
		if r.ok and r.data is Dictionary:
			_apply_server_clan(r.data)
			_clan_view(v)
			return
		if r.ok:
			Profile.clan = {}
			_clan_members = []
			_clan_trophies = -1
			_clan_create(v)
			return
		UI.toast(_ui, Tr.t("Klan yüklenemedi: %s") % Tr.t(r.error))
	_clan_members = []
	_clan_trophies = -1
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
	row.add_child(prev)
	var form := VBoxContainer.new()
	form.add_theme_constant_override("separation", 10)
	row.add_child(form)
	var name_e := _line("Klan adı", 14)
	var tag_e := _line("ETİKET", 4)
	_limit(name_e, false)
	_limit(tag_e, true)
	form.add_child(UI.label("Klan adı (3-14 harf)", 22, UI.NAVY, false))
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
		if Online.enabled():
			var r: Dictionary = await Online.inst.call_rpc("create_clan", {"p_name": nm, "p_tag": tg,
				"p_icon": sel.icon, "p_color": (sel.color as Color).to_html(false)})
			if not r.ok:
				UI.toast(_ui, r.error)
				return
			await Online.inst.sync_profile()
			Sfx.play("win", -6.0)
			(v.get_meta("dim") as Node).queue_free()
			_open_clan()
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
	if Online.enabled():
		var jr := HBoxContainer.new()
		jr.add_theme_constant_override("separation", 10)
		var jc := _line("Klan kodu", 6)
		jc.custom_minimum_size = Vector2(230, 56)
		jr.add_child(jc)
		var jb := UI.button("KODLA KATIL", UI.SKY, Color.WHITE, "", "", 22)
		jb.pressed.connect(func():
			var cc := jc.text.strip_edges().to_upper()
			if cc.length() != 6:
				UI.toast(_ui, "Kod 6 harf olmalı")
				return
			await Online.inst.sync_profile()
			var r: Dictionary = await Online.inst.call_rpc("join_clan", {"p_code": cc})
			if not r.ok:
				UI.toast(_ui, r.error)
				return
			(v.get_meta("dim") as Node).queue_free()
			_open_clan())
		jr.add_child(jb)
		form.add_child(jr)


func _clan_view(v: VBoxContainer) -> void:
	var c: Dictionary = Profile.clan
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	v.add_child(row)
	var em := _ClanEmblem.new()
	em.icon = c.icon
	em.color = c.color
	em.tag = c.tag
	row.add_child(em)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 8)
	row.add_child(info)
	info.add_child(UI.label("%s  [%s]" % [c.name, c.tag], 40, UI.NAVY, false))
	var kp := HBoxContainer.new()
	kp.add_theme_constant_override("separation", 10)
	kp.add_child(Rank.Badge.new(Profile.trophies, 44))
	kp.add_child(UI.label(Tr.t("Klan kupası: %d") % (_clan_trophies if _clan_trophies >= 0 else Profile.trophies), 24, UI.NAVY, false))
	info.add_child(kp)
	# Üyeler
	var mem := PanelContainer.new()
	var ms := UI.box(Color("f6efe2"), 20, 0, Color("e2d6c0"))
	ms.set_border_width_all(2)
	ms.set_content_margin_all(12)
	mem.add_theme_stylebox_override("panel", ms)
	var mv := VBoxContainer.new()
	mem.add_child(mv)
	var members: Array = _clan_members
	if members.is_empty():
		members = [{"name": Profile.player_name, "trophies": Profile.trophies, "id": "me"}]
	var shown := 0
	for mdat in members:
		if shown >= 6:
			break
		shown += 1
		var me := HBoxContainer.new()
		me.add_theme_constant_override("separation", 10)
		me.add_child(Icons.View.new("person", 30, UI.PINK))
		var mid := str(mdat.get("id", ""))
		var ml := UI.label(Online.display_name(mid, str(mdat.name)), 24, UI.NAVY, false)
		ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		me.add_child(ml)
		me.add_child(UI.label(str(int(mdat.trophies)), 20, UI.GOLD.darkened(0.3), false))
		if Online.enabled():
			me.add_child(Online.player_menu_button(_ui, mid, str(mdat.name),
				func(): ml.text = Online.display_name(mid, str(mdat.name))))
		if shown == 1 and members.size() == 1:
			me.add_child(UI.label("LİDER", 20, UI.ORANGE, false))
		mv.add_child(me)
	var wait := UI.label(Tr.t("Üyeler: %d / 30  ·  %s") % [members.size(), Tr.t("Davet kodunu arkadaşlarına ver.") if Online.enabled() else Tr.t("Online kurulunca kodla katılım açılır.")], 18, UI.NAVY.lerp(UI.KNIT, 0.35), false)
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
		if Online.enabled():
			await Online.inst.call_rpc("leave_clan")
		Profile.clan = {}
		_clan_members = []
		_clan_trophies = -1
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


## Yazı alanına sınır: yalnız harf, rakam (ve boşluk) + sağda "5/14" sayacı.
func _limit(e: LineEdit, tag: bool) -> void:
	for k in ["normal", "focus"]:
		e.get_theme_stylebox(k).content_margin_right = 70
	var n := UI.label("", 18, UI.NAVY.lerp(UI.KNIT, 0.4), false)
	n.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	n.offset_left = -70
	n.offset_right = -14
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	e.add_child(n)
	var re := RegEx.create_from_string("[^\\p{L}\\p{N}]" if tag else "[^\\p{L}\\p{N} ]")
	var upd := func(_x := ""):
		var clean := re.sub(e.text, "", true)
		if not tag:
			while clean.contains("  "):
				clean = clean.replace("  ", " ")
		if clean != e.text:
			var at := e.caret_column - (e.text.length() - clean.length())
			e.text = clean
			e.caret_column = maxi(at, 0)
		n.text = "%d/%d" % [e.text.length(), e.max_length]
		n.add_theme_color_override("font_color", UI.RED if e.text.length() >= e.max_length else UI.NAVY.lerp(UI.KNIT, 0.4))
	e.text_changed.connect(upd)
	upd.call()


## Klan amblemi: renkli flama + ikon + etiket.
class _ClanEmblem extends Control:
	var icon := "shield"
	var color := Color("f27bb0")
	var tag := ""

	func _init() -> void:
		# Dikeyde esnemesin: sabit oranlı, ortalı amblem
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		custom_minimum_size = Vector2(190, 220)

	## Kalkan gövdesi: düz üst, yuvarlak omuzlar, sivri uç. Dışbükey çokgen.
	## grow < 0 içeri küçültür.
	static func _shield(o: Vector2, w: float, h: float, grow := 0.0) -> PackedVector2Array:
		var l := 0.06 - grow
		var r := 0.94 + grow
		var t := 0.03 - grow
		var bot := 1.0 + grow
		var rc := 0.1
		var pts := PackedVector2Array()
		# üst-sol köşeden saat yönünde
		for i in range(0, 7):
			var a := PI + float(i) / 6.0 * (PI / 2.0)
			pts.append(Vector2(l + rc + cos(a) * rc, t + rc + sin(a) * rc))
		for i in range(0, 7):
			var a2 := -PI / 2.0 + float(i) / 6.0 * (PI / 2.0)
			pts.append(Vector2(r - rc + cos(a2) * rc, t + rc + sin(a2) * rc))
		var p0 := Vector2(r, t + rc)
		var c1 := Vector2(r, 0.78)
		var p2 := Vector2(0.5, bot)
		for i in range(1, 13):
			var u := float(i) / 12.0
			pts.append(p0.lerp(c1, u).lerp(c1.lerp(p2, u), u))
		var q0 := Vector2(0.5, bot)
		var qc := Vector2(l, 0.78)
		var q2 := Vector2(l, t + rc)
		for i in range(1, 12):
			var u2 := float(i) / 12.0
			pts.append(q0.lerp(qc, u2).lerp(qc.lerp(q2, u2), u2))
		var out := PackedVector2Array()
		for p in pts:
			out.append(o + Vector2(p.x * w, p.y * h))
		return out

	func _draw() -> void:
		# Sabit oranlı kutu (genişlik:yükseklik = 1:1.15), ortalı
		var w := minf(size.x, size.y / 1.15)
		var h := w * 1.15
		var o := Vector2((size.x - w) / 2.0, (size.y - h) / 2.0)
		# gölge
		Icons._p(self, _shield(o + Vector2(0, h * 0.03), w, h), Color(0, 0, 0, 0.22))
		# dış çerçeve + altın halka + gövde
		Icons._p(self, _shield(o, w, h), UI.NAVY)
		Icons._p(self, _shield(o, w, h, -0.035), Color("f7d36b"))
		Icons._p(self, _shield(o, w, h, -0.06), color.darkened(0.18))
		Icons._p(self, _shield(o, w, h, -0.075), color)
		# üst parlama
		var hl := _shield(o, w, h * 0.5, -0.09)
		Icons._p(self, hl, Color(1, 1, 1, 0.16))
		# simge: yuvarlak zemin üzerinde
		var c := o + Vector2(w * 0.5, h * 0.42)
		draw_circle(c + Vector2(0, 3), w * 0.27, Color(0, 0, 0, 0.18), true, -1.0, true)
		draw_circle(c, w * 0.27, Color(1, 1, 1, 0.22), true, -1.0, true)
		draw_arc(c, w * 0.27, 0.0, TAU, 40, Color(1, 1, 1, 0.55), 2.5, true)
		Icons.draw(self, icon, c, w * 0.34, Color.WHITE)
		# etiket şeridi
		if tag != "":
			var f := UI.font_bold()
			var fs := int(w * 0.2)
			var tw := f.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var rw := maxf(w * 0.58, tw + 26.0)
			var rect := Rect2(o.x + (w - rw) / 2.0, o.y + h * 0.7, rw, fs * 1.35)
			draw_rect(Rect2(rect.position + Vector2(0, 3), rect.size), Color(0, 0, 0, 0.25))
			draw_rect(rect, UI.NAVY)
			draw_rect(rect.grow(-3.0), Color("f7d36b").darkened(0.05), false, 2.0)
			var p2 := Vector2(rect.position.x + (rw - tw) / 2.0, rect.position.y + fs * 1.05)
			draw_string(f, p2, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


func _open_settings() -> void:
	var v0 := UI.modal(_ui, "Ayarlar", UI.NAVY)
	v0.add_theme_constant_override("separation", 12)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 30)
	v0.add_child(cols)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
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
	var hint := UI.label("Serbest: ekranın soluna nereye dokunursan joystick orada açılır.", 19, UI.NAVY.lerp(UI.KNIT, 0.4), false)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(380, 0)
	jv.add_child(hint)
	if Iap.testing:   # yalnız ADMOB_TEST=1 build'i: abonesi olan telefonda ücretsiz hali denemek için
		hint.visible = false   # ikisi birden pencereye sığmıyor
		var off := UI.button("Deneme: aboneliği geri aç" if Iap.ignoring() else "Deneme: aboneliği yok say", UI.ORANGE, Color.WHITE, "", "", 20)
		off.pressed.connect(func():
			Iap.inst.ignore_plus(not Profile.sub_off)
			_rebuild_settings())
		jv.add_child(off)
	v.add_child(_toggle_row("note", "Müzik", Profile.music, func(on: bool):
		Profile.music = on
		Profile.save()
		Sfx.refresh_music()))
	v.add_child(_toggle_row("sound", "Ses efektleri", Profile.sound, func(on: bool):
		Profile.sound = on
		Profile.save()
		Sfx.play("click")))
	v.add_child(_toggle_row("vibrate", "Titreşim", Profile.vibrate, func(on: bool):
		Profile.vibrate = on
		Profile.save()
		Sfx.buzz(40)))
	# Gizlilik: kapalı durur, dokununca açılır
	var priv := PanelContainer.new()
	var ps := UI.box(Color("f6efe2"), 20, 0, Color("e2d6c0"))
	ps.set_border_width_all(2)
	ps.set_content_margin_all(8)
	ps.content_margin_left = 16
	ps.content_margin_right = 16
	priv.add_theme_stylebox_override("panel", ps)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	priv.add_child(box)
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 14)
	ph.mouse_filter = Control.MOUSE_FILTER_STOP
	ph.add_child(Icons.View.new("shield", 40, UI.NAVY))
	var pt := UI.label("Gizlilik ve koşullar", 26, UI.NAVY, false)
	pt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pt.size_flags_vertical = Control.SIZE_FILL
	pt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ph.add_child(pt)
	var arrow := Icons.View.new("down", 34, UI.NAVY)
	ph.add_child(arrow)
	box.add_child(ph)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	pv.visible = false
	box.add_child(pv)
	ph.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			Sfx.play("click")
			pv.visible = not pv.visible
			arrow.icon = "up" if pv.visible else "down"
			arrow.queue_redraw())
	var pl := UI.label("Gizlilik: Analitik yok. Reklamlar Google AdMob ile gösterilir; kişiselleştirme\nyalnızca takip izni verirsen yapılır. İlerlemen bu cihazda saklanır.\nOnline modlarda yalnızca oyuncu adın, karakterin ve kupaların\nanonim bir kimlikle sunucuya gider ve diğer oyunculara görünür.", 17, UI.NAVY, false)
	pv.add_child(pl)
	var links := HBoxContainer.new()
	links.add_theme_constant_override("separation", 10)
	for lk in [["Gizlilik Politikası", Online.page("privacy")], ["Kullanım Koşulları", Online.page("terms")], ["Destek", Online.page("support")]]:
		var lb := UI.button(lk[0], Color("e8dfcf"), UI.NAVY, "", "", 18)
		var url: String = lk[1]
		lb.pressed.connect(func(): OS.shell_open(url))
		lb.custom_minimum_size.y = 46
		links.add_child(lb)
	if Ads.has_privacy_options():   # yalnız AB / Birleşik Krallık
		var ab := UI.button("Reklam izinleri", Color("e8dfcf"), UI.NAVY, "", "", 18)
		ab.pressed.connect(Ads.open_privacy_options)
		links.add_child(ab)
	pv.add_child(links)
	v.add_child(priv)
	# Dil satırı gizlilik kartına yapışmasın; kart açılınca yer dar, boşluk kalkar
	var gap := Control.new()
	gap.custom_minimum_size.y = 12
	v.add_child(gap)
	pv.visibility_changed.connect(func(): gap.visible = not pv.visible)
	v.add_child(_lang_row())
	var reset := UI.button("İlerlemeyi sıfırla", Color("e8dfcf"), UI.NAVY, "", "", 22)
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var sure := [false]
	reset.pressed.connect(func():
		# Yanlışlıkla silinmesin: ikinci dokunuş onaylar
		var rt: Label = reset.get_meta("title")
		sure[0] = not sure[0]
		rt.text = "Emin misin?" if sure[0] else "İlerlemeyi sıfırla"
		if sure[0]:
			return
		if Profile.txns.is_empty():   # parayla alınan elmas silinmez
			Profile.diamonds = 265
		Profile.emote_pack = false
		Profile.played = 0
		Profile.wins = 0
		Profile.save()
		_refresh_gems()
		UI.toast(_ui, "İlerleme sıfırlandı"))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	foot.add_child(reset)
	var del := UI.button("Bütün verilerimi sil", Color("f3d4d4"), UI.RED.darkened(0.2), "", "", 20)
	del.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	del.pressed.connect(_confirm_delete)
	foot.add_child(del)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp)
	var ver := UI.label(Tr.t("EmuLabs  ·  Sürüm %s") % ProjectSettings.get_setting("application/config/version", "1.0"), 18, UI.NAVY.lerp(UI.KNIT, 0.45), false)
	ver.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ver.size_flags_vertical = Control.SIZE_FILL
	foot.add_child(ver)
	v0.add_child(foot)


## Dil seçimi: dokununca menü yeni dilde yeniden kurulur, Ayarlar açık kalır.
func _lang_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := UI.label("Dil", 30, UI.NAVY, false)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	for code in Tr.LANGS:
		var on: bool = code == Tr.current()
		var b := UI.button(Tr.LANGS[code], UI.SKY if on else Color("e8dfcf"), Color.WHITE if on else UI.NAVY, "", "", 20)
		var c: String = code
		b.pressed.connect(func(): _set_lang(c))
		row.add_child(b)
	return row


func _set_lang(code: String) -> void:
	if code == Tr.current():
		return
	Profile.lang = code
	Profile.save()
	Tr.apply()
	_rebuild_settings()


func _rebuild_settings() -> void:
	_ui.get_parent().queue_free()
	_build_ui()
	_show(Profile.look_index)   # Plus kapanınca karakter değişmiş olabilir
	_open_settings()


## Her şeyi siler: sunucudaki anonim hesap ve cihazdaki ilerleme. Abonelik Apple'dadır, uygulama silemez.
func _confirm_delete() -> void:
	var v := UI.modal(_ui, "Bütün verilerimi sil", UI.RED)
	var t := UI.label("Bunlar kalıcı olarak silinir ve geri gelmez:\n·  Sunucudaki hesabın, kupa sıralaman, klan üyeliğin ve oda kayıtların\n·  Elmasların (satın aldıkların da), kıyafetlerin ve karakterlerin\n·  Madalyaların, kupaların, oyuncu adın ve ayarların\n\nEmuLabs Plus aboneliğin silinmez: Apple hesabındadır.\nİptal: iPhone Ayarlar > Apple Hesabı > Abonelikler.", 22, UI.NAVY, false)
	v.add_child(t)
	var dim: Control = v.get_meta("dim")
	var ok := UI.button("KALICI OLARAK SİL", UI.RED, Color.WHITE, "", "", 28)
	var sure := [false]
	ok.pressed.connect(func():
		if not sure[0]:   # yanlışlıkla silinmesin: ikinci dokunuş onaylar
			sure[0] = true
			(ok.get_meta("title") as Label).text = "EMİN MİSİN? HER ŞEYİ SİL"
			return
		ok.disabled = true
		t.text = "Siliniyor..."
		# Önce sunucu: silinemezse cihazdakine dokunulmaz, oyuncu yeniden deneyebilir
		var r: Dictionary = await Online.inst.delete_my_data() if Online.enabled() else {"ok": true}
		if r.ok:
			Profile.wipe()
		if not is_inside_tree():
			return
		if is_instance_valid(dim):
			dim.queue_free()
		if r.ok:
			Sfx.refresh_music()
			_ui.get_parent().queue_free()
			_build_ui()
			_show(0)
		_delete_result(r))
	v.add_child(ok)


## Silme sonucu. Oyuncu TAMAM'a basana kadar ekranda durur.
func _delete_result(r: Dictionary) -> void:
	var v := UI.modal(_ui, "Verilerin silindi" if r.ok else "Silinemedi", UI.GREEN if r.ok else UI.RED)
	var msg: String = "Sunucudaki ve bu cihazdaki verilerin silindi.\nOyuna baştan başlıyorsun."
	if not r.ok:
		msg = Tr.t("Verilerin silinemedi: %s.\nİnternetini kontrol edip yeniden dene.") % Tr.t(str(r.error))
	v.add_child(UI.label(msg, 24, UI.NAVY, false))
	var dim: Control = v.get_meta("dim")
	var done := UI.button("TAMAM", UI.GREEN, Color.WHITE, "", "", 28)
	done.pressed.connect(dim.queue_free)
	v.add_child(done)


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


static func look_plus(i: int) -> bool:
	return Plush.LOOKS[i].get("plus", false)


func _show(i: int) -> void:
	index = wrapi(i, 0, Plush.LOOKS.size())
	if _display:
		_display.queue_free()
	_display = Node3D.new()
	add_child(_display)
	var look: Dictionary = Plush.player_look(index)
	Plush.build_body(_display, look)
	Plush.build_display_limbs(_display, look)
	_display.rotation.y = PI   # yüzü bize dönük
	_display.position.y = DISPLAY_Y
	_display.scale = Vector3.ONE * 0.85 * SHOW_SCALE
	create_tween().tween_property(_display, "scale", Vector3.ONE * SHOW_SCALE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_name.text = look.name
	if Profile.look_unlocked(index):
		_species.text = SPECIES.get(look.species, "")
		Profile.look_index = index
	else:
		_species.text = "Kilitli · Plus üyelerine özel" if look_plus(index) else Tr.t("Kilitli · Mağazada %d elmas") % Shop.LOOK_PRICE


func _process(delta: float) -> void:
	_t += delta
	if int(_t) != int(_t - delta):
		if Profile.tick_passes():   # deneme ya da 30 dakikalık Plus bitti
			Ads.refresh()
			_show(Profile.look_index)
		if Profile.pass_over:
			_moment()
		_refresh_hearts()
	if _display:
		# Kendi dönmez: oyuncu parmakla çevirir, bırakınca hızı söner.
		# Ayaklar minderin tam üstüne basar (süzülmez).
		if _drag_id == -99:
			_spin_v = lerpf(_spin_v, 0.0, minf(1.0, delta * 3.0))
		_display.rotation.y += delta * _spin_v
		_display.position.y = DISPLAY_Y


# --- Vitrindeki karakteri parmakla (ya da fareyle) döndürme
var _drag_id := -99
var _drag_end := -10.0
var _spin_v := 0.0
const DISPLAY_Y := -0.17   ## ayak tabanı minderin üst yüzüne denk


func _on_stage(p: Vector2) -> bool:
	if _display == null or _cam == null:
		return false
	var c := _cam.unproject_position(_display.global_position + Vector3.UP * 0.2)
	var top := _cam.unproject_position(_display.global_position + Vector3.UP * 2.0)
	var r := maxf(80.0, (c - top).length() * 1.1)
	return absf(p.x - c.x) < r * 0.75 and absf(p.y - c.y) < r


func _unhandled_input(e: InputEvent) -> void:
	var press: bool = e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)
	var idx: int = e.index if e is InputEventScreenTouch or e is InputEventScreenDrag else -1
	if press:
		if e.pressed and _drag_id == -99 and _on_stage(e.position):
			_drag_id = idx
			_spin_v = 0.0
			get_viewport().set_input_as_handled()
		elif not e.pressed and idx == _drag_id:
			_drag_id = -99
			_drag_end = _t
	elif _drag_id != -99 and ((e is InputEventScreenDrag and idx == _drag_id) or (e is InputEventMouseMotion and _drag_id == -1)):
		var dx: float = e.relative.x
		_display.rotation.y += dx * 0.012
		_spin_v = clampf(dx * 0.15, -5.0, 5.0)
		get_viewport().set_input_as_handled()


## Yuvarlak aç/kapa anahtarı.
class Switch extends Control:
	signal toggled_to(on: bool)
	var on := true
	var _k := 1.0

	func _init(p_on: bool) -> void:
		on = p_on
		_k = 1.0 if on else 0.0
		custom_minimum_size = Vector2(96, 50)

	func _gui_input(e: InputEvent) -> void:
		# Yalnız fare olayı: telefonda dokunuş ayrıca fare olayı olarak da gelir,
		# ikisini de dinlemek anahtarı açıp hemen geri kapatıyordu.
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			on = not on
			toggled_to.emit(on)
			create_tween().tween_property(self, "_k", 1.0 if on else 0.0, 0.15)
			accept_event()

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var h := size.y
		var col := Color("d9cfbe").lerp(UI.GREEN, _k)
		draw_circle(Vector2(h / 2, h / 2), h / 2, col, true, -1.0, true)
		draw_circle(Vector2(size.x - h / 2, h / 2), h / 2, col, true, -1.0, true)
		draw_rect(Rect2(h / 2, 0, size.x - h, h), col)
		var x := lerpf(h / 2, size.x - h / 2, _k)
		draw_circle(Vector2(x, h / 2 + 2), h / 2 - 5, Color(0, 0, 0, 0.12), true, -1.0, true)
		draw_circle(Vector2(x, h / 2), h / 2 - 6, Color.WHITE, true, -1.0, true)
