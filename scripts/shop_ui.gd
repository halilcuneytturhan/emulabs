extends HBoxContainer
## MAĞAZA İÇERİĞİ: solda karakterin canlı 3D önizlemesi (dene-gör),
## sağda sekmeler (Karakter, Şapka, Gözlük, Kolye, Saat, Ayakkabı, Emote)
## ve marka kartları. Seçili ürün önizlemede karakterin üstünde görünür.

signal changed   ## elmas/kıyafet değişti (menü yenilensin)

var look_index := 0
var tab := "hat"

var _vp: SubViewport
var _detail: _ItemIcon
var _pivot: Node3D
var _grid: GridContainer
var _tabs: HBoxContainer
var _action: Button
var _info: Label
var _brand_l: Label
var _sel_id := ""         ## seçili ürün id (karakter sekmesinde "look:<i>")
var _t := 0.0
var _host: Control


func _ready() -> void:
	add_theme_constant_override("separation", 22)
	# Sol: önizleme
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	add_child(left)
	var pv := PanelContainer.new()
	var ps := UI.box(Color("f3ead8"), 30, 0, Color("e2d6c0"))
	ps.set_border_width_all(3)
	ps.set_content_margin_all(0)
	pv.add_theme_stylebox_override("panel", ps)
	left.add_child(pv)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(340, 400)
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
	# Sağ: sekmeler + ızgara + işlem
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 14)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(right)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 8)
	right.add_child(_tabs)
	var tabs := [["look", "Karakter"], ["hat", "Şapka"], ["glasses", "Gözlük"], ["necklace", "Kolye"],
			["watch", "Saat"], ["shoes", "Ayakkabı"], ["emote", "Emote"]]
	if Iap.available():
		tabs.push_front(["gems", "Elmas"])
	for t in tabs:
		var b := Button.new()
		b.text = t[1]
		b.add_theme_font_override("font", UI.font_bold())
		b.add_theme_font_size_override("font_size", 20)
		b.custom_minimum_size = Vector2(0, 46)
		b.set_meta("tab", t[0])
		var tid: String = t[0]
		b.pressed.connect(func(): _set_tab(tid))
		_tabs.add_child(b)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(640, 330)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 12
	right.add_child(sc)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	var cc := CenterContainer.new()
	cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cc.use_top_left = false
	sc.add_child(cc)
	cc.add_child(_grid)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 14)
	right.add_child(bottom)
	_info = UI.label("", 20, UI.NAVY.lerp(UI.KNIT, 0.35), false)
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bottom.add_child(_info)
	_action = UI.button("AL", UI.GREEN, Color.WHITE, "", "gem", 28)
	_action.custom_minimum_size = Vector2(285, 74)
	_action.pressed.connect(_on_action)
	bottom.add_child(_action)
	_set_tab(tab)
	if Iap.available():
		Iap.inst.changed.connect(_on_store_changed)
		Iap.inst.refresh()


## Fiyatlar geldi, üyelik değişti ya da elmas eklendi.
func _on_store_changed() -> void:
	if tab == "gems":
		var keep := _sel_id
		_set_tab(tab)
		_select(keep)
	changed.emit()


func _process(delta: float) -> void:
	_t += delta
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


func _set_tab(t: String) -> void:
	tab = t
	_sel_id = ""
	for b in _tabs.get_children():
		var on: bool = b.get_meta("tab") == t
		var st := UI.box(UI.NAVY if on else Color("efe6d6"), 22, 0)
		st.content_margin_left = 12
		st.content_margin_right = 12
		for k in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(k, st)
		b.add_theme_color_override("font_color", Color.WHITE if on else UI.NAVY)
		b.add_theme_color_override("font_hover_color", Color.WHITE if on else UI.NAVY)
	for c in _grid.get_children():
		c.queue_free()
	if t == "emote":
		_grid.columns = 4
		for e in Pixel.EMOTES:
			var tile := PanelContainer.new()
			var cs := UI.box(Color("f6efe2"), 22, 4, Color("e2d6c0"))
			cs.set_content_margin_all(14)
			tile.add_theme_stylebox_override("panel", cs)
			tile.add_child(Pixel.rect(Pixel.emote(e), 92))
			_grid.add_child(tile)
		_select("emote")
		return
	_grid.columns = 3
	if t == "gems":
		_grid.add_child(_store_card("plus", "EmuLabs Plus", "Reklamsız oyna", "star", UI.ORANGE, "SENİN" if Profile.plus else "İNCELE"))
		_grid.add_child(_store_card("free", Tr.t("%d elmas") % Ads.FREE_GEMS, "Plus hediyen" if Profile.plus else "Reklam izle", "gem", UI.GREEN, Tr.t("Bugün %d hak") % Ads.free_left()))
		for id in Iap.GEMS:
			_grid.add_child(_store_card(id, Tr.t("%d elmas") % Iap.GEMS[id], "Elmas paketi", "gem", UI.SKY, Iap.inst.prices.get(id, "...")))
		_select("plus")
		return
	if t == "look":
		for i in Plush.LOOKS.size():
			if Plush.LOOKS[i].get("locked", false):
				_grid.add_child(_look_card(i))
		_select("look:%d" % _first_locked())
		return
	var items := Shop.of_slot(t)
	if t == "watch":
		items.sort_custom(func(a, b): return a.price > b.price)
	for it in items:
		_grid.add_child(_item_card(it))
	_select(items[0].id)


