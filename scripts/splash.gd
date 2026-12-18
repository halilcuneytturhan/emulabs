class_name Splash
extends Node
## AÇILIŞ EKRANI: krem örgü zemin üstünde EMU Labs logosu (aynen, değiştirilmeden),
## çevresinde dönen halka: oyunun karakterleri ve oyun nesneleri (top, labut,
## mızrak, kalkan...). Altta marka renkli yün ipliği ilerleme çubuğu.
## Bitince krem perdeyle kapanır, `done` yayınlanır.

signal done

const DURATION := 3.9
const FADE := 0.45
const PINK := Color("f56fae")
const BLUE := Color("2aa5ee")
const ORANGE := Color("f08a2e")
const GREEN := Color("22cc6e")
const GOLD := Color("f6c744")
const ICONS := ["ball", "pins", "spear", "shield", "stack", "scissors", "tower"]

var _t := 0.0
var _canvas: Control
var _logo: Texture2D
var _emu: Texture2D
var _arc: Texture2D
var _labs: Texture2D
var _arc_y: PackedFloat32Array  # yayın her sütundaki orta yüksekliği (kalem ucu için)
var _finished := false


func _ready() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(UI.background())
	_logo = load("res://assets/logo_mark.png")
	_emu = load("res://assets/splash/logo_emu.png")
	_arc = load("res://assets/splash/logo_arc.png")
	_labs = load("res://assets/splash/logo_labs.png")
	var img := _arc.get_image()
	var last := 95.0
	for x in img.get_width():
		var y0 := -1
		var y1 := -1
		for y in range(0, img.get_height(), 2):
			if img.get_pixel(x, y).a > 0.6:
				if y0 < 0:
					y0 = y
				y1 = y
		if y0 >= 0:
			last = (y0 + mini(y1, y0 + 40)) / 2.0
		_arc_y.append(last)
	_canvas = _Canvas.new()
	_canvas.splash = self
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_canvas)
	Sfx.play("whoosh", -8.0, 0.8)


func _process(delta: float) -> void:
	_t += delta
	_canvas.queue_redraw()
	if _t >= DURATION and not _finished:
		_finished = true
		done.emit()


static func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)


static func _back(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)


