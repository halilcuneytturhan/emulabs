class_name UI
extends RefCounted
## EMU Labs görsel dili: krem örgü zemin, logodaki yün renkleri (pembe, mavi,
## turuncu, yeşil, lacivert), yuvarlak Baloo 2 yazı, alt dudaklı tombul butonlar.

# Marka renkleri (logodan ölçüldü)
const NAVY := Color("322e4d")
const PINK := Color("f27bb0")
const SKY := Color("3a9be0")
const ORANGE := Color("ee7e32")
const GREEN := Color("34c474")
const KNIT := Color("e8e0cc")
const PAPER := Color("fffaf0")

# Eski adlar (oyun içi kodlar kullanıyor) marka renklerine bağlı
const DARK := NAVY
const BROWN := Color("4a4466")
const GOLD := Color("f7b733")
const MINT := GREEN
const PURPLE := Color("8b6cf0")
const CREAM := PAPER
const RED := Color("ef5a5a")
const BLUE := SKY
const BG_TOP := KNIT
const BG_BOTTOM := Color("d9ceb4")

static var _font: FontVariation
static var _font_bold: FontVariation
static var _knit: Texture2D


static func font() -> FontVariation:
	if _font == null:
		_font = _variation(600)
	return _font


static func font_bold() -> FontVariation:
	if _font_bold == null:
		_font_bold = _variation(700)
	return _font_bold


