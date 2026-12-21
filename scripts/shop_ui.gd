extends HBoxContainer
## MAĞAZA İÇERİĞİ: solda karakterin canlı 3D önizlemesi (dene-gör),
## sağda sekmeler (Karakter, Şapka, Gözlük, Kolye, Saat, Ayakkabı, Emote)
## ve marka kartları. Seçili ürün önizlemede karakterin üstünde görünür.

const CARD := Vector2(224, 220)
const BOX_PAD := 8
const EDGE := 10
const ART := preload("res://scripts/item_art.gd")

signal play_wanted   ## elmas kazanmak için oynama ekranı istendi
signal shop_wanted   ## envanter boş: mağazaya git
signal changed   ## elmas/kıyafet değişti (menü yenilensin)

var look_index := 0
var tab := "hat"
var owned := false        ## Envanter: yalnız oyuncunun ürünleri, satış yok

var _vp: SubViewport
var _detail: _ItemIcon
var _pivot: Node3D
var _grid: GridContainer
var _tabs: HBoxContainer
var _tab_sc: ScrollContainer
var _action: Button
var _try_b: Button        ## reklamla 24 saat dene; denerken satın almaya döner
var _plus_box: VBoxContainer   ## en altta, Plus üyelerine özel bölüm
var _plus_grid: GridContainer
var _poll := 0.0
var _info: Label
var _brand_l: Label
var _sel_id := ""         ## seçili ürün id (karakter sekmesinde "look:<i>")
var _t := 0.0
var _host: Control


func _ready() -> void:
	add_theme_constant_override("separation", 22)
	# Sol: önizleme, altında bilgi ve düğme
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(340, 0)
	left.add_theme_constant_override("separation", 10)
	add_child(left)
	var pv := PanelContainer.new()
	var ps := UI.box(Color("f3ead8"), 30, 0, Color("e2d6c0"))
	ps.set_border_width_all(3)
	ps.set_content_margin_all(0)
	pv.add_theme_stylebox_override("panel", ps)
	pv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(pv)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(340, 270)
	pv.add_child(svc)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	svc.add_child(_vp)
	_build_preview_scene()
	# Saat seçilince sağ üstte büyük kadran detayı
	_detail = _ItemIcon.new()
	_detail.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_detail.offset_left = -98
	_detail.offset_top = 10
	_detail.offset_right = -10
	_detail.offset_bottom = 98
	_detail.framed = true
	_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail.visible = false
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.add_child(holder)
	holder.add_child(_detail)
	_brand_l = UI.label("", 22, UI.NAVY, false)
	_brand_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(_brand_l)
	_info = UI.label("", 18, UI.NAVY.lerp(UI.KNIT, 0.35), false)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(340, 78)
	left.add_child(_info)
	_action = UI.button("AL", UI.GREEN, Color.WHITE, "", "gem", 28)
	_action.custom_minimum_size = Vector2(340, 74)
	_action.pressed.connect(_on_action)
	left.add_child(_action)
	var ai: Control = (_action.get_meta("title") as Label).get_parent().get_parent().get_child(0)
	ai.replace_by(UI.GemDot.new(40))
	ai.free()
	_try_b = UI.button("REKLAM İZLE  ·  24 SAAT", UI.PINK, Color.WHITE, "", "play", 22)
	_try_b.custom_minimum_size = Vector2(340, 58)
	_try_b.visible = false
	_try_b.pressed.connect(_on_try)
	left.add_child(_try_b)
	# Sağ: sekmeler + kutu içinde ürünler
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(right)
	# Büyük sekmeler: hepsi birden sığmaz, yana kayar
	var tab_box := PanelContainer.new()
	tab_box.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	right.add_child(tab_box)
	_tab_sc = ScrollContainer.new()
	_tab_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_tab_sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tab_sc.scroll_deadzone = 12
	tab_box.add_child(_tab_sc)
	tab_box.add_child(UI.EdgeFade.new(_tab_sc))
	tab_box.add_child(UI.MoreHint.new(_tab_sc, true))
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 10)
	var tab_pad := MarginContainer.new()   # köşeler ve gölge kutuda kesilmesin
	for q in [["left", 8], ["right", 8], ["top", 3], ["bottom", 10]]:
		tab_pad.add_theme_constant_override("margin_" + q[0], q[1])
	tab_pad.mouse_filter = Control.MOUSE_FILTER_PASS
	_tab_sc.add_child(tab_pad)
	tab_pad.add_child(_tabs)
	var tabs := [["look", "Karakter"], ["hat", "Şapka"], ["glasses", "Gözlük"], ["necklace", "Kolye"],
			["watch", "Saat"], ["shoes", "Ayakkabı"], ["emote", "Emote"]]
	# Elmas ve Plus her zaman görünür; satın alma olmayan cihazda nedenini yazar
	tabs.push_front(["all", "Hepsi"] if owned else ["gems", "Elmas"])
	for t in tabs:
		var b := Button.new()
		b.text = t[1]
		b.add_theme_font_override("font", UI.font_bold())
		b.add_theme_font_size_override("font_size", 28)
		b.custom_minimum_size = Vector2(0, 58)
		b.mouse_filter = Control.MOUSE_FILTER_PASS   # parmakla yana kaydırma düğmenin üstünden de çalışsın
		b.set_meta("tab", t[0])
		var tid: String = t[0]
		b.pressed.connect(func(): _set_tab(tid))
		_tabs.add_child(b)
	var frame := PanelContainer.new()
	var fst := UI.box(Color("f3ead8"), 26, 0, Color("e2d6c0"))
	fst.set_border_width_all(3)
	fst.set_content_margin_all(BOX_PAD)
	frame.add_theme_stylebox_override("panel", fst)
	right.add_child(frame)
	# En az 2 sıra x 3 ürün tam görünür
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(CARD.x * 3 + 14 * 2 + 34, CARD.y * 2 + 14 + EDGE * 2)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 12
	frame.add_child(sc)
	frame.add_child(UI.MoreHint.new(sc))
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	var edge := MarginContainer.new()   # seçili kartın parıltısı kutuda kesilmesin
	edge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for k in ["top", "bottom"]:
		edge.add_theme_constant_override("margin_" + k, EDGE)
	sc.add_child(edge)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 14)
	edge.add_child(stack)
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(_grid)
	_plus_box = VBoxContainer.new()
	_plus_box.add_theme_constant_override("separation", 12)
	stack.add_child(_plus_box)
	_plus_box.add_child(_plus_head())
	_plus_grid = GridContainer.new()
	_plus_grid.columns = 3
	_plus_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_plus_grid.add_theme_constant_override("h_separation", 14)
	_plus_grid.add_theme_constant_override("v_separation", 14)
	_plus_box.add_child(_plus_grid)
	_set_tab(tab)
	if Iap.inst:
		Iap.inst.changed.connect(_on_store_changed)
		Iap.inst.refresh()