func _first_locked() -> int:
	for i in Plush.LOOKS.size():
		if Plush.LOOKS[i].get("locked", false):
			return i
	return 0


func _card_shell(brand_name: String, city: String, col: Color, accent: Color, sel: bool) -> Array:
	var b := Button.new()
	b.mouse_filter = Control.MOUSE_FILTER_PASS   # parmakla kaydırma kartın üstünden de çalışsın
	b.custom_minimum_size = Vector2(196, 234)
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
	v.offset_top = 10
	v.offset_bottom = -16   # alt dudak + boşluk
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 1)
	b.add_child(v)
	var bl := UI.label(brand_name if city == "" else "%s  ·  %s" % [brand_name, city.to_upper()], 11, col.lerp(Color("8a8070"), 0.3), false)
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
	var rar := Shop.rarity(int(it.price))
	var icon := _ItemIcon.new()
	icon.item = it
	icon.halo = Color(rar.color, 0.14)
	icon.custom_minimum_size = Vector2(0, 92)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(icon)
	var nl := UI.label(it.name, 17, UI.NAVY, false)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.clip_text = true
	nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(nl)
	var rl := UI.label(rar.name, 15, rar.color, false)
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(rl)
	b.set_meta("rarity", rar.color)
	v.add_child(_price_row(int(it.price), Profile.owns(it.id), Profile.outfit.get(it.slot, "") == it.id))
	b.set_meta("id", it.id)
	var iid: String = it.id
	b.pressed.connect(func(): _select(iid))
	return b


## Elmas sekmesinin kartı: üyelik, bedava elmas ya da gerçek parayla paket.
func _store_card(id: String, title: String, sub: String, icon: String, col: Color, foot: String) -> Button:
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
	b.set_meta("rarity", col)
	b.set_meta("id", id)
	b.pressed.connect(func(): _select(id))
	return b


func _look_card(i: int) -> Button:
	var l: Dictionary = Plush.LOOKS[i]
	var r := _card_shell("YENİ KARAKTER", "", UI.PINK, Color.WHITE, _sel_id == "look:%d" % i)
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
	v.add_child(_price_row(Shop.LOOK_PRICE, Profile.look_unlocked(i), false))
	b.set_meta("id", "look:%d" % i)
	b.pressed.connect(func(): _select("look:%d" % i))
	return b


func _price_row(price: int, owned: bool, worn: bool) -> Control:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if owned:
		h.add_child(UI.label("ÜSTÜNDE" if worn else "SENİN", 18, UI.GREEN, false))
		return h
	h.add_child(Icons.View.new("gem", 30, UI.SKY))
	h.add_child(UI.label(str(price), 22, UI.NAVY, false))
	return h


func _select(id: String) -> void:
	_sel_id = id
	for c in _grid.get_children():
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
	var col := UI.GREEN
	var txt := ""
	_action.disabled = false
	if tab == "gems":
		_brand_l.text = ""
		if _sel_id == "plus":
			_info.text = "Haftalık, aylık ya da yıllık üyelik. Reklamsız oyna."
			txt = "İNCELE"
			col = UI.ORANGE
		elif _sel_id == "free":
			_info.text = Tr.t("Günde %d kez %d elmas.") % [Ads.FREE_PER_DAY, Ads.FREE_GEMS]
			txt = "AL" if Profile.plus else "İZLE VE AL"
			_action.disabled = Ads.free_left() <= 0 or not Ads.reward_ready()
			if Ads.free_left() > 0 and not Ads.reward_ready():
				_info.text = "Şu an hazır reklam yok, biraz sonra tekrar dene."
		else:
			_info.text = "Elmaslar yalnız bu cihazda durur, uygulamayı silersen geri gelmez."
			txt = "BEKLE..." if Iap.inst.busy else Iap.inst.prices.get(_sel_id, "...")
			_action.disabled = Iap.inst.busy or not Iap.inst.prices.has(_sel_id)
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
		_info.text = "Yeni karakter. Aldıktan sonra ana menüden seçebilirsin."
		if Profile.look_unlocked(i):
			txt = "SEÇ"
			col = UI.SKY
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
		else:
			txt = Tr.t("AL  ·  %d") % int(it.price)
	_action.add_theme_stylebox_override("normal", UI.box(col))
	_action.add_theme_stylebox_override("hover", UI.box(col.lightened(0.06)))
	var lab: Label = _action.get_meta("title")
	lab.text = txt
	lab.label_settings.outline_color = col.darkened(0.35)