## Yazı tipi: Baloo 2 (SIL OFL). Başlıklar ExtraBold, metinler SemiBold.
static func _variation(weight: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = load("res://fonts/Baloo2-ExtraBold.ttf" if weight >= 700 else "res://fonts/Baloo2-SemiBold.ttf")
	# Baloo'nun satır yüksekliği geniş; arayüzde sıkılaştır
	f.spacing_top = -int(weight >= 700) * 2
	return f


static func knit_texture() -> Texture2D:
	if _knit == null:
		_knit = load("res://assets/knit.png")
	return _knit


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 28
	return t


## Yazı ayarı. outline=true: oyun sahnesi üstünde okunur beyaz + lacivert kontur.
static func ls(size: int, color := Color.WHITE, outline := true) -> LabelSettings:
	var s := LabelSettings.new()
	s.font = font_bold() if size >= 40 else font()
	s.font_size = size
	s.font_color = color
	if outline:
		s.outline_size = max(6, size / 5)
		s.outline_color = NAVY
		s.shadow_color = Color(0, 0, 0, 0.18)
		s.shadow_offset = Vector2(0, maxf(2.0, size / 18.0))
	return s


static func label(text: String, size: int, color := Color.WHITE, outline := true) -> Label:
	var l := Label.new()
	l.text = text
	l.label_settings = ls(size, color, outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Metin verilen genişliğe sığana kadar küçültülmüş yazı boyu.
static func fit_size(text: String, size: int, width: float) -> int:
	var f := font_bold() if size >= 40 else font()
	while size > 12 and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	return size


## Yuvarlak kutu; bottom = alt "dudak" kalınlığı (3B basılabilir his).
static func box(color: Color, radius := 28, bottom := 8, border_color := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.border_width_bottom = bottom
	s.border_color = color.darkened(0.22) if border_color.a == 0 else border_color
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 12
	s.content_margin_bottom = 12 + bottom
	s.shadow_color = Color(0.2, 0.15, 0.1, 0.16)
	s.shadow_size = 10
	s.shadow_offset = Vector2(0, 5)
	s.anti_aliasing = true
	return s


## Beyaz kart (menü panelleri).
static func card(radius := 38) -> StyleBoxFlat:
	var s := box(PAPER, radius, 6, Color("eadfcb"))
	s.set_border_width_all(2)
	s.border_width_bottom = 6
	s.content_margin_left = 30
	s.content_margin_right = 30
	s.content_margin_top = 24
	s.content_margin_bottom = 28
	s.shadow_size = 32
	s.shadow_color = Color(0.3, 0.2, 0.1, 0.16)
	s.shadow_offset = Vector2(0, 14)
	return s


const _PIXEL_TO_VECTOR := {"chest": "bag", "house": "home", "alien": "person", "coin": "star", "swords": "spear"}


static func icon_view(name: String, size: float, color: Color) -> Control:
	var n: String = _PIXEL_TO_VECTOR.get(name, name)
	return Icons.View.new(n, size, color)


## Butonun üst yarısına yumuşak parlama: tatlı, "ıslak" bir dolgunluk hissi verir.
static func _gloss(parent: Control, radius: int) -> void:
	var g := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(1, 1, 1, 0.2)
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = int(radius * 0.7)
	s.corner_radius_bottom_right = int(radius * 0.7)
	s.anti_aliasing = true
	g.add_theme_stylebox_override("panel", s)
	g.set_anchors_preset(Control.PRESET_TOP_WIDE)
	g.anchor_bottom = 0.5
	g.offset_left = radius * 0.4
	g.offset_right = -radius * 0.4
	g.offset_top = 4
	g.offset_bottom = 0
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(g)
	parent.move_child(g, 0)


## Canlı his: üstüne gelince hafif büyür, basınca yumuşakça çöker.
static func _juice(b: Control, hover := 1.04) -> void:
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	var to := func(s: float, t: float):
		if is_instance_valid(b):
			b.create_tween().tween_property(b, "scale", Vector2.ONE * s, t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	b.mouse_entered.connect(func(): to.call(hover, 0.12))
	b.mouse_exited.connect(func(): to.call(1.0, 0.12))
	b.button_down.connect(func(): to.call(0.95, 0.07))
	b.button_up.connect(func(): to.call(hover if b.is_hovered() else 1.0, 0.14))


## Tombul buton: başlık + isteğe bağlı alt yazı ve ikon. Basınca tık sesi.
static func button(title: String, color: Color, text_color := Color.WHITE, sub := "", icon_name := "",
		title_size := 40) -> Button:
	var b := Button.new()
	b.add_theme_stylebox_override("normal", box(color))
	b.add_theme_stylebox_override("hover", box(color.lightened(0.06)))
	var pressed := box(color.darkened(0.04), 28, 2)
	pressed.content_margin_top = 18
	pressed.shadow_size = 4
	b.add_theme_stylebox_override("pressed", pressed)
	var dis := box(color.lerp(Color(0.8, 0.78, 0.74), 0.6))
	b.add_theme_stylebox_override("disabled", dis)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_gloss(b, 28)
	_juice(b)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.offset_bottom = -8
	var light_text := text_color.get_luminance() > 0.6
	if icon_name != "":
		row.add_child(icon_view(icon_name, title_size * 1.15, text_color))
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", -6)
	var tl := label(title, title_size, text_color, false)
	if light_text:
		tl.label_settings.outline_size = maxi(4, title_size / 7)
		tl.label_settings.outline_color = color.darkened(0.35)
	col.add_child(tl)
	if sub != "":
		var sl := label(sub, maxi(20, int(title_size * 0.56)), text_color, false)
		sl.modulate.a = 0.92
		col.add_child(sl)
	row.add_child(col)
	b.add_child(row)
	b.set_meta("title", tl)
	b.pressed.connect(func():
		Sfx.play("click")
		Sfx.buzz(10))
	var f := font_bold() if title_size >= 40 else font()
	# Genişlik çevrilmiş metne göre (etiketler kendiliğinden çevrilir)
	title = Tr.t(title)
	sub = Tr.t(sub)
	var w := f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
	var h := f.get_height(title_size)
	if sub != "":
		w = max(w, font().get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(20, int(title_size * 0.56))).x)
		h += font().get_height(maxi(20, int(title_size * 0.56))) - 6
	if icon_name != "":
		w += title_size * 1.15 + 14
	b.custom_minimum_size = Vector2(w + 56, h + 30)
	return b


## Yuvarlak ikon butonu (kapat, ayar, ok...).
static func icon_button(icon_name: String, color: Color, icon_color := Color.WHITE, size := 72.0) -> Button:
	var b := Button.new()
	var r := int(size / 2)
	var n := box(color, r, 6)
	n.set_content_margin_all(0)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", n)
	var p := box(color.darkened(0.05), r, 2)
	p.set_content_margin_all(0)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.custom_minimum_size = Vector2(size, size + 6)
	_gloss(b, r)
	_juice(b, 1.08)
	var iv := icon_view(icon_name, size * 0.55, icon_color)
	iv.custom_minimum_size = Vector2.ZERO
	iv.set_anchors_preset(Control.PRESET_FULL_RECT)
	iv.offset_left = size * 0.22
	iv.offset_right = -size * 0.22
	iv.offset_top = size * 0.2
	iv.offset_bottom = -size * 0.2 - 6
	b.add_child(iv)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func():
		Sfx.play("click")
		Sfx.buzz(10))
	return b


## Hap gösterge: [ikon  metin]
static func pill(icon_name: String, text: String, _plus := true) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(PAPER, 40, 4, Color("e2d6c0"))
	s.set_border_width_all(2)
	s.border_width_bottom = 4
	s.content_margin_left = 20
	s.content_margin_right = 22
	s.content_margin_top = 5
	s.content_margin_bottom = 7
	s.shadow_size = 6
	p.add_theme_stylebox_override("panel", s)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	# İkon satır boyunca uzar ve ortasına çizilir: yazıyla aynı hizada durur
	row.add_child(Icons.View.new(icon_name, 44, SKY if icon_name == "gem" else ORANGE))
	var l := label(text, 32, NAVY, false)
	row.add_child(l)
	p.add_child(row)
	p.set_meta("label", l)
	return p


## Krem örgü zemin (logodaki doku), hafif sıcak gölgeli kenarlar.
static func background() -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := TextureRect.new()
	r.texture = knit_texture()
	r.stretch_mode = TextureRect.STRETCH_TILE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(r)
	# Sakinleştirici krem örtü: doku kalır ama yazıların arkasında gürültü yapmaz
	var wash := ColorRect.new()
	wash.color = Color(1.0, 0.975, 0.93, 0.42)
	wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(wash)
	# Kenar gölgesi
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(0.45, 0.35, 0.25, 0.28))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.45)
	gt.fill_to = Vector2(1.15, 1.15)
	var v := TextureRect.new()
	v.texture = gt
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	v.stretch_mode = TextureRect.STRETCH_SCALE
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(v)
	return root