## Plus bölümünün başlığı: turuncu şerit, yıldız.
func _plus_head() -> Control:
	var p := PanelContainer.new()
	var s := UI.box(UI.ORANGE, 20, 0)
	s.shadow_size = 0
	s.content_margin_top = 4
	s.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(Icons.View.new("star", 30, Color.WHITE))
	h.add_child(UI.label("PLUS ÜYELERİNE ÖZEL", 24, Color.WHITE, false))
	p.add_child(h)
	return p


## Fiyatlar geldi, üyelik değişti ya da elmas eklendi.
func _on_store_changed() -> void:
	if tab == "gems":
		var keep := _sel_id
		_set_tab(tab)
		_select(keep)
	changed.emit()


func _process(delta: float) -> void:
	_t += delta
	_poll += delta
	if _poll > 0.5:   # reklam pencere açıkken de hazır olabilir
		_poll = 0.0
		_refresh_try()
	if _pivot:
		_pivot.rotation.y = PI + sin(_t * 0.7) * 0.6
		_pivot.position.y = sin(_t * 2.0) * 0.03


func _build_preview_scene() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 0.96, 0.92)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.2
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	sun.light_energy = 1.1
	_vp.add_child(sun)
	var rim := OmniLight3D.new()
	rim.position = Vector3(2, 2, -2)
	rim.light_color = Color(1, 0.8, 0.9)
	rim.light_energy = 1.5
	_vp.add_child(rim)
	var ped := Node3D.new()
	ped.position = Vector3(0, -1.41, 0)   # peluşun ayaklarının hemen altı
	_vp.add_child(ped)
	Plush.add_mesh(ped, Plush.cylinder(0.98, 0.22), Plush.wool(UI.PAPER, 6.0, 0.4, 0.45))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.9
	ring.outer_radius = 1.06
	Plush.add_mesh(ped, ring, Plush.wool(UI.PINK, 12.0, 0.4), Vector3(0, 0.1, 0))
	var cam := Camera3D.new()
	cam.fov = 30
	# En uzun kulak + en yüksek şapka ve minderin tamamı kadrajda kalacak uzaklık
	cam.position = Vector3(0, 0.7, 7.2)
	_vp.add_child(cam)
	cam.look_at(Vector3(0, -0.08, 0))
	_rebuild_plush()


