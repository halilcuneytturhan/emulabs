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
signal shop_requested

const DARK := Color(0.11, 0.09, 0.19)
const ACCENT := Color(1.0, 0.79, 0.3)

var stick: VirtualStick
var look: LookPad          ## boş alanı sürükleyip etrafa bakma
var live := false   ## ortak maç: pencere açılınca oyun durmaz (diğerleri oynuyor)
var _root: Control
var _p_hp: Hearts
var _e_hp: Hearts
var _score_p: Label
var _score_e: Label
var _time_bar: Panel
var _info_pill: Control
var _rush: Label         ## yarışta ilk bitirenden sonraki geri sayım
var _blind: ColorRect    ## saklambaçta sayan avcının kapalı gözleri
var _gem_layer: Control
var _pause_layer: Control
var time_total := 40.0
var _goal: Control
var _goal_text: Label
var _goal_tw: Tween
var _left: HBoxContainer
var _right: HBoxContainer
var _rival_chip: Control
var _crew: Array = []   ## sen dışındaki oyuncuların kutucukları (CrewCell)
var _round: Label
var _timer: Label
var _banner: Label
var _hint: Label
var _gems: Label
var _shop_box: Control
var _end_box: HBoxContainer
var _controls: Control
var _atk_btn: Control
var _jump_btn: Control


## Mini oyuna göre buton metni (ör. TURBO); boş metin butonu gizler.
func set_action(text: String, icon := "spear") -> void:
	_atk_btn.visible = text != ""
	_atk_btn.text = text
	_atk_btn.icon_name = icon
	_atk_btn.queue_redraw()
	_place_jump()


## Zıplama tuşu köşede durur; saldırı tuşu varsa onun soluna, alt hizaya yaslanır.
## (Eskiden ekranın ortasına yakın yüzüyordu, oyunu kapatıyordu.)
func _place_jump() -> void:
	if _jump_btn == null:
		return
	if _atk_btn.visible:
		_jump_btn.offset_left = -390
		_jump_btn.offset_right = -264
		_jump_btn.offset_top = -166
		_jump_btn.offset_bottom = -40
	else:
		_jump_btn.offset_left = -214
		_jump_btn.offset_right = -44
		_jump_btn.offset_top = -214
		_jump_btn.offset_bottom = -44


func set_jump_visible(v: bool) -> void:
	_jump_btn.visible = v


func set_hearts_visible(v: bool) -> void:
	_p_hp.visible = v
	_e_hp.visible = v


static func label_settings(size: int, color := Color.WHITE) -> LabelSettings:
	return UI.ls(size, color)