func _store_action() -> void:
	if _sel_id == "plus":
		PlusUI.open(get_parent().get_meta("dim").get_parent())
	elif _sel_id == "free":
		_action.disabled = true
		Ads.reward(func(won: bool):
			var got := won and Ads.take_free()
			if not is_instance_valid(self) or not is_inside_tree():
				return
			if got:
				Sfx.play("coin")
				UI.toast(get_parent().get_parent(), Tr.t("+%d elmas kazandın!") % Ads.FREE_GEMS)
			_set_tab(tab)
			_select("free")
			changed.emit())
	else:
		Iap.inst.buy(_sel_id)


func _on_action() -> void:
	if tab == "gems":
		_store_action()
		return
	var ok := true
	var msg := ""
	if _sel_id == "emote":
		ok = Profile.buy_emote_pack()
		msg = "Emote paketi açıldı!"
	elif _sel_id.begins_with("look:"):
		var i := int(_sel_id.substr(5))
		if Profile.look_unlocked(i):
			Profile.look_index = i
			Profile.save()
			msg = Tr.t("%s seçildi!") % Plush.LOOKS[i].name
		else:
			ok = Profile.buy_look(i)
			msg = Tr.t("%s artık senin!") % Plush.LOOKS[i].name
	else:
		if Profile.owns(_sel_id):
			Profile.toggle_equip(_sel_id)
			Sfx.play("click")
		else:
			ok = Profile.buy_item(_sel_id)
			msg = "Satın alındı ve giyildi!"
	if not ok:
		UI.toast(get_parent().get_parent(), "Yeterli elmas yok. Oyun kazanarak elmas topla!")
		Sfx.play("lose", -8.0)
		return
	if msg != "":
		Sfx.play("coin")
		UI.toast(get_parent().get_parent(), msg)
	var keep := _sel_id
	_set_tab(tab)
	_select(keep)
	changed.emit()