## Önizlemedeki peluşu, seçili ürünle denenmiş halde yeniden kur.
func _rebuild_plush() -> void:
	if _pivot:
		_pivot.queue_free()
	_pivot = Node3D.new()
	_vp.add_child(_pivot)
	var li := look_index
	var outfit: Dictionary = Profile.outfit.duplicate()
	if _sel_id.begins_with("look:"):
		li = int(_sel_id.substr(5))
	elif _sel_id != "":
		var it := Shop.item(_sel_id)
		if not it.is_empty():
			outfit[it.slot] = _sel_id
	var look: Dictionary = (Plush.LOOKS[li] as Dictionary).duplicate()
	look["outfit"] = outfit
	Plush.build_body(_pivot, look)
	Plush.build_display_limbs(_pivot, look)
	_pivot.scale = Vector3.ONE * 0.9


## Seçili sekme yana kaymış olsa da görünür kalsın (yerleşim bir kare sonra belli olur).
func _reveal_tab(b: Control) -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if is_instance_valid(b) and is_inside_tree():
		if b.get_index() == 0:
			_tab_sc.scroll_horizontal = 0
		else:
			_tab_sc.ensure_control_visible(b)


func _set_tab(t: String) -> void:
	tab = t
	_sel_id = ""
	for b in _tabs.get_children():
		var on: bool = b.get_meta("tab") == t
		var st := UI.box(UI.NAVY if on else Color("efe6d6"), 22, 0)
		st.content_margin_left = 22
		st.content_margin_right = 22
		st.shadow_size = 4
		st.shadow_offset = Vector2(0, 3)
		for k in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(k, st)
		b.add_theme_color_override("font_color", Color.WHITE if on else UI.NAVY)
		b.add_theme_color_override("font_hover_color", Color.WHITE if on else UI.NAVY)
		if on:
			_reveal_tab(b)
	for c in _grid.get_children() + _plus_grid.get_children():
		c.queue_free()
	_plus_box.visible = not owned and t != "gems"
	_plus_grid.columns = 4 if t == "emote" else 3
	if owned:
		_fill_owned(t)
		return
	if t == "emote":
		_grid.columns = 4
		for e in Pixel.EMOTES:
			var tile := PanelContainer.new()
			var cs := UI.box(Color("f6efe2"), 22, 4, Color("e2d6c0"))
			cs.set_content_margin_all(14)
			tile.add_theme_stylebox_override("panel", cs)
			tile.add_child(Pixel.rect(Pixel.emote(e), 92))
			(_plus_grid if e == Pixel.PLUS_EMOTE else _grid).add_child(tile)
		_select("emote")
		return
	_grid.columns = 3
	if t == "gems":
		_grid.add_child(_store_card("plus", "EmuLabs Plus", "Reklamsız + hediyeler", "star", UI.ORANGE, "SENİN" if Profile.member else "İNCELE"))
		_grid.add_child(_store_card("free", Tr.t("%d elmas") % Ads.FREE_GEMS, "Reklam izle", "gem", UI.GREEN, Tr.t("Bugün %d hak") % Ads.free_left()))
		for id in Iap.GEMS:
			_grid.add_child(_store_card(id, Tr.t("%d elmas") % Iap.GEMS[id], "Elmas paketi", "gem", UI.SKY, Iap.price(id), Iap.gem_bonus(id)))
		_select("plus")
		return
	if t == "look":
		for i in Plush.LOOKS.size():
			if Plush.LOOKS[i].get("locked", false):
				(_plus_grid if Plush.LOOKS[i].get("plus", false) else _grid).add_child(_look_card(i))
		_select("look:%d" % _first_locked())
		return
	var items := Shop.of_slot(t).filter(func(x): return not x.has("league") or Profile.owns(x.id))
	if t == "watch":
		items.sort_custom(func(a, b): return a.price > b.price)
	for it in items:
		(_plus_grid if it.get("plus", false) else _grid).add_child(_item_card(it))
	_select(items[0].id)