func setup(player_look: Dictionary, enemy_look: Dictionary, mode_name: String) -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	# iPhone çentiği / Dynamic Island için güvenli alan
	var ins := UI.safe_insets(get_viewport())
	_root.offset_left = ins.x
	_root.offset_top = ins.y
	_root.offset_right = -ins.z
	_root.offset_bottom = -ins.w

	# --- Üst orta: tek parça skor tabelası  [ SEN 2 | 0:38 ▬▬ | 1 RAKİP ]
	var board := VBoxContainer.new()
	board.set_anchors_preset(Control.PRESET_CENTER_TOP)
	board.grow_horizontal = Control.GROW_DIRECTION_BOTH
	board.offset_top = 12
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_theme_constant_override("separation", 6)
	var frame := PanelContainer.new()
	var fs := UI.box(Color(UI.NAVY, 0.94), 26, 0)
	fs.set_content_margin_all(6)
	fs.set_border_width_all(2)
	fs.border_color = Color(1, 1, 1, 0.16)
	frame.add_theme_stylebox_override("panel", fs)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 16)
	frame.add_child(brow)
	_score_p = _score_box(UI.BLUE)
	brow.add_child(_score_p.get_meta("panel"))
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 0)
	mid.custom_minimum_size = Vector2(104, 0)
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	_timer = UI.label("", 32, Color.WHITE, false)
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer.label_settings.font = UI.font_bold()
	mid.add_child(_timer)
	# Kalan süre çubuğu: sürenin hemen altında, tabelanın içinde
	var track := Panel.new()
	track.add_theme_stylebox_override("panel", _bar_style(Color(1, 1, 1, 0.18)))
	track.custom_minimum_size = Vector2(0, 8)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_time_bar = Panel.new()
	_time_bar.add_theme_stylebox_override("panel", _bar_style(UI.GOLD))
	_time_bar.anchor_right = 1.0
	_time_bar.anchor_bottom = 1.0
	_time_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(_time_bar)
	mid.add_child(track)
	brow.add_child(mid)
	_score_e = _score_box(UI.RED)
	brow.add_child(_score_e.get_meta("panel"))
	board.add_child(frame)
	# Ek bilgi (raunt, hedef): altta küçük hap; boşken görünmez
	var ip := PanelContainer.new()
	var ist := UI.box(Color(UI.NAVY, 0.8), 15, 0)
	ist.content_margin_left = 16
	ist.content_margin_right = 16
	ist.content_margin_top = 1
	ist.content_margin_bottom = 2
	ist.shadow_size = 0
	ip.add_theme_stylebox_override("panel", ist)
	ip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ip.visible = false
	_round = UI.label("", 18, Color(1, 1, 1, 0.92), false)
	_round.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ip.add_child(_round)
	_info_pill = ip
	board.add_child(ip)
	_rush = UI.label("", 64, Color("ffe066"))
	_rush.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rush.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_rush.visible = false
	board.add_child(_rush)
	# Oyun başında "nasıl kazanılır" kartı: sayımda ve ilk saniyelerde durur
	var gp := PanelContainer.new()
	var gst := UI.box(Color(UI.PAPER, 0.96), 22, 0)
	gst.content_margin_left = 20
	gst.content_margin_right = 20
	gst.content_margin_top = 6
	gst.content_margin_bottom = 10
	gp.add_theme_stylebox_override("panel", gst)
	gp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	gp.visible = false
	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", -2)
	gp.add_child(gv)
	var gt := UI.label("NASIL KAZANILIR?", 18, UI.ORANGE.darkened(0.12), false)
	gt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gv.add_child(gt)
	_goal_text = _goal_label(560)
	gv.add_child(_goal_text)
	_goal = gp
	board.add_child(gp)
	_root.add_child(board)
	var mode := UI.label(mode_name, 16, Color(1, 1, 1, 0.85), false)
	mode.set_anchors_preset(Control.PRESET_CENTER_TOP)
	mode.grow_horizontal = Control.GROW_DIRECTION_BOTH
	mode.offset_top = 54
	mode.visible = false
	mode.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(mode)

	# --- Sol üst: çıkış + oyuncu kartı yan yana
	var left := HBoxContainer.new()
	left.set_anchors_preset(Control.PRESET_TOP_LEFT)
	left.offset_left = 20
	left.offset_top = 12
	left.add_theme_constant_override("separation", 10)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var close := PauseBtn.new("close")
	close.pressed.connect(_ask_leave)
	left.add_child(close)
	var lp := _chip(player_look, UI.BLUE, false)
	_p_hp = lp.get_meta("hearts")
	left.add_child(lp)
	_root.add_child(left)

	# --- Sağ üst: rakip kartı + duraklat, altında geçici ipucu
	var right := VBoxContainer.new()
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.offset_right = -20
	right.offset_top = 12
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_theme_constant_override("separation", 10)
	var rrow := HBoxContainer.new()
	rrow.add_theme_constant_override("separation", 10)
	rrow.size_flags_horizontal = Control.SIZE_SHRINK_END   # ipucu genişliğine uzamasın
	rrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rp := _chip(enemy_look, UI.RED, true)
	_left = left
	_right = rrow
	_rival_chip = rp
	_e_hp = rp.get_meta("hearts")
	rrow.add_child(rp)
	var pause := PauseBtn.new("pause")
	pause.pressed.connect(_toggle_pause)
	rrow.add_child(pause)
	right.add_child(rrow)
	_root.add_child(right)

	# --- Ortadaki büyük yazı + ipucu
	_banner = Label.new()
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	_banner.label_settings = UI.ls(64, Color.WHITE)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_banner)
	# Bilgi yazıları: sağ üstte, rakip kartının altında küçük ve geçici
	_hint = UI.label("", 18, Color.WHITE, false)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size = Vector2(240, 0)
	_hint.size_flags_horizontal = Control.SIZE_SHRINK_END
	_hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	_hint.add_theme_constant_override("shadow_offset_y", 1)
	_hint.modulate.a = 0.0
	right.add_child(_hint)

	# --- Maç sonu
	_end_box = HBoxContainer.new()
	_end_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_end_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_end_box.offset_top = -190
	_end_box.offset_bottom = -70
	_end_box.add_theme_constant_override("separation", 40)
	_end_box.visible = false
	var again := UI.button("TEKRAR", UI.GREEN, Color.WHITE, "", "play", 40)
	again.pressed.connect(func(): restart_pressed.emit())
	var menu := UI.button("MENÜ", UI.PAPER, UI.NAVY, "", "home", 40)
	menu.pressed.connect(func(): menu_pressed.emit())
	_end_box.add_child(again)
	_end_box.add_child(menu)
	_root.add_child(_end_box)

	# --- Etrafa bakma: her şeyin altında, düğmelere ve joystick'e karışmaz
	look = LookPad.new()
	look.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(look)
	_root.move_child(look, 0)

	# --- Dokunmatik kontroller
	_controls = Control.new()
	_controls.set_anchors_preset(Control.PRESET_FULL_RECT)
	_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_controls)
	stick = VirtualStick.new()
	var ss := 260.0 * Profile.stick_size
	stick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	stick.offset_left = 50
	stick.offset_top = -50 - ss
	stick.offset_right = 50 + ss
	stick.offset_bottom = -50
	if Profile.stick_float:
		# Serbest joystick: ekranın sol yarısında nereye dokunursan orada belirir
		stick.floating = true
		stick.home_size = ss
		stick.anchor_top = 0.3
		stick.anchor_right = 0.45
		stick.offset_top = 0
		stick.offset_right = 0
		stick.offset_left = 0
		stick.offset_bottom = 0
	_controls.add_child(stick)
	var jump := TouchBtn.new("ZIPLA", "green", 66.0, "jump", true)
	jump.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	jump.pressed.connect(func(): jump_pressed.emit())
	_controls.add_child(jump)
	var atk := TouchBtn.new("FIRLAT", "gold", 92.0, "spear")
	_atk_btn = atk
	_jump_btn = jump
	atk.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	atk.offset_left = -250
	atk.offset_top = -250
	atk.offset_right = -40
	atk.offset_bottom = -40
	atk.pressed.connect(func(): attack_pressed.emit())
	_controls.add_child(atk)
	_place_jump()

	# --- Sol alt, joystick'in sağı: elmas + emote'lar / küçük paket düğmesi (alt kenarda, oyunu kapatmaz)
	var shop := VBoxContainer.new()
	shop.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	shop.offset_left = 70 + ss
	shop.offset_top = -150
	shop.offset_bottom = -40
	shop.alignment = BoxContainer.ALIGNMENT_END
	shop.add_theme_constant_override("separation", 6)
	var gem_row := HBoxContainer.new()
	gem_row.add_theme_constant_override("separation", 10)
	gem_row.add_child(Icons.View.new("gem", 26, UI.SKY))
	_gems = UI.label("", 24)
	gem_row.add_child(_gems)
	shop.add_child(gem_row)
	shop.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_shop_box = VBoxContainer.new()
	_shop_box.add_theme_constant_override("separation", 6)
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
	var l := UI.label(title, 18, team.lightened(0.35))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if align_end else HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(l)
	var h := Hearts.new()
	h.color = color
	h.align_end = align_end
	h.custom_minimum_size = Vector2(90, 26)
	box.add_child(h)
	box.set_meta("hearts", h)
	return box


## Paket varsa emote butonlarını, yoksa "Satın Al · fiyat 200" butonunu gösterir.
func _score_box(col: Color) -> Label:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size = Vector2(92, 66)
	var l := UI.label("0", 34, Color.WHITE, false)
	l.label_settings.font = UI.font_bold()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -14)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var who := UI.label("", 16, Color(1, 1, 1, 0.95), false)
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	who.visible = false
	v.add_child(who)
	v.add_child(l)
	l.set_meta("panel", p)
	l.set_meta("who", who)
	_paint_box(l, col)
	return l


func _paint_box(l: Label, col: Color) -> void:
	var st := UI.box(col, 20, 0)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 2
	st.content_margin_bottom = 2
	st.shadow_size = 0
	(l.get_meta("panel") as Control).add_theme_stylebox_override("panel", st)