## Çentik/ada için güvenli alan payları (tuval birimi): x=sol, y=üst, z=sağ, w=alt.
static var fake_notch := false   ## geliştirici: --notch ile iPhone payını taklit eder
static func safe_insets(vp: Viewport) -> Vector4:
	if not OS.has_feature("mobile"):
		return Vector4(100, 0, 100, 34) if fake_notch else Vector4.ZERO
	var win := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if win.x <= 0 or safe.size.x <= 0:
		return Vector4.ZERO
	var k := vp.get_visible_rect().size.x / float(win.x)
	var l := maxf(0.0, safe.position.x) * k
	var t := maxf(0.0, safe.position.y) * k
	var r := maxf(0.0, win.x - safe.end.x) * k
	var b := maxf(0.0, win.y - safe.end.y) * k
	return Vector4(minf(l, 140), minf(t, 80), minf(r, 140), minf(b, 60))


## Karartılmış arka plan + beyaz kart penceresi. İçeriği eklemek için
## dönen VBoxContainer'ı kullan; kapatmak için meta "dim".queue_free().
static func modal(parent: Control, title: String, accent := SKY) -> VBoxContainer:
	var dim := ColorRect.new()
	dim.color = Color(0.16, 0.12, 0.24, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(dim)
	dim.add_child(KeyboardLift.new(), false, Node.INTERNAL_MODE_BACK)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", card(40))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	dim.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	var bar := ColorRect.new()
	bar.color = accent
	bar.custom_minimum_size = Vector2(10, 44)
	head.add_child(bar)
	var tl := label(title, 44, NAVY, false)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(tl)
	var close := icon_button("close", Color("efe6d6"), NAVY, 64)
	close.pressed.connect(dim.queue_free)
	head.add_child(close)
	v.add_child(head)
	v.set_meta("dim", dim)
	panel.scale = Vector2.ONE * 0.9
	panel.modulate.a = 0.0
	var tw := panel.create_tween().set_parallel()
	tw.tween_property(panel, "modulate:a", 1.0, 0.15)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	panel.resized.connect(func(): panel.pivot_offset = panel.size / 2.0)
	return v


## Reklam izletip günlük bedava elması veren düğme; kazanınca pencereyi (dim) kapatır.
static func watch_button(parent: Control, dim: Control, earned: Callable) -> Button:
	var t := Tr.t("REKLAM İZLE  ·  +%d") % Ads.FREE_GEMS
	var b := button(t, GREEN, Color.WHITE, "", "play", 26)
	b.set_meta("watch", true)
	b.pressed.connect(func():
		b.disabled = true
		Ads.reward(func(won: bool):
			var got := won and Ads.take_free()
			if got and earned.is_valid():
				earned.call()
			if got and is_instance_valid(parent):
				Sfx.play("coin")
				toast(parent, Tr.t("+%d elmas kazandın!") % Ads.FREE_GEMS)
			if is_instance_valid(dim):
				dim.queue_free()))
	return b


## Telefonda klavye açılınca pencereyi yukarı kaydırır: yazılan alan hep klavyenin üstünde kalır.
class KeyboardLift extends Node:
	static var fake := 0.0   ## test: klavye boyu (tuval birimi)
	var _up := 0.0

	func _process(_d: float) -> void:
		var dim: Control = get_parent()
		var vs := dim.get_viewport_rect().size
		var kb := fake
		if kb <= 0.0 and OS.has_feature("mobile"):
			kb = DisplayServer.virtual_keyboard_get_height() * vs.y / maxf(1.0, DisplayServer.window_get_size().y)
		var e := dim.get_viewport().gui_get_focus_owner()
		var want := 0.0
		if kb > 0.0 and e is LineEdit and dim.is_ancestor_of(e):
			var r: Rect2 = e.get_global_rect()
			r.position.y += _up
			want = clampf(r.end.y + float(e.get_meta("below", 16.0)) - (vs.y - kb), 0.0, maxf(0.0, r.position.y - 10.0))
		if want != _up:
			_up = want
			dim.offset_top = -_up
			dim.offset_bottom = -_up


## "Elmas yetmiyor" penceresi: fiyat, eldeki elmas, kalan miktar ve ne yapılacağı.
## Dönen düğüm pencerenin perdesidir; silinince pencere kapanır.
static func gem_short(parent: Control, price: int, go_text: String, go_icon: String, go: Callable,
		back_text: String, warn := "", earned := Callable()) -> Control:
	var v := modal(parent, "Elmas yetmiyor", SKY)
	v.add_theme_constant_override("separation", 14)
	var dim: Control = v.get_meta("dim")
	var have := Profile.diamonds
	var soft := NAVY.lerp(KNIT, 0.35)
	var p := PanelContainer.new()
	var st := box(Color("f6efe2"), 26, 0, Color("e2d6c0"))
	st.set_border_width_all(2)
	st.set_content_margin_all(20)
	p.add_theme_stylebox_override("panel", st)
	v.add_child(p)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	p.add_child(row)
	row.add_child(Icons.View.new("gem", 92, SKY))
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	col.add_child(label(Tr.t("%d elmas daha lazım") % maxi(price - have, 0), 32, NAVY, false))
	var bar := ProgressBar.new()
	bar.max_value = price
	bar.value = have
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(440, 18)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for q in [["background", Color("e2d6c0")], ["fill", SKY]]:
		var b := StyleBoxFlat.new()
		b.bg_color = q[1]
		b.set_corner_radius_all(9)
		bar.add_theme_stylebox_override(q[0], b)
	col.add_child(bar)
	col.add_child(label(Tr.t("Sende %d  ·  Fiyatı %d") % [have, price], 22, soft, false))
	var m := MiniGames.MEDAL_REWARD
	var tip := label(Tr.t("Oyunlarda madalya kazandıkça elmas alırsın: altın %d, gümüş %d, bronz %d.") % [m[0], m[1], m[2]], 22, NAVY, false)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(590, 0)
	v.add_child(tip)
	# Reklamla elmas: hazırsa düğmesi, değilse yalnız bilgisi (earned yoksa canlı maçtayız, reklam açılmaz)
	if Ads.free_left() > 0:
		if earned.is_valid() and Ads.free_open():
			v.add_child(watch_button(parent, dim, earned))
		else:
			var ad := label(Tr.t("Ana sayfada reklam izleyerek de %d elmas kazanabilirsin.") % Ads.FREE_GEMS, 22, GREEN.darkened(0.3), false)
			ad.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ad.custom_minimum_size = Vector2(590, 0)
			v.add_child(ad)
	# Eksiği kapatan en küçük paket (canlı maçta yok: ödeme penceresi maçı böler)
	var pack := Iap.pack_for(price - have) if earned.is_valid() else ""
	if pack != "":
		v.add_child(_pack_button(dim, pack, earned))
	if warn != "":
		var w := label(warn, 20, soft, false)
		w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		w.custom_minimum_size = Vector2(590, 0)
		v.add_child(w)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 14)
	v.add_child(btns)
	var back := button(back_text, Color("efe6d6"), NAVY, "", "", 26)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(dim.queue_free)
	btns.add_child(back)
	var ok := button(go_text, GREEN, Color.WHITE, "", go_icon, 26)
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok.pressed.connect(go)
	btns.add_child(ok)
	return dim