## Envanter: satın alınanlar ve açık karakterler. Üstünde olan önce seçili gelir.
func _fill_owned(t: String) -> void:
	_grid.columns = 3
	var first := ""
	var worn := ""
	for slot in Shop.SLOTS:
		if t != "all" and t != slot:
			continue
		for it in Shop.of_slot(slot).filter(func(x): return Profile.owns(x.id)):
			_grid.add_child(_item_card(it))
			if first == "":
				first = it.id
			if worn == "" and Profile.outfit.get(slot, "") == it.id:
				worn = it.id
	if t in ["all", "emote"] and Profile.emote_pack:
		_grid.add_child(_store_card("emote", "Piksel Emote Paketi", "Emote", "star", UI.ORANGE, "SENİN"))
		if first == "":
			first = "emote"
	if t in ["all", "look"]:
		for i in Plush.LOOKS.size():
			if Profile.look_unlocked(i):
				_grid.add_child(_look_card(i))
				if first == "":
					first = "look:%d" % Profile.look_index
	_select(worn if worn != "" else first)


func _first_locked() -> int:
	for i in Plush.LOOKS.size():
		if Plush.LOOKS[i].get("locked", false):
			return i
	return 0


func _card_shell(brand_name: String, city: String, col: Color, accent: Color, sel: bool) -> Array:
	var b := Button.new()
	b.mouse_filter = Control.MOUSE_FILTER_PASS   # parmakla kaydırma kartın üstünden de çalışsın
	b.custom_minimum_size = CARD
	var st := UI.box(Color("fffdf8"), 22, 4, Color("e6dcc8"))
	st.set_border_width_all(2)
	st.border_color = UI.ORANGE if sel else Color("ece3d2")
	for k in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(k, st)
	b.set_meta("brand_col", col)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 10
	v.offset_right = -10
	v.offset_top = 8
	v.offset_bottom = -14   # alt dudak + boşluk
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", -1)
	b.add_child(v)
	var bl := UI.label(brand_name if city == "" else "%s  ·  %s" % [brand_name, city.to_upper()], 12, col.lerp(Color("8a8070"), 0.3), false)
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bl.clip_text = true
	v.add_child(bl)
	return [b, v]


## Ürün kartı: marka · büyük ikon · ad · nadirlik · fiyat
func _item_card(it: Dictionary) -> Button:
	var br: Dictionary = Shop.BRANDS[it.brand]
	var r := _card_shell(br.name, br.city, br.color, br.accent, _sel_id == it.id)
	var b: Button = r[0]
	var v: VBoxContainer = r[1]
	var rar := Shop.PLUS_TAG if it.get("plus", false) else (Shop.LEAGUE_TAG if it.has("league") else Shop.rarity(int(it.price)))
	var icon := _ItemIcon.new()
	icon.item = it
	icon.halo = Color(rar.color, 0.14)
	icon.custom_minimum_size = Vector2(0, 86)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(icon)
	var nl := UI.label(it.name, 20, UI.NAVY, false)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.clip_text = true
	nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(nl)
	var rl := UI.label(rar.name, 16, rar.color, false)
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(rl)
	b.set_meta("rarity", rar.color)
	v.add_child(_price_row(-1 if it.get("plus", false) else int(it.price), Profile.owns(it.id), Profile.outfit.get(it.slot, "") == it.id, "ÜSTÜNDE", "" if Profile.owned.has(it.id) else it.id))
	_try_mark(b, it.id, Profile.owns(it.id))
	b.set_meta("id", it.id)
	var iid: String = it.id
	b.pressed.connect(func(): _select(iid))
	return b