static func _bar_style(col: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = col
	st.set_corner_radius_all(4)
	return st


## Karşılıklı skor olmayan oyunlar (yarış, hayatta kalma): iki kutu da ne
## gösterdiğini üstünde yazar, takım rengi taşımaz. Örn. TUR 1/3 · SIRA 2/3
func set_stats(a_name: String, a: String, b_name: String, b: String) -> void:
	for q in [[_score_p, a_name, a], [_score_e, b_name, b]]:
		var l: Label = q[0]
		if not l.has_meta("stat"):
			l.set_meta("stat", true)
			_paint_box(l, Color("5b4fa8"))
		l.text = q[2]
		var who: Label = l.get_meta("who")
		who.text = q[1]
		who.visible = true


## İkiden fazla oyunculu oyunlar: tek rakip kartı yerine herkes görünür. Takım arkadaşı
## senin kartının yanında (mavi), rakipler sağda (kırmızı). list: [{look, mate}], sen hariç.
func set_players(list: Array) -> void:
	_rival_chip.visible = false
	for mate in [true, false]:
		var some := list.filter(func(p): return p.mate == mate)
		if some.is_empty():
			continue
		var box := PanelContainer.new()
		var st := UI.box(Color(UI.NAVY, 0.9), 24, 0)
		st.set_border_width_all(2)
		st.border_color = Color(UI.BLUE if mate else UI.RED, 0.85)
		st.content_margin_left = 4
		st.content_margin_right = 4
		st.content_margin_top = 4
		st.content_margin_bottom = 4
		box.add_theme_stylebox_override("panel", st)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.set_meta("crew", true)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		box.add_child(row)
		for p in some:
			p["cell"] = CrewCell.new(p.look, UI.BLUE if mate else UI.RED)
			row.add_child(p.cell)
		if mate:
			_left.add_theme_constant_override("separation", 6)
			_left.add_child(box)
		else:
			_right.add_child(box)
			_right.move_child(box, 0)
	_crew = list.map(func(p): return p.cell)


## i. oyuncunun (sen hariç) puanı/sırası ve elenip elenmediği.
func set_player(i: int, value: String, out: bool) -> void:
	if i < _crew.size():
		_crew[i].put(value, out)


## Skorların üstüne kimin olduğunu yazar (mavi = sen, kırmızı = rakip).
func set_sides(mine: String, other: String) -> void:
	for q in [[_score_p, mine], [_score_e, other]]:
		var who: Label = q[0].get_meta("who")
		who.text = q[1]
		who.visible = q[1] != ""


## Futbol oyunundaki oyuncu kartı gibi: avatar + isim + canlar.
func _chip(look: Dictionary, team: Color, align_end: bool) -> PanelContainer:
	var chip := PanelContainer.new()
	var cs := UI.box(Color(UI.NAVY, 0.9), 34, 0)
	cs.set_border_width_all(2)
	cs.border_color = Color(team, 0.85)
	cs.content_margin_top = 6
	cs.content_margin_bottom = 6
	cs.content_margin_left = 20 if align_end else 8
	cs.content_margin_right = 8 if align_end else 20
	chip.add_theme_stylebox_override("panel", cs)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var av := Avatar.new(look, team, false)
	av.custom_minimum_size = Vector2(58, 58)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER   # can yoksa isim ortada dursun
	col.add_theme_constant_override("separation", -3)
	var name := UI.label(look.name + ("" if align_end else " (%s)" % Tr.t("Sen")), 23, _name_color(look), false)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if align_end else HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(name)
	var h := Hearts.new()
	h.color = look.color
	h.align_end = align_end
	h.custom_minimum_size = Vector2(108, 30)
	col.add_child(h)
	if align_end:
		row.add_child(col)
		row.add_child(av)
	else:
		row.add_child(av)
		row.add_child(col)
	chip.add_child(row)
	chip.set_meta("hearts", h)
	return chip


## Plus üyesinin adı üst tabelada da altın.
static func _name_color(look: Dictionary) -> Color:
	return UI.GOLD if look.get("plus", false) else Color.WHITE


func _goal_label(width: float) -> Label:
	var l := UI.label("", 23, UI.NAVY, false)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(width, 0)
	return l


## Oyun açılırken kazanma koşulunu gösterir; 3-2-1 sayımı bitene kadar durur.
func show_goal(text: String) -> void:
	_goal_text.text = text
	_goal.visible = text != ""
	_goal.modulate.a = 1.0
	if _goal_tw:
		_goal_tw.kill()


## Geri sayım bitti, oyun başladı: kart kaybolur (duraklatınca yine okunur).
func hide_goal() -> void:
	if not _goal.visible:
		return
	_goal_tw = _goal.create_tween()
	_goal_tw.tween_property(_goal, "modulate:a", 0.0, 0.3)
	_goal_tw.tween_callback(_goal.hide)


## Duraklatma ve ayrılma pencerelerinin ortak kabuğu: oyun durur, perde iner.
func _pause_card(title: String) -> VBoxContainer:
	get_tree().paused = not live
	_pause_layer = ColorRect.new()
	_pause_layer.color = Color(0.12, 0.1, 0.2, 0.55)
	_pause_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_pause_layer)   # _root çentik payı kadar dar: perde bütün ekranı kaplasın
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.card(40))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_pause_layer.add_child(panel)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(440, 0)
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	var t := UI.label(title, 44, UI.NAVY, false)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	return v


## Sol üstteki çarpı: yanlışlıkla çıkılmasın diye sorar. Maç bittiyse sormadan çıkar.
func _ask_leave() -> void:
	if _end_box.visible:
		menu_pressed.emit()
		return
	if get_tree().paused or _pause_layer:
		return
	var v := _pause_card("Maçtan ayrılıyor musun?")
	var t := _goal_label(560)
	t.text = "Ayrılırsan bu maç yarıda kalır. Harcadığın can geri gelmez." if Profile.heart_at_stake() else "Ayrılırsan bu maç yarıda kalır."
	v.add_child(t)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	var go := UI.button("AYRIL", UI.RED, Color.WHITE, "", "", 30)
	go.pressed.connect(func():
		_toggle_pause()
		menu_pressed.emit())
	var stay := UI.button("OYUNDA KAL", UI.GREEN, Color.WHITE, "", "play", 30)
	stay.pressed.connect(_toggle_pause)
	for b in [go, stay]:
		b.custom_minimum_size.y = 80
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)