## Elmas paketini pencereden çıkmadan aldırır; elmas gelince pencere kapanır.
static func _pack_button(dim: Control, id: String, earned: Callable) -> Button:
	var b := button(Tr.t("%d ELMAS AL  ·  %s") % [Iap.GEMS[id], Iap.price(id)], ORANGE, Color.WHITE, "", "gem", 26)
	b.set_meta("pack", id)
	var had := [Profile.diamonds]
	var on_change := func():
		b.disabled = Iap.inst.busy
		if not Iap.inst.busy and Profile.diamonds >= had[0] + int(Iap.GEMS[id]):
			earned.call()
			dim.queue_free()
	Iap.inst.changed.connect(on_change)
	dim.tree_exiting.connect(func(): Iap.inst.changed.disconnect(on_change))
	b.pressed.connect(func():
		had[0] = Profile.diamonds
		Iap.inst.buy(id))
	return b


## Satın alma bitince ekranın ortasında açılan küçük kart: yeşil onay, başlık, ne alındığı.
## Kendisi kapanır, dokunmayı engellemez.
static func bought(parent: Node, what: String, title := "Başarıyla satın alındı") -> Control:
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_meta("bought", true)
	var p := PanelContainer.new()
	var st := card(36)
	st.shadow_color = Color(0.2, 0.12, 0.1, 0.32)
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(p)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 6)
	v.custom_minimum_size = Vector2(300, 0)
	p.add_child(v)
	var tick := _Tick.new()
	tick.custom_minimum_size = Vector2(104, 104)
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tick.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(tick)
	for l in [label(title, 30, NAVY, false), label(what, 22, NAVY.lerp(KNIT, 0.35), false)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	parent.add_child(c)
	p.modulate.a = 0.0
	p.scale = Vector2.ONE * 0.85
	p.resized.connect(func(): p.pivot_offset = p.size / 2.0)
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.15)
	tw.parallel().tween_property(p, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(tick, "k", 1.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.2)
	tw.tween_property(p, "modulate:a", 0.0, 0.3)
	tw.tween_callback(c.queue_free)
	return c


## Çizilerek beliren onay işareti.
class _Tick extends Control:
	var k := 0.0:
		set(x):
			k = x
			queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		var r := size.x * 0.46
		draw_circle(c, r, Color(GREEN, 0.16), true, -1.0, true)
		draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * k, 64, GREEN, 6.0, true)
		var pts := [c + Vector2(-0.42, 0.04) * r, c + Vector2(-0.1, 0.36) * r, c + Vector2(0.46, -0.3) * r]
		var a := clampf(k / 0.4, 0.0, 1.0)
		var b := clampf((k - 0.4) / 0.6, 0.0, 1.0)
		if a > 0.0:
			var line := PackedVector2Array([pts[0], (pts[0] as Vector2).lerp(pts[1], a)])
			if b > 0.0:
				line.append((pts[1] as Vector2).lerp(pts[2], b))
			draw_polyline(line, GREEN, 9.0, true)
			for q in line:
				draw_circle(q, 4.5, GREEN, true, -1.0, true)