## Elmas sekmesinin kartı: üyelik, bedava elmas ya da gerçek parayla paket.
func _store_card(id: String, title: String, sub: String, icon: String, col: Color, foot: String, bonus := 0) -> Button:
	var r := _card_shell(sub, "", col, Color.WHITE, _sel_id == id)
	var b: Button = r[0]
	var v: VBoxContainer = r[1]
	var ic := Icons.View.new(icon, 92, col)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	for l in [UI.label(title, 22, UI.NAVY, false), UI.label(foot, 20, col.darkened(0.2), false)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	if bonus > 0:
		var p := PanelContainer.new()
		var st := UI.box(UI.ORANGE, 14, 0)
		st.set_content_margin_all(3)
		st.content_margin_left = 10
		st.content_margin_right = 10
		p.add_theme_stylebox_override("panel", st)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		p.offset_right = -8
		p.offset_top = 26
		p.add_child(UI.label(Tr.t("+%%%d") % bonus, 18, Color.WHITE, false))
		p.set_meta("bonus", bonus)
		b.add_child(p)
	b.set_meta("rarity", col)
	b.set_meta("id", id)
	b.pressed.connect(func(): _select(id))
	return b


func _look_card(i: int) -> Button:
	var l: Dictionary = Plush.LOOKS[i]
	var r := _card_shell("KARAKTER" if owned else "YENİ KARAKTER", "", UI.PINK, Color.WHITE, _sel_id == "look:%d" % i)
	var b: Button = r[0]
	var v: VBoxContainer = r[1]
	var face := _LookIcon.new()
	face.col = l.color
	face.custom_minimum_size = Vector2(0, 86)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(face)
	var nl := UI.label(l.name, 21, UI.NAVY, false)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nl)
	var key: String = "look:" + l.name
	v.add_child(_price_row(-1 if l.get("plus", false) else Shop.LOOK_PRICE, Profile.look_unlocked(i), Profile.look_index == i, "SEÇİLİ", "" if Profile.owned_looks.has(l.name) else key))
	_try_mark(b, key, Profile.look_unlocked(i))
	b.set_meta("id", "look:%d" % i)
	b.pressed.connect(func(): _select("look:%d" % i))
	return b


func _price_row(price: int, have: bool, worn: bool, worn_text := "ÜSTÜNDE", key := "") -> Control:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var left := Profile.trial_left(key) if key != "" else 0.0
	if have and left > 0.0:   # reklamla açıldı: kalan süre
		h.add_child(UI.label(Tr.t("%d saat kaldı") % int(ceil(left / 3600.0)), 18, UI.PINK.darkened(0.15), false))
		return h
	if have:
		h.add_child(UI.label(worn_text if worn else "SENİN", 18, UI.GREEN.darkened(0.15) if worn else UI.SKY.darkened(0.1), false))
		return h
	if price < 0:   # elmasla satılmaz, üyelikle gelir
		h.add_child(Icons.View.new("star", 30, UI.ORANGE))
		h.add_child(UI.label("PLUS", 22, UI.ORANGE.darkened(0.15), false))
		return h
	h.add_child(Icons.View.new("gem", 30, UI.SKY))
	h.add_child(UI.label(str(price), 22, UI.NAVY, false))
	return h


## Reklamla denenebilen kartın köşesindeki küçük oynat işareti.
func _try_mark(b: Button, key: String, have: bool) -> void:
	if have or not key in Shop.TRY:
		return
	var m := _TryMark.new()
	m.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	m.offset_left = -46
	m.offset_top = 30
	m.offset_right = -12
	m.offset_bottom = 64
	b.add_child(m)


## Seçili ürünün deneme anahtarı: ürün kimliği ya da "look:<ad>".
func _key() -> String:
	if _sel_id.begins_with("look:"):
		return "look:" + String(Plush.LOOKS[int(_sel_id.substr(5))].name)
	return _sel_id


func _bought_already() -> bool:
	var key := _key()
	return Profile.owned_looks.has(key.substr(5)) if key.begins_with("look:") else Profile.owned.has(key)


## İkinci düğme: denenmemişse reklamla 24 saat aç, denerken kalıcı satın al.
func _refresh_try() -> void:
	var key := _key()
	if tab == "gems" or not key in Shop.TRY or _bought_already():
		_try_b.visible = false
		return
	var lab: Label = _try_b.get_meta("title")
	var on := Profile.trial_left(key) > 0.0
	_try_b.visible = on or Ads.reward_ready()
	var cost: int = Shop.LOOK_PRICE if key.begins_with("look:") else int(Shop.item(key).price)
	lab.text = Tr.t("KALICI AL  ·  %d") % cost if on else "REKLAM İZLE  ·  24 SAAT"
	(lab.get_parent().get_parent().get_child(0) as Control).visible = not on