func _toggle_pause() -> void:
	var tree := get_tree()
	if tree.paused or _pause_layer:
		tree.paused = false
		if _pause_layer:
			_pause_layer.queue_free()
			_pause_layer = null
		return
	var v := _pause_card("Maç sürüyor" if live else "Duraklatıldı")
	if _goal_text.text != "":
		var gl := _goal_label(480)
		gl.text = _goal_text.text
		v.add_child(gl)
	var cont := UI.button("DEVAM ET", UI.GREEN, Color.WHITE, "", "play", 38)
	cont.pressed.connect(_toggle_pause)
	v.add_child(cont)
	var again := UI.button("Baştan başla", UI.SKY, Color.WHITE, "", "", 30)
	again.pressed.connect(func():
		_toggle_pause()
		restart_pressed.emit())
	again.visible = not live   # ortak maç tek kişinin isteğiyle baştan başlamaz
	v.add_child(again)
	var menu := UI.button("Ana menü", UI.PAPER, UI.NAVY, "", "home", 30)
	menu.pressed.connect(func():
		_toggle_pause()
		menu_pressed.emit())
	v.add_child(menu)
	# Ses ve müzik: hep kayıtlı ayarı gösterir, Ayarlar'daki anahtarlarla aynıdır
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 12)
	v.add_child(srow)
	srow.add_child(_audio_btn("sound", "Ses: Açık", "Ses: Kapalı", func(): return Profile.sound,
		func(on: bool): Profile.sound = on))
	srow.add_child(_audio_btn("note", "Müzik: Açık", "Müzik: Kapalı", func(): return Profile.music,
		func(on: bool): Profile.music = on))


## Elmas yetmedi: oyun durur, ne kadar eksik olduğu ve mağaza yolu görünür.
func show_gem_short(price: int) -> void:
	if is_instance_valid(_gem_layer):
		return
	get_tree().paused = not live
	_gem_layer = Control.new()
	_gem_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_gem_layer)
	var layer := _gem_layer
	var resume := func():
		if is_inside_tree():
			get_tree().paused = false
		if is_instance_valid(layer):
			layer.queue_free()
	var dim := UI.gem_short(layer, price, "MAĞAZAYA GİT", "bag", func():
		resume.call()
		shop_requested.emit(), "OYUNA DÖN", "Mağazaya gidersen bu oyun biter.",
		Callable() if live else refresh_shop)
	dim.tree_exited.connect(resume)


func _audio_btn(icon: String, on_text: String, off_text: String, read: Callable, write: Callable) -> Button:
	var b := UI.button(off_text, Color("efe6d6"), UI.NAVY, "", icon, 22)   # genişlik uzun yazıya göre
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var show := func():
		(b.get_meta("title") as Label).text = on_text if read.call() else off_text
		b.modulate.a = 1.0 if read.call() else 0.6
	b.pressed.connect(func():
		write.call(not read.call())
		Profile.save()
		Sfx.refresh_music()
		show.call())
	show.call()
	return b


func refresh_shop() -> void:
	_gems.text = str(Profile.diamonds)
	for c in _shop_box.get_children():
		c.queue_free()
	# Üstte Plus emote'ları, altta paket ya da satın alma düğmesi
	for list in [Pixel.plus_emotes() if Profile.plus else [], ["haha", "kizgin", "kalp", "gg"] if Profile.emote_pack else []]:
		if list.is_empty():
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_shop_box.add_child(row)
		for e in list:
			row.add_child(_emote_button(e))
	if not Profile.emote_pack:
		var b := Button.new()
		b.add_theme_font_override("font", UI.font())
		b.add_theme_font_size_override("font_size", 17)
		b.add_theme_color_override("font_color", Color.WHITE)
		b.add_theme_color_override("font_pressed_color", Color.WHITE)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		for st in ["normal", "hover", "pressed"]:
			var sb := UI.box(UI.PINK if st != "pressed" else UI.PINK.darkened(0.1), 22, 0)
			sb.content_margin_left = 14
			sb.content_margin_right = 16
			sb.content_margin_top = 6
			sb.content_margin_bottom = 6
			b.add_theme_stylebox_override(st, sb)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var ic := Icons.View.new("bag", 20, Color.WHITE)
		ic.position = Vector2(12, 12)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ic)
		b.custom_minimum_size = Vector2(0, 44)
		b.text = "      " + Tr.t("Emote Paketi")
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.pressed.connect(func(): buy_pressed.emit())
		_shop_box.add_child(b)


func _emote_button(e: String) -> Button:
	var b := Button.new()
	var img := Pixel.rect(Pixel.emote(e), 36)
	img.set_anchors_preset(Control.PRESET_FULL_RECT)
	img.offset_left = 6
	img.offset_top = 6
	img.offset_right = -6
	img.offset_bottom = -6
	b.add_child(img)
	b.custom_minimum_size = Vector2(48, 48)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.add_theme_stylebox_override("normal", UI.box(Color(0, 0, 0, 0.35), 18, 0))
	b.add_theme_stylebox_override("hover", UI.box(Color(0, 0, 0, 0.5), 18, 0))
	b.add_theme_stylebox_override("pressed", UI.box(Color(1, 1, 1, 0.3), 18, 0))
	b.focus_mode = Control.FOCUS_NONE
	b.set_meta("emote", e)
	b.pressed.connect(func(): emote_pressed.emit(e))
	return b


func set_score(p: int, e: int) -> void:
	_score_p.text = str(p)
	_score_e.text = str(e)


func set_round(n: int, total: int) -> void:
	set_info(Tr.t("RAUNT %d/%d") % [n, total])


func set_info(text: String) -> void:
	_round.text = text
	_info_pill.visible = text != ""


func set_timer(sec: float) -> void:
	var s := int(ceil(max(sec, 0.0)))
	_timer.text = "%d:%02d" % [s / 60, s % 60]
	var f := clampf(sec / time_total, 0.0, 1.0)
	_time_bar.anchor_right = f
	_time_bar.visible = f > 0.0
	var low := sec <= 10.0
	if low != _time_bar.get_meta("low", false):
		_time_bar.set_meta("low", low)
		_time_bar.add_theme_stylebox_override("panel", _bar_style(UI.RED if low else UI.GOLD))
		_timer.label_settings.font_color = Color("ff9a8f") if low else Color.WHITE


## Tabelanın altındaki geri sayım: 10, 9, 8... 0 ya da altı gizler.
func show_rush(sec: float) -> void:
	var n := int(ceil(sec))
	_rush.visible = n > 0
	if n <= 0 or _rush.text == str(n):
		return
	_rush.text = str(n)
	_rush.label_settings.font_color = Color("ff7a6b") if n <= 3 else Color("ffe066")
	_rush.pivot_offset = _rush.size / 2.0
	_rush.scale = Vector2.ONE * 1.35
	_rush.create_tween().tween_property(_rush, "scale", Vector2.ONE, 0.25)
	Sfx.play("beep", -8.0)