## Kaydırılan kutunun ucunda, devamı varken duran ok. Kutuyla aynı kaba eklenir, dokunmayı engellemez.
class MoreHint extends Control:
	var sc: ScrollContainer
	var side := false   ## yana kayan kutu
	var _t := 0.0

	func _init(p_sc: ScrollContainer, p_side := false) -> void:
		sc = p_sc
		side = p_side
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func more() -> bool:
		var bar: ScrollBar = sc.get_h_scroll_bar() if side else sc.get_v_scroll_bar()
		return bar.max_value - bar.page - bar.value > 12.0

	func _process(delta: float) -> void:
		_t += delta
		visible = more()   # görünmezken de çalışır
		queue_redraw()

	func _draw() -> void:
		var hop := sin(_t * 4.0) * 3.0
		var r := 22.0 if side else 17.0
		# Aşağı ok sağ alt köşede: kartın ortasındaki fiyatı kapatmaz
		var c := Vector2(size.x - r - 2.0 + hop, size.y / 2.0) if side else Vector2(size.x - r - 4.0, size.y - r - 6.0 + hop)
		draw_circle(c + Vector2(0, 3), r, Color(0, 0, 0, 0.18), true, -1.0, true)
		draw_circle(c, r, Color(NAVY, 0.92), true, -1.0, true)
		Icons.draw(self, "right" if side else "down", c, r * 1.1, Color.WHITE)