func _on_try() -> void:
	var key := _key()
	if Profile.trial_left(key) > 0.0:
		_purchase()
		return
	_try_b.disabled = true
	Ads.reward(func(won: bool):
		var got := won and Profile.start_trial(key)
		if got:
			if key.begins_with("look:"):
				for i in Plush.LOOKS.size():
					if Plush.LOOKS[i].name == key.substr(5):
						Profile.look_index = i
			else:
				Profile.outfit[Shop.item(key).slot] = key
			Profile.save()
		if not is_instance_valid(self) or not is_inside_tree():
			return
		_try_b.disabled = false
		if not got:
			return
		look_index = Profile.look_index
		Sfx.play("coin")
		UI.toast(_host_ui(), "24 saat boyunca senin!")
		var keep := _sel_id
		_set_tab(tab)
		_select(keep)
		changed.emit())


func _select(id: String) -> void:
	_sel_id = id
	for c in _grid.get_children() + _plus_grid.get_children():
		if c.has_meta("id"):
			var st: StyleBoxFlat = (c as Button).get_theme_stylebox("normal").duplicate()
			var rc: Color = c.get_meta("rarity", Color("e8dcc6"))
			var on: bool = c.get_meta("id") == id
			st.border_color = rc if on else Color("ece3d2")
			st.set_border_width_all(3 if on else 2)
			st.shadow_color = Color(rc, 0.3) if on else Color(0, 0, 0, 0.07)
			st.shadow_size = 12 if on else 4
			for k in ["normal", "hover", "pressed", "focus"]:
				c.add_theme_stylebox_override(k, st)
	var it := Shop.item(id)
	_detail.visible = not it.is_empty() and it.slot == "watch"
	if _detail.visible:
		_detail.item = it
		_detail.queue_redraw()
	_rebuild_plush()
	_refresh_action()


func _refresh_action() -> void:
	_refresh_try()
	var col := UI.GREEN
	var txt := ""
	_action.disabled = false
	if _sel_id == "":   # envanterde bu türden ürün yok
		_brand_l.text = ""
		_info.text = "Burada henüz ürünün yok. Mağazadan alabilirsin."
		txt = "MAĞAZAYA GİT"
	elif tab == "gems":
		_brand_l.text = ""
		if _sel_id == "plus":
			_info.text = "Reklamsız oyna, her gün elmas al, 8 canla başla."
			txt = "İNCELE"
			col = UI.ORANGE
		elif _sel_id == "free":
			_info.text = Tr.t("Günde %d kez %d elmas.") % [Ads.FREE_PER_DAY, Ads.FREE_GEMS]
			txt = "İZLE VE AL"
			_action.disabled = not Ads.free_open()
			if Ads.free_left() > 0 and not Ads.reward_ready():
				_info.text = "Şu an hazır reklam yok, biraz sonra tekrar dene."
		else:
			if Iap.gem_bonus(_sel_id) > 0:
				_brand_l.text = Tr.t("Aynı paraya %%%d fazla elmas") % Iap.gem_bonus(_sel_id)
			_info.text = "Elmaslar yalnız bu cihazda durur, uygulamayı silersen geri gelmez."
			var ready := Iap.available() and Iap.inst.prices.has(_sel_id)
			txt = "BEKLE..." if ready and Iap.inst.busy else Iap.price(_sel_id)
			_action.disabled = not ready or Iap.inst.busy
			if not Iap.available():
				_info.text = "Satın alma yalnız iPhone ve iPad'de, App Store üzerinden çalışır."
	elif _sel_id == "emote":
		_brand_l.text = "Piksel Emote Paketi"
		_info.text = "Maçta bas, karakterinin başında patlasın!"
		if Profile.emote_pack:
			txt = "SAHİPSİN"
			_action.disabled = true
		else:
			txt = Tr.t("AL  ·  %d") % Profile.EMOTE_PACK_PRICE
	elif _sel_id.begins_with("look:"):
		var i := int(_sel_id.substr(5))
		_brand_l.text = Plush.LOOKS[i].name
		_info.text = "Bu karakterle oynarsın." if Profile.look_unlocked(i) else "Yeni karakter. Aldıktan sonra ana menüden seçebilirsin."
		if Profile.look_unlocked(i) and Profile.look_index == i:
			txt = "SEÇİLİ"
			_action.disabled = true
		elif Profile.look_unlocked(i):
			txt = "SEÇ"
			col = UI.SKY
		elif Plush.LOOKS[i].get("plus", false):
			_info.text = "Bu parça yalnız EmuLabs Plus üyelerinin."
			txt = "PLUS'I İNCELE"
			col = UI.ORANGE
		else:
			txt = Tr.t("AL  ·  %d") % Shop.LOOK_PRICE
	else:
		var it := Shop.item(_sel_id)
		var br: Dictionary = Shop.BRANDS[it.brand]
		_brand_l.text = "%s · %s" % [br.name, br.city]
		_info.text = Tr.t("%s. Karakterin oyunda da giyer.") % Tr.t(it.name)
		if Profile.owns(_sel_id):
			var worn: bool = Profile.outfit.get(it.slot, "") == _sel_id
			txt = "ÇIKAR" if worn else "GİY"
			col = UI.PINK if worn else UI.SKY
		elif it.get("plus", false):
			_info.text = "Bu parça yalnız EmuLabs Plus üyelerinin."
			txt = "PLUS'I İNCELE"
			col = UI.ORANGE
		else:
			txt = Tr.t("AL  ·  %d") % int(it.price)
	_action.add_theme_stylebox_override("normal", UI.box(col))
	_action.add_theme_stylebox_override("hover", UI.box(col.lightened(0.06)))
	var lab: Label = _action.get_meta("title")
	lab.text = txt
	# Elmas simgesi yalnız elmasla alınanlarda
	var buys := tab != "gems" and txt.contains("·")
	(lab.get_parent().get_parent().get_child(0) as Control).visible = buys
	lab.label_settings.outline_color = col.darkened(0.35)