## Ürün ikonu: kategoriye göre çizilen vektör şekil.
class _ItemIcon extends Control:
	var item: Dictionary
	var halo := Color(0, 0, 0, 0)   ## arkadaki yumuşak daire; ikon dışına çıkabilir
	var framed := false   ## altın çerçeveli büyük kadran

	## Çizimin merkeze göre kapladığı alan (aşağıdaki şekillerle aynı ölçüler).
	static func bounds(it: Dictionary) -> Rect2:
		var k := Shop.kind(it)
		match it.slot:
			"hat":
				match k:
					"tac": return Rect2(-48, -32, 96, 56)
					"beyzbol": return Rect2(-44, -24, 100, 44)
					"fotr": return Rect2(-58, -30, 116, 56)
					"kasket": return Rect2(-60, -26, 104, 54)
				return Rect2(-44, -42, 88, 68)
			"glasses": return Rect2(-52, -22, 104, 44)
			"necklace": return Rect2(-56, -24, 112, 60) if k != "inci" and k != "gerdanlik" else Rect2(-56, -24, 112, 48)
			"watch": return Rect2(-38, -44, 76, 88)
		return Rect2(-52, -60, 106, 86) if k == "bot" else Rect2(-52, -25, 106, 51)

	## Ürün kartı: şekil alanı doldurur (en çok 0.95 kat).
	static func card_scale(it: Dictionary, area: Vector2) -> float:
		var b := bounds(it).size
		return minf(0.95, minf((area.x - 20.0) / b.x, (area.y - 4.0) / b.y))

	## Çerçeveli kadran: şekil dairenin içine tam sığar (köşeleri bile taşmaz).
	static func fit_scale(it: Dictionary, radius: float) -> float:
		return radius * 0.92 / (bounds(it).size.length() / 2.0)

	## Yarım daire kubbe (şapka tepesi).
	func _dome(c: Vector2, r: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in 25:
			var a := PI + PI * i / 24.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, col)

	func _draw() -> void:
		var mid := size / 2.0
		var rad := minf(size.x, size.y) * 0.5
		if halo.a > 0.0:
			draw_circle(mid, rad, halo)
		if framed:
			draw_circle(mid, rad, Color(1, 1, 1, 0.85))
			draw_arc(mid, rad - 2, 0, TAU, 48, Color("e9c46a"), 3.0, true)
		var fit := fit_scale(item, rad) if framed else card_scale(item, size)
		draw_set_transform(mid - bounds(item).get_center() * fit, 0.0, Vector2(fit, fit))
		var c := Vector2.ZERO
		var c1: Color = item.c1
		var c2: Color = item.c2
		var dk := c1.darkened(0.35)
		match item.slot:
			"hat":
				if Shop.kind(item) == "tac":
					draw_colored_polygon(PackedVector2Array([c + Vector2(-44, 24), c + Vector2(44, 24), c + Vector2(48, -24), c + Vector2(24, 0), c + Vector2(0, -32), c + Vector2(-24, 0), c + Vector2(-48, -24)]), c1)
					draw_circle(c + Vector2(0, 12), 7, c2)
				elif Shop.kind(item) == "beyzbol":
					_dome(c + Vector2(-6, 14), 38, c1)
					draw_rect(Rect2(c + Vector2(-6, 10), Vector2(62, 10)), dk)
					draw_circle(c + Vector2(-6, -8), 10, c2)
				elif Shop.kind(item) == "fotr":
					draw_rect(Rect2(c + Vector2(-58, 14), Vector2(116, 12)), c1)
					draw_colored_polygon(PackedVector2Array([c + Vector2(-34, 16), c + Vector2(34, 16), c + Vector2(28, -30), c + Vector2(-28, -30)]), c1)
					draw_rect(Rect2(c + Vector2(-33, 2), Vector2(66, 10)), c2)
				else:
					_dome(c + Vector2(0, 14), 40, c1)
					draw_rect(Rect2(c + Vector2(-44, 12), Vector2(88, 14)), dk)
					if Shop.kind(item) == "kasket":
						draw_rect(Rect2(c + Vector2(-60, 20), Vector2(52, 8)), dk)
					else:
						draw_circle(c + Vector2(0, -30), 12, c2)
			"glasses":
				for s in [-1.0, 1.0]:
					var p := c + Vector2(s * 28, 0)
					if Shop.kind(item) == "kalp":
						draw_circle(p + Vector2(-8, -6), 12, c1)
						draw_circle(p + Vector2(8, -6), 12, c1)
						draw_colored_polygon(PackedVector2Array([p + Vector2(-20, -2), p + Vector2(20, -2), p + Vector2(0, 20)]), c1)
					elif Shop.kind(item) == "kalin":
						draw_rect(Rect2(p - Vector2(24, 18), Vector2(48, 36)), c1)
						draw_rect(Rect2(p - Vector2(17, 11), Vector2(34, 22)), Color(c2, 0.7))
					else:
						draw_circle(p, 22, c1)
						draw_circle(p, 17, c2)
				draw_line(c + Vector2(-8, -4), c + Vector2(8, -4), c1, 5)
			"necklace":
				var pts := PackedVector2Array()
				for i in 25:
					var a := PI * i / 24.0
					pts.append(c + Vector2(cos(a) * 50, sin(a) * 30 - 18))
				if Shop.kind(item) == "inci":
					for p in pts:
						draw_circle(p, 5.5, c1)
						draw_arc(p, 5.5, 0, TAU, 12, Color(0, 0, 0, 0.15), 1.0)
				elif Shop.kind(item) == "gerdanlik":
					draw_polyline(pts, c1, 12.0, true)
					draw_circle(c + Vector2(0, 14), 9, c2)
				else:
					draw_polyline(pts, c1, 7.0, true)
					draw_circle(c + Vector2(0, 22), 14, c1)
					if Shop.kind(item) == "madalyon":
						draw_circle(c + Vector2(0, 22), 8, c2)
			"watch":
				draw_rect(Rect2(c + Vector2(-14, -42), Vector2(28, 84)), c1)
				var wk := Shop.kind(item)
				var c3: Color = item.get("c3", c2)
				var stc: Color = item.get("strap", Color(0, 0, 0, 0))
				if stc.a > 0.0:
					draw_rect(Rect2(c + Vector2(-16, -44), Vector2(32, 88)), stc)
				if wk == "yastik":
					draw_rect(Rect2(c - Vector2(34, 32), Vector2(68, 64)), c1.darkened(0.1))
					draw_rect(Rect2(c - Vector2(25, 23), Vector2(50, 46)), c2)
					for k in 6:
						draw_line(c + Vector2(-23, -18 + k * 7), c + Vector2(23, -18 + k * 7), c3, 2)
					if item.get("gems", false):
						for k in 8:
							var t := -26.0 + k * 7.4
							for p2 in [Vector2(t, -28), Vector2(t, 28), Vector2(-30, t), Vector2(30, t)]:
								draw_rect(Rect2(c + p2 - Vector2(2.5, 2), Vector2(5, 4)), Color("dff4ff"))
				elif wk == "krono" or wk == "pirlanta":
					draw_circle(c, 33, c1.darkened(0.1))
					draw_circle(c, 29, item.get("bezel", c1) if wk == "krono" else c1)
					if wk == "pirlanta":
						for k in 20:
							var a := TAU * k / 20.0
							draw_rect(Rect2(c + Vector2(cos(a), sin(a)) * 25 - Vector2(2.5, 2.5), Vector2(5, 5)), Color("dff4ff"))
							draw_rect(Rect2(c + Vector2(cos(a), sin(a)) * 25 - Vector2(2.5, 2.5), Vector2(5, 5)), Color("8fb8d8"), false, 1.0)
					draw_circle(c, 21, c2)
					if wk == "krono":
						for sd in [Vector2(-9, 0), Vector2(9, 0), Vector2(0, 9)]:
							draw_circle(c + sd, 5.5, c3)
						draw_rect(Rect2(c + Vector2(32, -16), Vector2(6, 7)), c1)
						draw_rect(Rect2(c + Vector2(32, 9), Vector2(6, 7)), c1)
				elif wk == "kare":
					draw_rect(Rect2(c - Vector2(28, 32), Vector2(56, 64)), c1.darkened(0.15))
					draw_rect(Rect2(c - Vector2(21, 25), Vector2(42, 50)), c2)
				else:
					draw_circle(c, 28, c1.darkened(0.15))
					if Shop.kind(item) == "dalgic":
						draw_circle(c, 26, c2.darkened(0.2))
						draw_circle(c, 19, c2.darkened(0.6))
					else:
						draw_circle(c, 22, c2)
						if wk == "gunluk":
							draw_rect(Rect2(c + Vector2(6, -4), Vector2(13, 8)), Color.WHITE)
				var hand := Color(0.1, 0.1, 0.12) if c2.get_luminance() > 0.45 else Color(0.95, 0.95, 0.92)
				draw_line(c, c + Vector2(0, -15), hand, 3)
				draw_line(c, c + Vector2(11, 0), hand, 3)
			"shoes":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-50, 16), c + Vector2(52, 16), c + Vector2(52, 2), c + Vector2(20, -6),
					c + Vector2(-6, -24), c + Vector2(-44, -24), c + Vector2(-50, -6)]), c1)
				draw_rect(Rect2(c + Vector2(-52, 14), Vector2(106, 12)), c2 if Shop.kind(item) != "loafer" else dk)
				if Shop.kind(item) == "altinspor":
					draw_line(c + Vector2(-30, -16), c + Vector2(-10, 4), c2, 4)
					draw_line(c + Vector2(-10, -16), c + Vector2(-30, 4), c2, 4)
				if Shop.kind(item) == "bot":
					draw_rect(Rect2(c + Vector2(-46, -56), Vector2(42, 40)), c1)
					draw_rect(Rect2(c + Vector2(-48, -60), Vector2(46, 10)), c2)
				if Shop.kind(item) == "loafer":
					draw_rect(Rect2(c + Vector2(4, -8), Vector2(18, 6)), c2)
				draw_polyline(PackedVector2Array([c + Vector2(-50, 16), c + Vector2(52, 16), c + Vector2(52, 2), c + Vector2(20, -6),
					c + Vector2(-6, -24), c + Vector2(-44, -24), c + Vector2(-50, -6), c + Vector2(-50, 16)]), dk, 2.0, true)


## Karakter ikonu: renkli yuvarlak yüz + düğme gözler.
class _LookIcon extends Control:
	var col := Color.WHITE

	func _draw() -> void:
		var c := size / 2.0
		draw_circle(c, 38, col)
		draw_arc(c, 38, 0, TAU, 32, col.darkened(0.3), 3.0, true)
		for s in [-1.0, 1.0]:
			draw_circle(c + Vector2(s * 13, -4), 7, Color.WHITE)
			draw_circle(c + Vector2(s * 13, -3), 4, Color(0.12, 0.1, 0.14))
		draw_circle(c + Vector2(-22, 10), 5, Color(0.97, 0.55, 0.66, 0.8))
		draw_circle(c + Vector2(22, 10), 5, Color(0.97, 0.55, 0.66, 0.8))