## Sağ üstte "Emuci bitirdi!" kartı: 4 sn durur, birden çoğu alt alta dizilir.
func finish_note(text: String) -> void:
	var p := PanelContainer.new()
	var st := UI.box(Color(UI.GREEN, 0.95), 20, 0)
	st.content_margin_left = 16
	st.content_margin_right = 20
	st.content_margin_top = 4
	st.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_END
	p.set_meta("finish", true)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	p.add_child(row)
	row.add_child(Icons.View.new("flag", 30, Color.WHITE))
	row.add_child(UI.label(text, 24, Color.WHITE, false))
	var col := _right.get_parent()
	col.add_child(p)
	col.move_child(p, _hint.get_index())
	var tw := p.create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)


## Avcı sayarken ekranı kapatır; nereye saklanıldığını göremez.
func blind(on: bool, sec := 0.0) -> void:
	if _blind == null:
		if not on:
			return
		_blind = ColorRect.new()
		_blind.color = Color("241f3d")
		_blind.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_blind.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_blind)
		move_child(_blind, 0)
		var l := UI.label("", 40)
		l.set_anchors_preset(Control.PRESET_CENTER)
		l.grow_horizontal = Control.GROW_DIRECTION_BOTH
		l.grow_vertical = Control.GROW_DIRECTION_BOTH
		l.offset_top = 90
		l.offset_bottom = 90
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_blind.add_child(l)
	_blind.visible = on
	(_blind.get_child(0) as Label).text = Tr.t("GÖZLERİN KAPALI  %d") % int(ceil(sec))


func set_hp(p: int, e: int) -> void:
	_p_hp.value = p
	_e_hp.value = e
	_p_hp.queue_redraw()
	_e_hp.queue_redraw()


const COUNT_COLORS := {"3": Color("ff7a6b"), "2": Color("ffb347"), "1": Color("ffe066")}
const CONFETTI := [Color("ff6b9d"), Color("ffd34d"), Color("5fd4ff"), Color("7be37a"), Color("b48cff"), Color("ffffff")]


## Ortadaki büyük yazı: geri sayım, BAŞLA!, gol/zafer. Türüne göre boyut, animasyon ve efekt.
func show_banner(text: String, color := Color.WHITE) -> void:
	_banner.text = text
	if text == "":
		return
	var kind := "text"
	if text.length() <= 1:
		kind = "count"
	elif text == "BAŞLA!":
		kind = "go"
	elif text == "KAZANDIN!" or text == "GOOOL!" or text.begins_with(Tr.t("MAÇ BİTTİ: %d - %d").get_slice("%", 0)):
		kind = "win"
	elif text == "KAYBETTİN" or text == "BERABERE":
		kind = "lose"
	var size: int = {"count": 120, "go": 92, "win": 76, "lose": 60, "text": 40}[kind]
	if kind == "count":
		color = COUNT_COLORS.get(text, color)
	elif kind == "lose":
		color = Color("c9d4f0")
	var ls: LabelSettings = _banner.label_settings
	ls.font_color = color
	ls.font_size = size
	ls.outline_size = maxi(8, size / 4)
	if kind in ["win", "lose"]:
		_goal.hide()
	# Nasıl kazanılır kartı duruyorsa sayım onun altına iner
	var off := 40.0 if _goal.visible else -170.0
	_banner.offset_top = off
	_banner.offset_bottom = off
	_banner.pivot_offset = _banner.size / 2.0
	_banner.modulate.a = 1.0
	var from_scale: float = {"count": 2.4, "go": 0.3, "win": 0.2, "lose": 1.5, "text": 1.15}[kind]
	_banner.scale = Vector2.ONE * from_scale
	_banner.rotation = {"count": 0.0, "go": -0.14, "win": -0.2, "lose": 0.0, "text": 0.0}[kind]
	var tw := create_tween().set_parallel()
	var dur := 0.45 if kind == "go" or kind == "win" else 0.3
	tw.tween_property(_banner, "scale", Vector2.ONE, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_banner, "rotation", 0.0, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var c := Vector2(_root.size.x * 0.5, _root.size.y * 0.5 + off)
	match kind:
		"count":
			_ring(c, color)
		"go":
			_ring(c, color)
			_confetti(c, 30)
		"win":
			_ring(c, color)
			_confetti(c, 60)
		"lose":
			tw.tween_property(_banner, "modulate:a", 0.85, 0.4)


## Genişleyip sönen halka.
class _Ring extends Control:
	var col := Color.WHITE
	var t := 0.0

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		draw_arc(Vector2.ZERO, 50.0 + t * 320.0, 0.0, TAU, 72, Color(col.r, col.g, col.b, (1.0 - t) * 0.9), 4.0 + 16.0 * (1.0 - t), true)
		draw_arc(Vector2.ZERO, 30.0 + t * 200.0, 0.0, TAU, 72, Color(1, 1, 1, (1.0 - t) * 0.6), 3.0, true)


func _ring(at: Vector2, col: Color) -> void:
	var r := _Ring.new()
	r.col = col
	r.position = at
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(r)
	var tw := r.create_tween()
	tw.tween_property(r, "t", 1.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(r.queue_free)


func _confetti(at: Vector2, amount: int) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = 1.3
	p.direction = Vector2(0, -1)
	p.spread = 110.0
	p.initial_velocity_min = 260.0
	p.initial_velocity_max = 620.0
	p.gravity = Vector2(0, 900)
	p.angular_velocity_min = -540.0
	p.angular_velocity_max = 540.0
	p.scale_amount_min = 7.0
	p.scale_amount_max = 14.0
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8, 1.0])
	g.colors = PackedColorArray(CONFETTI)
	p.color_initial_ramp = g
	_root.add_child(p)
	p.emitting = true
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)


var _hint_tw: Tween


func show_hint(text: String) -> void:
	_hint.text = text
	if _hint_tw:
		_hint_tw.kill()
	if text == "":
		_hint.modulate.a = 0.0
		return
	_hint.modulate.a = 0.9
	_hint_tw = create_tween()
	_hint_tw.tween_interval(2.5)
	_hint_tw.tween_property(_hint, "modulate:a", 0.0, 0.6)