## Pencerenin üstünde durduğu ekran: yazı ve kartlar buraya eklenir (pencerenin içine eklenince onu kaplıyordu).
func _host_ui() -> Control:
	return get_parent().get_meta("dim").get_parent()


func _store_action() -> void:
	if _sel_id == "plus":
		PlusUI.open(_host_ui())
	elif _sel_id == "free":
		_action.disabled = true
		Ads.reward(func(won: bool):
			var got := won and Ads.take_free()
			if not is_instance_valid(self) or not is_inside_tree():
				return
			if got:
				Sfx.play("coin")
				UI.toast(_host_ui(), Tr.t("+%d elmas kazandın!") % Ads.FREE_GEMS)
			_set_tab(tab)
			_select("free")
			changed.emit())
	else:
		Iap.inst.buy(_sel_id)


func _on_action() -> void:
	if _sel_id == "":
		shop_wanted.emit()
		return
	if tab == "gems":
		_store_action()
		return
	if Shop.item(_sel_id).get("plus", false) and not Profile.owns(_sel_id):
		PlusUI.open(_host_ui())
		return
	if _sel_id.begins_with("look:"):
		var pi := int(_sel_id.substr(5))
		if Plush.LOOKS[pi].get("plus", false) and not Profile.look_unlocked(pi):
			PlusUI.open(_host_ui())
			return
	if _sel_id.begins_with("look:") and Profile.look_unlocked(int(_sel_id.substr(5))):
		var i := int(_sel_id.substr(5))
		Profile.look_index = i
		look_index = i
		Profile.save()
		Sfx.play("coin")
		UI.toast(_host_ui(), Tr.t("%s seçildi!") % Plush.LOOKS[i].name)
	elif _sel_id != "emote" and not _sel_id.begins_with("look:") and Profile.owns(_sel_id):
		Profile.toggle_equip(_sel_id)
		Sfx.play("click")
	else:
		_purchase()
		return
	var keep := _sel_id
	_set_tab(tab)
	_select(keep)
	changed.emit()


## Elmasla kalıcı satın alma (denenen parçada da çalışır).
func _purchase() -> void:
	var ok := true
	var got := ""   # yeni alındı: ortada kart
	if _sel_id == "emote":
		ok = Profile.buy_emote_pack()
		got = "Emote paketi açıldı!"
	elif _sel_id.begins_with("look:"):
		var i := int(_sel_id.substr(5))
		ok = Profile.buy_look(i)
		got = Tr.t("%s artık senin!") % Plush.LOOKS[i].name
	else:
		ok = Profile.buy_item(_sel_id)
		got = Tr.t("%s artık üstünde!") % Tr.t(Shop.item(_sel_id).name)
	if not ok:
		var price := Profile.EMOTE_PACK_PRICE
		if _sel_id.begins_with("look:"):
			price = Shop.LOOK_PRICE
		elif _sel_id != "emote":
			price = int(Shop.item(_sel_id).price)
		UI.gem_short(_host_ui(), price, "OYNA VE KAZAN", "play", func(): play_wanted.emit(), "MAĞAZADA KAL", "", func(): changed.emit())
		Sfx.play("lose", -8.0)
		return
	Sfx.play("coin")
	UI.bought(_host_ui(), got)
	var keep := _sel_id
	_set_tab(tab)
	_select(keep)
	changed.emit()