## Yana kayan şeridin kenarlarını zemine yumuşakça karıştırır: yarım kalan parça kesik durmaz.
class EdgeFade extends Control:
	const WIDE := 46.0
	var sc: ScrollContainer
	var tint := PAPER

	func _init(p_sc: ScrollContainer) -> void:
		sc = p_sc
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var bar := sc.get_h_scroll_bar()
		_side(0.0, WIDE, clampf(bar.value / WIDE, 0.0, 1.0))
		_side(size.x, size.x - WIDE, clampf((bar.max_value - bar.page - bar.value) / WIDE, 0.0, 1.0))

	func _side(from: float, to: float, k: float) -> void:
		if k > 0.0:
			var a := Color(tint, k)
			var b := Color(tint, 0.0)
			draw_polygon(PackedVector2Array([Vector2(from, 0), Vector2(to, 0), Vector2(to, size.y), Vector2(from, size.y)]), PackedColorArray([a, b, b, a]))


## Renkli düğmenin üstünde de okunan mavi elmas: beyaz yuvarlak içinde.
class GemDot extends Control:
	func _init(side: float) -> void:
		custom_minimum_size = Vector2(side, side)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_circle(size / 2.0, size.x / 2.0, Color.WHITE, true, -1.0, true)
		Icons.draw(self, "gem", size / 2.0 + Vector2(0, 1), size.x * 0.72, SKY)


## Ekranın altında kısa süreli bilgi balonu.
static func toast(parent: Node, text: String) -> void:
	var p := PanelContainer.new()
	var s := box(NAVY, 30, 0)
	s.content_margin_left = 30
	s.content_margin_right = 30
	s.content_margin_top = 10
	s.content_margin_bottom = 12
	p.add_theme_stylebox_override("panel", s)
	p.add_child(label(text, 28, Color.WHITE, false))
	p.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.offset_bottom = -170
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	var tw := p.create_tween()
	tw.tween_interval(1.5)
	tw.tween_property(p, "modulate:a", 0.0, 0.35)
	tw.tween_callback(p.queue_free)