class _Canvas extends Control:
	var splash: Splash

	func _draw() -> void:
		var vs := size
		var t: float = splash._t
		var u := minf(vs.x, vs.y)
		var center := Vector2(vs.x / 2.0, vs.y * 0.47)
		_sparkles(vs, center, u, t)
		_ring(center, u, t)
		_logo(center, u, t)
		_bar(vs, u, t)
		var out := clampf((t - (Splash.DURATION - Splash.FADE)) / Splash.FADE, 0.0, 1.0)
		var inn := 1.0 - clampf(t / 0.35, 0.0, 1.0)
		var veil := maxf(out, inn)
		if veil > 0.0:
			draw_rect(Rect2(Vector2.ZERO, vs), Color(0.96, 0.93, 0.85, veil))

	## Arka planda marka renkli, yanıp sönen küçük yün parıltıları (halkanın dışında).
	func _sparkles(vs: Vector2, c: Vector2, u: float, t: float) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var cols := [Splash.PINK, Splash.BLUE, Splash.ORANGE, Splash.GREEN, Splash.GOLD]
		var inn := Splash._ease(t / 0.6)
		for i in 40:
			var p := Vector2(rng.randf() * vs.x, rng.randf() * vs.y)
			var r := rng.randf_range(1.6, 3.4)
			var ph := rng.randf() * TAU
			var col: Color = cols[i % 5]
			if p.distance_to(c) < u * 0.47:
				continue
			var tw := 0.35 + 0.65 * (0.5 + 0.5 * sin(t * 2.0 + ph))
			var cc := Color(col, 0.7 * tw * inn)
			draw_circle(p, r, cc)
			if r > 2.6:
				var l := r * 2.6 * tw
				draw_line(p - Vector2(l, 0), p + Vector2(l, 0), Color(cc, cc.a * 0.6), 1.2, true)
				draw_line(p - Vector2(0, l), p + Vector2(0, l), Color(cc, cc.a * 0.6), 1.2, true)

	## Logo dosyası aynen, ama katman katman gelir (diğer EMU uygulamalarındaki
	## sıra): önce EMU harfleri, sonra yeşil yay soldan sağa çizilir, en son LABS.
	func _logo(c: Vector2, u: float, t: float) -> void:
		var tex: Texture2D = splash._logo
		var tw := float(tex.get_width())
		var th := float(tex.get_height())
		var h := u * 0.36
		var sc := h / th
		var o := c - Vector2(tw, th) * sc / 2.0
		var full := Vector2(tw, th) * sc
		# EMU harfleri: büyüyerek belirir
		var k1: float = Splash._ease((t - 0.1) / 0.6)
		if k1 > 0.0:
			var sz := full * (0.94 + 0.06 * k1)
			draw_texture_rect(splash._emu, Rect2(c - sz / 2.0, sz), false, Color(1, 1, 1, k1))
		# Yeşil yay: soldan sağa çizilir
		var k2: float = clampf((t - 0.6) / 1.0, 0.0, 1.0)
		k2 = k2 * k2 * (3.0 - 2.0 * k2)
		if k2 > 0.0:
			var r2 := Rect2(0, 0, tw * k2, th)
			draw_texture_rect_region(splash._arc, Rect2(o, Vector2(r2.size.x * sc, full.y)), r2)
			if k2 < 1.0:
				# Kalemin ucu: yayın o sütundaki en üst noktasına yakın parıltı
				var ax := mini(int(tw * k2), splash._arc_y.size() - 1)
				var head := o + Vector2(tw * k2, splash._arc_y[ax]) * sc
				for i in 4:
					var ang := t * 9.0 + i * PI / 2.0
					draw_line(head, head + Vector2(cos(ang), sin(ang)) * u * 0.03, Color(1, 0.95, 0.7, 0.9), 2.0, true)
				draw_circle(head, u * 0.01, Color(1, 0.97, 0.8))
		# LABS: yükselerek belirir
		var k3: float = Splash._ease((t - 1.5) / 0.5)
		if k3 > 0.0:
			draw_texture_rect(splash._labs, Rect2(o + Vector2(0, (1.0 - k3) * u * 0.03), full), false, Color(1, 1, 1, k3))

	## Çark: çift çember bandı, 12 bölme çizgisi, çentikler ve her bölmede bir
	## karakter ya da oyun nesnesi (dik kalır). Yavaşça döner.
	func _ring(c: Vector2, u: float, t: float) -> void:
		var kk: float = Splash._ease(t / 0.9)
		if kk <= 0.0:
			return
		var outer := u * 0.43 * (0.94 + 0.06 * kk)
		var inner := outer * 0.82
		var mid := (outer + inner) / 2.0
		var rot := -PI / 6.0 * (1.0 - kk) + t * 0.32
		var line := Color(0.45, 0.32, 0.28, 0.4 * kk)
		draw_arc(c, outer, 0, TAU, 96, line, 1.6, true)
		draw_arc(c, inner, 0, TAU, 96, line, 1.6, true)
		draw_arc(c, outer * 1.05, 0, TAU, 96, Color(line, line.a * 0.45), 1.0, true)
		var cols := [Splash.PINK, Splash.BLUE, Splash.ORANGE, Splash.GREEN]
		# Dış kenarda ip dikişi: renkli kısa çizgiler
		for i in 72:
			var a := rot + i * TAU / 72.0
			var d := Vector2(cos(a), sin(a))
			var long := i % 6 == 0
			draw_line(c + d * outer, c + d * (outer - (outer - inner) * (0.2 if long else 0.1)), Color(line, line.a * 0.9), 1.2, true)
		for i in 12:
			var a := rot + i * TAU / 12.0
			var d := Vector2(cos(a), sin(a))
			draw_line(c + d * inner, c + d * outer, line, 1.4, true)
			var g := a + PI / 12.0
			var pos := c + Vector2(cos(g), sin(g)) * mid
			var k: float = Splash._back((t - 0.45 - i * 0.07) / 0.5)
			if k <= 0.0:
				continue
			var r := (outer - inner) * 0.39 * k
			if r < 3.0:
				continue
			var is_head := i % 12 in [0, 2, 5, 7, 10]
			if is_head:
				var idx := [0, 2, 5, 7, 10].find(i)
				var looks: Array = Plush.LOOKS
				_head(pos, r, looks[idx % looks.size()].color)
			else:
				var ii := i - [0, 2, 5, 7, 10].filter(func(x): return x < i).size()
				_badge(pos, r, Splash.ICONS[ii % Splash.ICONS.size()], cols[ii % 4])

	func _badge(p: Vector2, r: float, icon: String, col: Color) -> void:
		draw_circle(p + Vector2(0, r * 0.14), r * 1.05, Color(0.3, 0.2, 0.15, 0.22))
		draw_circle(p, r * 1.04, col.darkened(0.3))
		draw_circle(p, r, col)
		draw_arc(p, r * 0.78, 0, TAU, 28, col.lightened(0.3), 1.6, true)
		Icons.draw(self, icon, p, r * 1.15, Color.WHITE)

	func _head(p: Vector2, r: float, col: Color) -> void:
		draw_circle(p + Vector2(0, r * 0.14), r * 1.05, Color(0.3, 0.2, 0.15, 0.22))
		draw_circle(p + Vector2(-r * 0.66, -r * 0.8), r * 0.38, col.darkened(0.15))
		draw_circle(p + Vector2(r * 0.66, -r * 0.8), r * 0.38, col.darkened(0.15))
		draw_circle(p, r * 1.06, col.darkened(0.3))
		draw_circle(p, r, col)
		draw_circle(p + Vector2(-r * 0.36, -r * 0.05), r * 0.13, Color(0.15, 0.1, 0.18))
		draw_circle(p + Vector2(r * 0.36, -r * 0.05), r * 0.13, Color(0.15, 0.1, 0.18))
		draw_circle(p + Vector2(-r * 0.58, r * 0.3), r * 0.16, Color(1, 0.55, 0.6, 0.55))
		draw_circle(p + Vector2(r * 0.58, r * 0.3), r * 0.16, Color(1, 0.55, 0.6, 0.55))

	func _bar(vs: Vector2, u: float, t: float) -> void:
		var w := u * 0.5
		var h := u * 0.016
		var p := Vector2(vs.x / 2.0 - w / 2.0, vs.y - u * 0.05)
		var a := Splash._ease(t / 0.6)
		var k := clampf(t / (Splash.DURATION - 0.5), 0.0, 1.0)
		var tr := StyleBoxFlat.new()
		tr.bg_color = Color(0.78, 0.7, 0.58, 0.45 * a)
		tr.set_corner_radius_all(int(h / 2.0))
		tr.anti_aliasing = true
		draw_style_box(tr, Rect2(p, Vector2(w, h)))
		var cols := [Splash.PINK, Splash.BLUE, Splash.ORANGE, Splash.GREEN]
		var fw := w * k
		var seg := h * 2.4
		var x := 0.0
		var i := 0
		while x < fw:
			var sw := minf(seg, fw - x)
			var st := StyleBoxFlat.new()
			st.bg_color = cols[i % 4]
			st.set_corner_radius_all(int(h / 2.0))
			st.anti_aliasing = true
			draw_style_box(st, Rect2(p + Vector2(x, 0), Vector2(sw + 1.0, h)))
			x += seg
			i += 1
		if k > 0.0:
			var tip := p + Vector2(fw, h / 2.0)
			var r := h * 1.15
			var col: Color = cols[(i - 1) % 4]
			draw_circle(tip + Vector2(0, r * 0.3), r, Color(0.3, 0.2, 0.15, 0.2))
			draw_circle(tip, r, col.darkened(0.2))
			draw_circle(tip, r * 0.9, col)
			for j in 3:
				draw_arc(tip, r * (0.3 + j * 0.22), t * 5.0 + j * 2.0, t * 5.0 + j * 2.0 + 2.0, 10, col.lightened(0.4), 1.5, true)