## Pembe yuvarlak içinde oynat üçgeni.
class _TryMark extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_circle(size / 2.0, size.x / 2.0, UI.PINK, true, -1.0, true)
		Icons.draw(self, "play", size / 2.0, size.x * 0.62, Color.WHITE)


## Ürün ikonu: ItemArt çizimini karta ya da altın çerçeveli kadrana yerleştirir.
class _ItemIcon extends Control:
	var item: Dictionary
	var halo := Color(0, 0, 0, 0)   ## arkadaki yumuşak daire; ikon dışına çıkabilir
	var framed := false   ## altın çerçeveli büyük kadran

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	## Çizimin merkeze göre kapladığı alan (ItemArt'taki şekillerin ölçüsü).
	static func bounds(it: Dictionary) -> Rect2:
		var k := Shop.kind(it)
		match it.slot:
			"hat":
				match k:
					"tac": return Rect2(-53, -36, 106, 64)
					"beyzbol": return Rect2(-48, -32, 106, 56)
					"fotr": return Rect2(-59, -33, 118, 62)
					"kasket": return Rect2(-59, -30, 104, 59)
				return Rect2(-45, -44, 90, 71)
			"glasses": return Rect2(-59, -21, 118, 43)
			"necklace": return Rect2(-59, -28, 118, 68) if k != "inci" and k != "gerdanlik" else Rect2(-59, -27, 118, 52)
			"watch": return Rect2(-36, -46, 73, 92)
		return Rect2(-52, -60, 106, 88) if k == "bot" else Rect2(-53, -26, 109, 53)

	## Ürün kartı: şekil alanı doldurur (en çok 0.95 kat).
	static func card_scale(it: Dictionary, area: Vector2) -> float:
		var b := bounds(it).size
		return minf(0.95, minf((area.x - 20.0) / b.x, (area.y - 4.0) / b.y))

	## Çerçeveli kadran: şekil dairenin içine tam sığar (köşeleri bile taşmaz).
	static func fit_scale(it: Dictionary, radius: float) -> float:
		return radius * 0.92 / (bounds(it).size.length() / 2.0)

	func _draw() -> void:
		var mid := size / 2.0
		var rad := minf(size.x, size.y) * 0.5
		if halo.a > 0.0:
			draw_circle(mid, rad, halo, true, -1.0, true)
		if framed:
			draw_circle(mid, rad, Color(1, 1, 1, 0.85), true, -1.0, true)
			draw_arc(mid, rad - 2, 0, TAU, 64, Color("e9c46a"), 3.0, true)
		var tex := ART.texture(item)
		if tex == null:
			return
		var fit := fit_scale(item, rad) if framed else card_scale(item, size)
		var full := Vector2.ONE * ART.SPAN * fit
		draw_texture_rect(tex, Rect2(mid - bounds(item).get_center() * fit - full / 2.0, full), false)


## Karakter ikonu: renkli yuvarlak yüz + düğme gözler.
class _LookIcon extends Control:
	var col := Color.WHITE

	func _draw() -> void:
		var c := size / 2.0
		draw_circle(c, 38, col, true, -1.0, true)
		draw_arc(c, 38, 0, TAU, 64, col.darkened(0.3), 3.0, true)
		for s in [-1.0, 1.0]:
			draw_circle(c + Vector2(s * 13, -4), 7, Color.WHITE, true, -1.0, true)
			draw_circle(c + Vector2(s * 13, -3), 4, Color(0.12, 0.1, 0.14), true, -1.0, true)
		draw_circle(c + Vector2(-22, 10), 5, Color(0.97, 0.55, 0.66, 0.8), true, -1.0, true)
		draw_circle(c + Vector2(22, 10), 5, Color(0.97, 0.55, 0.66, 0.8), true, -1.0, true)