## Patlama gibi anlık olaylar için: küçük, üstte, kendiliğinden solan yazı.
## Ortadaki büyük banner'ın aksine aksiyonu kapatmaz.
func pop_text(text: String, color := Color.WHITE) -> void:
	var l := UI.label(text, 26, color)
	l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.offset_top = 150
	l.modulate.a = 0.0
	_root.add_child(l)
	var tw := create_tween().set_parallel()
	tw.tween_property(l, "modulate:a", 0.95, 0.12)
	tw.tween_property(l, "offset_top", 138.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(0.5)
	tw.chain().tween_property(l, "modulate:a", 0.0, 0.35)
	tw.chain().tween_callback(l.queue_free)


func toast(text: String) -> void:
	show_hint(text)


func show_end(visible_: bool) -> void:
	_end_box.visible = visible_
	_controls.visible = not visible_
	look.release()
	if visible_:
		_offer_double()
	elif is_instance_valid(_double):
		_double.queue_free()


## Madalya elmasını reklamla ikiye katlama.
var _double: Button


func _offer_double() -> void:
	var n := Medals.last_reward
	if n <= 0 or not Ads.reward_ready():
		return
	var b := UI.button(Tr.t("2 KATI  ·  +%d") % n, UI.ORANGE, Color.WHITE, "Reklam izle", "gem", 34)
	_double = b
	_end_box.add_child(b)
	b.pressed.connect(func():
		b.disabled = true
		Ads.reward(func(won: bool):
			if won:
				Medals.last_reward = 0
				Profile.add_diamonds(n)
			if not is_instance_valid(b):
				return
			if won:
				Sfx.play("coin")
				toast(Tr.t("+%d elmas kazandın!") % n)
				refresh_shop()
				b.queue_free()
			else:
				b.disabled = false))


## Yuvarlak avatar: takım renginde halka + karakter rengi + piksel yüz.
## Küçük oyuncu kutucuğu: yüz, altında adı, köşede puanı; elenen soluklaşır ve çarpı alır.
class CrewCell extends Control:
	var _face: Avatar
	var _name: Label
	var _pill: PanelContainer
	var _val: Label
	var _cross: Control
	var out := false

	func _init(look: Dictionary, ring: Color) -> void:
		custom_minimum_size = Vector2(62, 64)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_face = Avatar.new(look, ring, false)
		_face.position = Vector2(8, 0)
		_face.size = Vector2(46, 46)
		add_child(_face)
		_name = UI.label(look.name, 14, UI.GOLD if look.get("plus", false) else Color.WHITE, false)
		_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_name.position = Vector2(0, 44)
		_name.size = Vector2(62, 20)
		add_child(_name)
		_cross = Control.new()
		_cross.position = Vector2(8, 0)
		_cross.size = Vector2(46, 46)
		_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cross.visible = false
		_cross.draw.connect(func():
			for p in [[Vector2(12, 12), Vector2(34, 34)], [Vector2(34, 12), Vector2(12, 34)]]:
				_cross.draw_line(p[0], p[1], Color.WHITE, 9.0, true)
				_cross.draw_line(p[0], p[1], UI.RED, 5.0, true))
		add_child(_cross)
		_pill = PanelContainer.new()
		var st := UI.box(UI.GOLD, 10, 0)
		st.content_margin_left = 6
		st.content_margin_right = 6
		st.content_margin_top = 0
		st.content_margin_bottom = 0
		st.shadow_size = 0
		_pill.add_theme_stylebox_override("panel", st)
		_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pill.visible = false
		_val = UI.label("", 15, UI.NAVY, false)
		_pill.add_child(_val)
		add_child(_pill)

	func put(value: String, p_out: bool) -> void:
		if value == _val.text and p_out == out:
			return
		out = p_out
		_val.text = value
		_pill.visible = value != ""
		_pill.reset_size()
		_pill.position = Vector2(62 - _pill.get_combined_minimum_size().x, 0)
		_cross.visible = out
		_face.modulate.a = 0.45 if out else 1.0
		_name.modulate.a = 0.55 if out else 1.0


class Avatar extends Control:
	var look: Dictionary
	var ring: Color
	var alien := false

	func _init(p_look: Dictionary, p_ring: Color, p_alien: bool) -> void:
		look = p_look
		ring = p_ring
		alien = p_alien
		custom_minimum_size = Vector2(40, 40)
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0
		draw_circle(c, r, Color("1f1424"), true, -1.0, true)
		draw_circle(c, r - 3, ring, true, -1.0, true)
		draw_circle(c, r - 8, Color("1f1424"), true, -1.0, true)
		if alien:
			draw_circle(c, r - 10, Color("b9e6b4"), true, -1.0, true)
			var tex := Pixel.icon("alien")
			var s := (r - 12) * 1.6
			draw_texture_rect(tex, Rect2(c - Vector2(s, s) / 2.0, Vector2(s, s)), false)
			return
		draw_circle(c, r - 10, look.color, true, -1.0, true)
		# Piksel yüz: düğme gözler + yanaklar + ağız
		var u := (r - 10) / 6.0
		for sx in [-1.0, 1.0]:
			var e := c + Vector2(sx * 2.0 * u, -0.6 * u)
			draw_rect(Rect2(e - Vector2(u, u), Vector2(u * 2, u * 2)), Color("1f1424"))
			draw_rect(Rect2(e - Vector2(u, u), Vector2(u * 0.8, u * 0.8)), Color.WHITE)
			draw_rect(Rect2(c + Vector2(sx * 3.4 * u - u * 0.7, 1.0 * u), Vector2(u * 1.4, u * 0.8)), Color("ff8fb0"))
		draw_rect(Rect2(c + Vector2(-u, 1.6 * u), Vector2(u * 2, u * 0.6)), Color("1f1424"))


## Üst çubuktaki yuvarlak düğme (çıkış, duraklat).
class PauseBtn extends Control:
	signal pressed
	var icon := "pause"
	var _down := false

	func _init(p_icon := "pause") -> void:
		icon = p_icon
		custom_minimum_size = Vector2(62, 62)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _gui_input(event: InputEvent) -> void:
		var d := _down
		if event is InputEventScreenTouch:
			d = event.pressed
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			d = event.pressed
		if d and not _down:
			pressed.emit()
		if d != _down:
			_down = d
			queue_redraw()
		accept_event()

	func _draw() -> void:
		var r := minf(size.x, size.y) / 2.0 - 4.0
		var c := size / 2.0 + (Vector2(0, 3) if _down else Vector2.ZERO)
		if not _down:
			draw_circle(size / 2.0 + Vector2(0, 5), r, UI.NAVY.darkened(0.35), true, -1.0, true)
		draw_circle(c, r, UI.NAVY, true, -1.0, true)
		draw_arc(c, r - 2.0, 0, TAU, 40, Color(1, 1, 1, 0.18), 3.0, true)
		Icons.draw(self, icon, c, r * 1.05, Color.WHITE)


## Kalp şeklinde can göstergesi.
class Hearts extends Control:
	var value := Fighter.MAX_HP
	var color := Color.RED
	var align_end := false

	func _draw() -> void:
		var r := size.y * 0.27
		var step := r * 4.3
		for i in Fighter.MAX_HP:
			var x := (size.x - (i + 0.5) * step) if align_end else ((i + 0.5) * step)
			var c := Vector2(x, size.y * 0.48)
			var col := color if i < value else Color(0, 0, 0, 0.3)
			var pts := PackedVector2Array([c + Vector2(-r * 1.9, -2), c + Vector2(r * 1.9, -2), c + Vector2(0, r * 1.9)])
			for pass_ in 2:
				var grow := 2.0 if pass_ == 0 else 0.0
				var cc := Color(0.11, 0.09, 0.19) if pass_ == 0 else col
				draw_circle(c + Vector2(-r, -4), r + grow, cc, true, -1.0, true)
				draw_circle(c + Vector2(r, -4), r + grow, cc, true, -1.0, true)
				var p2 := PackedVector2Array()
				for p in pts:
					p2.append(c + (p - c) * (1.0 + grow / 18.0))
				draw_colored_polygon(p2, cc)


## Boş ekranı sürükleyince kamera karakterin etrafında döner: yana = sağ/sol, dikey = yukarı/aşağı.
## `stay` açıksa bırakınca olduğu yerde kalır (iki kez dokununca başa döner); kapalıysa kendi döner.
class LookPad extends Control:
	const FULL_TURN := 0.55     ## ekran genişliğinin bu kadarı yarım tur
	const LOW := 0.09           ## kameranın karaktere göre en alçak ve en yüksek açısı (radyan)
	const HIGH := 1.4
	const TAP_MOVE := 14.0
	const TAP_MS := 300
	var yaw := 0.0
	var pitch := 0.0            ## artı: kamera yükselir (aşağı bakar), eksi: alçalır
	var stay := false
	var _touch := -2
	var _idle := 0.0
	var _home := false          ## başa dönüyor
	var _moved := 0.0
	var _press_ms := -10000
	var _tap_ms := -10000

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func release() -> void:
		_touch = -2

	func held() -> bool:
		return _touch != -2

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			if event.pressed and _touch < 0:
				_begin(event.index)
			elif not event.pressed and event.index == _touch:
				_end()
		elif event is InputEventScreenDrag:
			if event.index == _touch:
				_turn(event.relative)
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and _touch == -2:
				_begin(-1)
			elif not event.pressed and _touch == -1:
				_end()
		elif event is InputEventMouseMotion and _touch == -1:
			_turn(event.relative)

	func _begin(id: int) -> void:
		_touch = id
		_moved = 0.0
		_press_ms = Time.get_ticks_msec()

	func _end() -> void:
		_touch = -2
		var now := Time.get_ticks_msec()
		if _moved > TAP_MOVE or now - _press_ms > TAP_MS:
			return
		if now - _tap_ms < TAP_MS * 1.5:
			_home = true
		_tap_ms = now

	func _turn(d: Vector2) -> void:
		_moved += d.length()
		if _moved > TAP_MOVE:
			_home = false
		var k := PI / FULL_TURN / maxf(size.x, 1.0)
		yaw = wrapf(yaw - d.x * k, -PI, PI)
		pitch = clampf(pitch + d.y * k, -HIGH, HIGH)

	func _process(delta: float) -> void:
		_idle = 0.0 if held() else _idle + delta
		if _home or (not stay and _idle > 0.5):
			var k := exp(-7.0 * delta)
			yaw *= k
			pitch *= k
			if absf(yaw) < 0.005 and absf(pitch) < 0.005:
				yaw = 0.0
				pitch = 0.0
				_home = false

	## Kamerayı (yer, baktığı nokta) `c` etrafında `pitch` kadar kaldırır ya da indirir.
	## Sınıra dayanınca `pitch` de orada kalır: geri sürükleyince kamera hemen döner.
	func tilt(eye: Vector3, at: Vector3, c: Vector3) -> Array[Vector3]:
		var v := eye - c
		var flat := Vector2(v.x, v.z).length()
		if pitch == 0.0 or flat < 0.1:
			return [eye, at]
		var e := atan2(v.y, flat)
		var g := at - eye
		var down := atan2(-g.y, Vector2(g.x, g.z).length())
		pitch = clampf(pitch, minf(LOW - e, 0.0), maxf(minf(HIGH - e, HIGH - down), 0.0))
		var axis := v.cross(Vector3.UP).normalized()
		return [c + v.rotated(axis, pitch), c + (at - c).rotated(axis, pitch)]


## Sanal joystick: zeytin yeşili piksel çerçeve + altın top (dokunmatik + fare).
class VirtualStick extends Control:
	var vector := Vector2.ZERO
	var floating := false
	var home_size := 260.0
	var _touch := -2
	var _knob := Vector2.ZERO
	var _center := Vector2.ZERO

	func _ready() -> void:
		resized.connect(_home)
		_home()

	func _home() -> void:
		if floating:
			_center = Vector2(50 + home_size / 2.0, size.y - 50 - home_size / 2.0)
		else:
			_center = size / 2.0
		queue_redraw()

	func _radius() -> float:
		return (home_size if floating else size.x) * 0.46

	func _gui_input(event: InputEvent) -> void:
		var start := false
		if event is InputEventScreenTouch:
			if event.pressed and _touch == -2:
				_touch = event.index
				start = true
			elif not event.pressed and event.index == _touch:
				_release()
		elif event is InputEventScreenDrag and event.index == _touch:
			_set_knob(event.position)
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_touch = -1
				start = true
			elif _touch == -1:
				_release()
		elif event is InputEventMouseMotion and _touch == -1:
			_set_knob(event.position)
		if start:
			if floating:
				_center = event.position
			_set_knob(event.position)
		accept_event()

	## Hassasiyet: aynı itme miktarında daha hızlı tepki; ölü bölge küçük titremeleri yok sayar.
	func _set_knob(p: Vector2) -> void:
		var r := _radius() * 0.65
		_knob = (p - _center).limit_length(r)
		var v := Vector2(_knob.x, -_knob.y) / r
		var m := v.length()
		var dz := Profile.stick_dead
		if m < dz:
			vector = Vector2.ZERO
		else:
			var k := clampf((m - dz) / (1.0 - dz) * Profile.stick_sens, 0.0, 1.0)
			vector = v.normalized() * k
		queue_redraw()

	func _release() -> void:
		_touch = -2
		_knob = Vector2.ZERO
		vector = Vector2.ZERO
		_home()

	func _draw() -> void:
		var c := _center
		var R := _radius()
		var held := _touch != -2
		var a_base := 0.85 if held or not floating else 0.55
		# Gölge + lacivert dış çerçeve + krem iç (cam hissi)
		draw_circle(c + Vector2(0, 8), R + 6, Color(0.08, 0.06, 0.14, 0.22 * a_base), true, -1.0, true)
		draw_circle(c, R + 6, Color(UI.NAVY, 0.85 * a_base), true, -1.0, true)
		draw_circle(c, R, Color(1.0, 0.98, 0.94, 0.55 * a_base), true, -1.0, true)
		draw_circle(c, R * 0.72, Color(1, 1, 1, 0.18 * a_base), true, -1.0, true)
		draw_arc(c, R - 2.0, PI * 1.08, PI * 1.92, 32, Color(1, 1, 1, 0.55 * a_base), 4.0, true)
		# Örgü dikiş halkası (kesik çizgi)
		for i in 28:
			var a := TAU * i / 28.0
			var p1 := c + Vector2(cos(a), sin(a)) * R * 0.86
			draw_line(p1, p1 + Vector2(cos(a + 1.2), sin(a + 1.2)) * R * 0.06, Color(UI.NAVY, 0.22 * a_base), 3.0, true)
		# Yön okları (chevron)
		for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var p: Vector2 = c + d * R * 0.66
			var side: Vector2 = Vector2(-d.y, d.x)
			var on := held and _knob.length() > 6.0 and _knob.normalized().dot(d) > 0.7
			var col := UI.GREEN if on else Color(UI.NAVY, 0.45 * a_base)
			draw_polyline(PackedVector2Array([p - d * R * 0.05 + side * R * 0.09, p + d * R * 0.05, p - d * R * 0.05 - side * R * 0.09]), col, 6.0, true)
		if held and _knob.length() > 4.0:
			var ang := _knob.angle()
			draw_arc(c, R + 2.0, ang - 0.55, ang + 0.55, 18, UI.GREEN, 9.0, true)
		# Topuz: parlak yün yumağı
		var k := c + _knob
		var kr := R * 0.42
		draw_circle(k + Vector2(0, 7), kr, Color(0.08, 0.06, 0.14, 0.3), true, -1.0, true)
		draw_circle(k, kr, UI.SKY.darkened(0.25), true, -1.0, true)
		draw_circle(k + Vector2(0, -2), kr * 0.94, UI.SKY, true, -1.0, true)
		for i in 4:
			var off := (i - 1.5) * kr * 0.3
			draw_arc(k + Vector2(off, -off * 0.4), kr * 0.78, PI * 0.12, PI * 0.88, 18, Color(1, 1, 1, 0.2), 3.5, true)
		draw_arc(k, kr - 1.5, 0, TAU, 40, UI.NAVY.lerp(UI.SKY, 0.4), 3.0, true)
		_ellipse(k + Vector2(-kr * 0.28, -kr * 0.42), Vector2(kr * 0.42, kr * 0.2), Color(1, 1, 1, 0.55))

	func _ellipse(c: Vector2, r: Vector2, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in 24:
			var a := TAU * i / 24.0
			pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
		draw_colored_polygon(pts, col)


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
		var col: Color = {"green": UI.GREEN, "gold": UI.ORANGE, "red": UI.PINK, "blue": UI.SKY, "olive": UI.NAVY}.get(pal, UI.ORANGE)
		var press := 4.0 if _down else 0.0
		var r := radius * (0.95 if _down else 1.0)
		var base := size / 2.0 - Vector2(0, 8)
		var c := base + Vector2(0, press)
		# Yumuşak gölge + lacivert çerçeve (marka çerçevesi) + alt dudak
		draw_circle(base + Vector2(0, 12), r + 8, Color(0.08, 0.06, 0.14, 0.25), true, -1.0, true)
		draw_circle(base + Vector2(0, 7), r + 7, UI.NAVY.darkened(0.25), true, -1.0, true)
		draw_circle(c, r + 7, UI.NAVY, true, -1.0, true)
		draw_circle(c, r + 2, Color(1, 1, 1, 0.9), true, -1.0, true)
		# Gövde: kenardan ortaya açılan degrade
		var steps := 10
		for k in steps:
			var t := float(k) / steps
			draw_circle(c + Vector2(0, t * r * 0.12), r * (1.0 - t * 0.55), col.darkened(0.22 * (1.0 - t)).lightened(0.12 * t), true, -1.0, true)
		# İç dikiş halkası
		for i in 32:
			var a := TAU * i / 32.0
			var p1 := c + Vector2(cos(a), sin(a)) * r * 0.84
			draw_line(p1, p1 + Vector2(cos(a + 1.3), sin(a + 1.3)) * r * 0.07, Color(1, 1, 1, 0.35), 2.5, true)
		# Cam parlaması (üstte yarım elips)
		var gl := PackedVector2Array()
		for i in 25:
			var a := PI + PI * i / 24.0
			gl.append(c + Vector2(cos(a) * r * 0.72, sin(a) * r * 0.5 - r * 0.22))
		draw_colored_polygon(gl, Color(1, 1, 1, 0.22 if not _down else 0.12))
		if icon_name != "":
			var n: String = {"chest": "bag", "coin": "star", "swords": "spear", "alien": "person"}.get(icon_name, icon_name)
			Icons.draw(self, n, c + Vector2(0, 3), radius * 0.72, Color(0.08, 0.06, 0.14, 0.25))
			Icons.draw(self, n, c, radius * 0.72, Color.WHITE)
		# Etiket yok: ikon yeterli. İkonsuz butonda yazı ortada, küçük.
		if icon_name == "":
			var f := UI.font_bold()
			var fs := int(clampf(radius * 0.3, 14, 22))
			var txt := Tr.t(text)
			var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(f, c + Vector2(-w / 2.0, fs * 0.35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
