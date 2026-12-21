extends Node
## OYUN TANITIM EKRANI: ruletten sonra, oyun başlamadan önce.
## Krem örgü zemin; dikişli kâğıt başlık plakası, hafif eğik önizleme kartı,
## "Nasıl oynanır" kartı, madalya rozetleri ve "Oyuncular bekleniyor" sayacı.

signal done

var game_id := "mizrak"
var wait_time := 4.0
var player_count := 6
var round_text := ""

var _wait_label: Label
var _t := 0.0
var _finished := false
var _track: _Track
var _fill_w := 560.0
var _count_label: Label


func _ready() -> void:
	var g: Dictionary = MiniGames.info(game_id)
	var intro: Array = MiniGames.INTRO.get(game_id, ["OYUN", g.sub, "", ["Kazan", "İlk yarıda ol", "Katıl"]])
	var accent: Color = g.color
	var cl := CanvasLayer.new()
	add_child(cl)
	cl.add_child(UI.background())
	var tint := _Tint.new()
	tint.accent = accent
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(tint)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Tablet gibi uzun ekranlarda içerik 720 yükseklikte kalır, dikeyde ortalanır.
	var extra := maxf(0.0, (get_viewport().get_visible_rect().size.y - 720.0) / 2.0)
	root.offset_top = extra
	root.offset_bottom = -extra
	cl.add_child(root)
	var ins := UI.safe_insets(get_viewport())
	var L: float = 64.0 + ins.x
	var R: float = 64.0 + ins.z

	# --- Başlık plakası (üst orta): dikişli kâğıt etiket
	var plate := _Plate.new()
	plate.accent = accent
	plate.set_anchors_preset(Control.PRESET_CENTER_TOP)
	plate.grow_horizontal = Control.GROW_DIRECTION_BOTH
	plate.custom_minimum_size = Vector2(760, 104)
	plate.offset_top = 26
	plate.offset_left = -380
	plate.offset_right = 380
	plate.offset_bottom = 130
	plate.pivot_offset = Vector2(380, 52)
	root.add_child(plate)
	var ph := HBoxContainer.new()
	ph.set_anchors_preset(Control.PRESET_FULL_RECT)
	ph.offset_left = 22
	ph.offset_right = -26
	ph.add_theme_constant_override("separation", 18)
	ph.alignment = BoxContainer.ALIGNMENT_CENTER
	plate.add_child(ph)
	var badge := _Badge.new()
	badge.accent = accent
	badge.icon = g.icon
	badge.custom_minimum_size = Vector2(76, 76)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(badge)
	var title := UI.label(Tr.up(g.name), UI.fit_size(Tr.up(g.name), 54, 600), UI.NAVY, false)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ph.add_child(title)
	plate.scale = Vector2(0.6, 0.6)
	plate.modulate.a = 0.0
	var pt := plate.create_tween().set_parallel()
	pt.tween_property(plate, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pt.tween_property(plate, "modulate:a", 1.0, 0.2)

	# Kategori + tur çipleri (plakanın altında ortalı)
	var chips := HBoxContainer.new()
	chips.set_anchors_preset(Control.PRESET_CENTER_TOP)
	chips.grow_horizontal = Control.GROW_DIRECTION_BOTH
	chips.offset_top = 142
	chips.add_theme_constant_override("separation", 12)
	root.add_child(chips)
	chips.add_child(_chip(intro[0], accent.darkened(0.1), Color.WHITE))
	if round_text != "":
		chips.add_child(_chip(round_text, Color("efe6d6"), UI.NAVY))

	# --- Sol: eğik "fotoğraf" kartı
	var photo := Control.new()
	photo.anchor_left = 0.0
	photo.anchor_right = 0.5
	photo.anchor_top = 0.0
	photo.anchor_bottom = 1.0
	photo.offset_left = L + 10
	photo.offset_right = -10
	photo.offset_top = 204
	photo.offset_bottom = -118
	root.add_child(photo)
	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	var cs := UI.card(30)
	cs.set_content_margin_all(14)
	cs.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", cs)
	photo.add_child(card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 10)
	card.add_child(cv)
	var clip := Control.new()
	clip.clip_contents = true
	clip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cv.add_child(clip)
	var tex := TextureRect.new()
	tex.texture = MiniGames.preview(game_id)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	clip.add_child(tex)
	clip.resized.connect(func(): tex.pivot_offset = clip.size / 2.0)
	var kb := tex.create_tween().set_loops()
	kb.tween_property(tex, "scale", Vector2.ONE * 1.1, 6.0).set_trans(Tween.TRANS_SINE)
	kb.tween_property(tex, "scale", Vector2.ONE, 6.0).set_trans(Tween.TRANS_SINE)
	# ipucu: kartın alt şeridinde, ampul ikonuyla
	var tip := HBoxContainer.new()
	tip.add_theme_constant_override("separation", 10)
	tip.add_child(Icons.View.new("star", 30, accent.darkened(0.1)))
	var tl := UI.label(intro[2], 24, UI.NAVY, false)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tip.add_child(tl)
	cv.add_child(tip)
	photo.resized.connect(func(): photo.pivot_offset = photo.size / 2.0)
	photo.rotation = -0.05
	photo.modulate.a = 0.0
	var pht := photo.create_tween().set_parallel()
	pht.tween_property(photo, "modulate:a", 1.0, 0.3).set_delay(0.15)
	pht.tween_property(photo, "rotation", -0.025, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.15)
	# bant parçası
	var tape := ColorRect.new()
	tape.color = Color(accent.lightened(0.55), 0.85)
	tape.size = Vector2(120, 34)
	tape.position = Vector2(0, -16)
	tape.rotation = 0.06
	photo.add_child(tape)
	photo.resized.connect(func(): tape.position = Vector2(photo.size.x * 0.5 - 60, -18))

	# --- Sağ: nasıl oynanır kartı
	var rc := PanelContainer.new()
	rc.anchor_left = 0.52
	rc.anchor_right = 1.0
	rc.anchor_top = 0.0
	rc.anchor_bottom = 1.0
	rc.offset_left = 10
	rc.offset_right = -R
	rc.offset_top = 204
	rc.offset_bottom = -104
	var rs := UI.card(34)
	rs.set_content_margin_all(20)
	rc.add_theme_stylebox_override("panel", rs)
	root.add_child(rc)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	rc.add_child(rv)
	var hr := HBoxContainer.new()
	hr.add_theme_constant_override("separation", 12)
	var bar := ColorRect.new()
	bar.color = accent
	bar.custom_minimum_size = Vector2(8, 38)
	hr.add_child(bar)
	hr.add_child(UI.label("Nasıl oynanır?", 34, UI.NAVY, false))
	rv.add_child(hr)
	var desc := UI.label(intro[1], 23, UI.NAVY.lerp(UI.KNIT, 0.12), false)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.x = 300
	rv.add_child(desc)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(sp)
	var mh := HBoxContainer.new()
	mh.add_theme_constant_override("separation", 12)
	var bar2 := ColorRect.new()
	bar2.color = UI.GOLD
	bar2.custom_minimum_size = Vector2(8, 30)
	mh.add_child(bar2)
	mh.add_child(UI.label("Madalyalar", 27, UI.NAVY, false))
	rv.add_child(mh)
	var medals := HBoxContainer.new()
	medals.add_theme_constant_override("separation", 10)
	medals.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.add_child(medals)
	var cols := [Color("f7b733"), Color("9fc9dd"), Color("e0864a")]
	for i in 3:
		medals.add_child(_medal_slot(cols[i], intro[3][i], MiniGames.MEDAL_REWARD[i], g, i))

	# --- Alt: ortalı sayaç hapı
	var track := _Track.new()
	track.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	track.grow_horizontal = Control.GROW_DIRECTION_BOTH
	track.grow_vertical = Control.GROW_DIRECTION_BEGIN
	track.offset_left = -_fill_w / 2.0
	track.offset_right = _fill_w / 2.0
	track.offset_top = -68
	track.offset_bottom = -16
	root.add_child(track)
	track.color = Color(accent, 0.28)
	_track = track
	_wait_label = UI.label("OYUNCULAR BEKLENİYOR", 26, UI.NAVY, false)
	_wait_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wait_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wait_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_wait_label.offset_left = 28
	_wait_label.offset_right = -120
	_wait_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_wait_label.clip_text = true
	track.add_child(_wait_label)
	_count_label = UI.label("", 26, UI.NAVY, false)
	_count_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_count_label.offset_right = -28
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	track.add_child(_count_label)
	Sfx.play("whoosh", -4.0)


func _chip(text: String, bg: Color, fg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var s := UI.box(bg, 30, 0)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 4
	s.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", s)
	p.add_child(UI.label(text, 22, fg, false))
	return p


func _process(delta: float) -> void:
	if _finished:
		return
	_t += delta
	var k := clampf(_t / wait_time, 0.0, 1.0)
	var joined := mini(player_count, 1 + int(k * 1.25 * (player_count - 1)))
	_wait_label.text = "Oyuncular bekleniyor" if joined < player_count else "Herkes hazır!"
	_count_label.text = "%d/%d" % [joined, player_count]
	var rest := wait_time - _t
	if rest <= 3.0:   # kart bu sayım boyunca ekranda
		_wait_label.text = "Oyun başlıyor"
		_count_label.text = str(maxi(1, ceili(rest)))
	_track.ratio = k
	if _t >= wait_time:
		_finished = true
		Sfx.play("go", -4.0)
		done.emit()


## Madalya rozeti + koşul + ödül (kart içinde yan yana üç sütun).
func _medal_slot(col: Color, cond: String, reward: int, g: Dictionary, i: int) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.custom_minimum_size = Vector2(150, 0)
	var m := _Medal.new()
	m.color = col
	m.icon = g.icon
	var best := Profile.best_medal(g.id)
	m.earned = best >= 0 and i >= best
	m.custom_minimum_size = Vector2(78, 78)
	m.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(m)
	m.pivot_offset = Vector2(39, 39)
	m.scale = Vector2.ZERO
	var tw := m.create_tween()
	tw.tween_interval(0.5 + i * 0.15)
	tw.tween_property(m, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var cl := UI.label(cond, 19, UI.NAVY, false)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cl.custom_minimum_size = Vector2(140, 52)
	v.add_child(cl)
	var rw := HBoxContainer.new()
	rw.alignment = BoxContainer.ALIGNMENT_CENTER
	rw.add_theme_constant_override("separation", 4)
	var gem := Icons.View.new("gem", 24, UI.SKY)
	gem.custom_minimum_size = Vector2(24, 24)
	rw.add_child(gem)
	rw.add_child(UI.label(str(reward), 26, UI.NAVY, false))
	v.add_child(rw)
	return v


## Oyunun rengini zemine çok hafif bir ışık lekesi olarak yayar.
class _Tint extends Control:
	var accent := Color.WHITE

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var g := Gradient.new()
		g.set_color(0, Color(accent.r, accent.g, accent.b, 0.34))
		g.set_color(1, Color(accent.r, accent.g, accent.b, 0.0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.0)
		gt.fill_to = Vector2(1.0, 0.9)
		draw_texture_rect(gt, Rect2(Vector2.ZERO, size), false)


## Dikişli kâğıt başlık plakası.
class _Plate extends Control:
	var accent := Color.WHITE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var sh := StyleBoxFlat.new()
		sh.bg_color = UI.PAPER
		sh.set_corner_radius_all(46)
		sh.shadow_color = Color(0.3, 0.2, 0.1, 0.2)
		sh.shadow_size = 22
		sh.shadow_offset = Vector2(0, 10)
		sh.set_border_width_all(2)
		sh.border_color = Color("eadfcb")
		sh.border_width_bottom = 6
		sh.anti_aliasing = true
		draw_style_box(sh, r)
		# dikiş: kesik çizgili iç çerçeve (köşeleri yuvarlak)
		var inner := r.grow(-12.0)
		var rad := 36.0
		var col := accent.darkened(0.05)
		_dashed_rounded(inner, rad, col, 3.0)

	func _dashed_rounded(r: Rect2, rad: float, col: Color, w: float) -> void:
		var pts := PackedVector2Array()
		var corners := [
			[Vector2(r.end.x - rad, r.position.y + rad), -PI / 2.0],
			[Vector2(r.end.x - rad, r.end.y - rad), 0.0],
			[Vector2(r.position.x + rad, r.end.y - rad), PI / 2.0],
			[Vector2(r.position.x + rad, r.position.y + rad), PI]]
		for c in corners:
			for i in range(0, 9):
				var a: float = c[1] + float(i) / 8.0 * (PI / 2.0)
				pts.append((c[0] as Vector2) + Vector2(cos(a), sin(a)) * rad)
		pts.append(pts[0])
		# kesik çizgi: ardışık nokta çiftlerinden her ikincisini çiz
		var dash := 0
		var acc := 0.0
		for i in range(pts.size() - 1):
			var a2 := pts[i]
			var b2 := pts[i + 1]
			var seg := a2.distance_to(b2)
			# uzun düz kenarları kısa parçalara böl
			var n := maxi(1, int(seg / 12.0))
			for j in n:
				var p1 := a2.lerp(b2, float(j) / n)
				var p2 := a2.lerp(b2, float(j + 1) / n)
				if int(acc / 12.0) % 2 == 0:
					draw_line(p1, p2, col, w, true)
				acc += p1.distance_to(p2)
		dash += 1


## Yuvarlak oyun rozeti.
class _Badge extends Control:
	var accent := Color.WHITE
	var icon := "star"

	func _draw() -> void:
		var c := size / 2.0
		draw_circle(c + Vector2(0, 4), size.x * 0.5, Color(0, 0, 0, 0.16), true, -1.0, true)
		draw_circle(c, size.x * 0.5, accent.darkened(0.15), true, -1.0, true)
		draw_circle(c, size.x * 0.44, accent, true, -1.0, true)
		draw_circle(c - Vector2(0, size.y * 0.14), size.x * 0.3, Color(1, 1, 1, 0.16), true, -1.0, true)
		Icons.draw(self, icon, c, size.x * 0.46, Color.WHITE)


## Sayaç hapı: yumuşak krem zemin, içine dolan ilerleme.
class _Track extends Control:
	var color := Color.WHITE
	var ratio := 0.0:
		set(v):
			ratio = v
			queue_redraw()

	## Hapın içinde kalan dolgu: yuvarlak uçlardan taşmaz, sağ kenarı düz ilerler.
	static func fill_shape(sz: Vector2, k: float) -> PackedVector2Array:
		var r := sz.y / 2.0 - 1.0
		var end := 1.0 + (sz.x - 2.0) * clampf(k, 0.0, 1.0)
		var top := PackedVector2Array()
		var low := PackedVector2Array()
		if end < 3.0:
			return top
		var xs := [1.0]
		for i in range(1, 25):   # sol yuvarlak uç
			xs.append(1.0 + r * (1.0 - cos(PI / 2.0 * i / 24.0)))
		for i in range(0, 25):   # sağ yuvarlak uç
			xs.append(sz.x - 1.0 - r + r * sin(PI / 2.0 * i / 24.0))
		xs = xs.filter(func(x): return x < end - 0.05)
		xs.append(end)
		for x: float in xs:
			var d := maxf(maxf(1.0 + r - x, x - (sz.x - 1.0 - r)), 0.0)
			var h := sqrt(maxf(r * r - d * d, 0.0))
			top.append(Vector2(x, sz.y / 2.0 - h))
			if h > 0.05:
				low.append(Vector2(x, sz.y / 2.0 + h))
		low.reverse()
		top.append_array(low)
		return top

	func _draw() -> void:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(1, 0.98, 0.94, 0.92)
		s.set_corner_radius_all(int(size.y / 2.0))
		s.set_border_width_all(2)
		s.border_color = Color("eadfcb")
		s.anti_aliasing = true
		draw_style_box(s, Rect2(Vector2.ZERO, size))
		var pts := fill_shape(size, ratio)
		if pts.size() > 0:
			draw_colored_polygon(pts, color)
			s.draw_center = false   # çerçeve dolgunun üstünde kalsın
			draw_style_box(s, Rect2(Vector2.ZERO, size))


## Altıgen madalya: renkli kenar, krem iç, oyunun ikonu.
class _Medal extends Control:
	var color := Color.WHITE
	var icon := "star"
	var earned := false   ## daha önce kazanıldıysa köşede yeşil onay

	func _draw() -> void:
		var c := size / 2.0
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in 6:
			var a := PI / 6.0 + TAU * i / 6.0
			outer.append(c + Vector2(cos(a), sin(a)) * size.x * 0.48)
			inner.append(c + Vector2(cos(a), sin(a)) * size.x * 0.36)
		draw_colored_polygon(outer, color.darkened(0.25))
		var o2 := PackedVector2Array()
		for p in outer:
			o2.append(c + (p - c) * 0.92)
		draw_colored_polygon(o2, color)
		draw_colored_polygon(inner, UI.PAPER)
		Icons.draw(self, icon, c, size.x * 0.38, color.darkened(0.3))
		if earned:
			var q := c + Vector2(size.x * 0.32, size.y * 0.3)
			var r := size.x * 0.15
			draw_circle(q, r * 1.15, Color.WHITE, true, -1.0, true)
			draw_circle(q, r, UI.GREEN, true, -1.0, true)
			draw_polyline(PackedVector2Array([q + Vector2(-r * 0.45, 0), q + Vector2(-r * 0.1, r * 0.38), q + Vector2(r * 0.5, -r * 0.35)]), Color.WHITE, r * 0.3, true)
