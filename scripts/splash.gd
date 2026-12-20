class_name Splash
extends Node
## AÇILIŞ EKRANI: krem örgü zemin üstünde EMU Labs logosu (aynen, değiştirilmeden),
## çevresinde dönen halka: oyunun karakterleri ve oyun nesneleri (top, labut,
## mızrak, kalkan...). Altta marka renkli yün ipliği ilerleme çubuğu.
## Bitince krem perdeyle kapanır, `done` yayınlanır.

signal done

const DURATION := 3.6
const FADE := 0.4
const ANIM := 2.6  # logo + karakter akışı (Açık Artırma ile aynı süre)
const PINK := Color("f56fae")
const BLUE := Color("2aa5ee")
const ORANGE := Color("f08a2e")
const GREEN := Color("22cc6e")
const GOLD := Color("f6c744")
const ICONS := ["ball", "pins", "spear", "shield", "stack", "scissors", "tower", "rope", "wool", "trophy", "flag", "memory"]

var _t := 0.0
var _canvas: Control
var _logo: Texture2D
var _emu: Texture2D
var _arc: Texture2D
var _labs: Texture2D
var _arc_y: PackedFloat32Array  # yayın her sütundaki orta yüksekliği (kalem ucu için)
var _finished := false
var _sounds := 0   ## çalınan ses adımı (logo çanı, karakter popları)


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
	Sfx.play("whoosh", -12.0, 0.8)


func _process(delta: float) -> void:
	_t += delta
	_canvas.queue_redraw()
	# Logo yerine oturunca çan, karakterler zıplarken küçük pop
	var p := _t / ANIM
	if _sounds == 0 and p > 0.3:
		_sounds = 1
		Sfx.play("jingle", -9.0)
	elif _sounds >= 1 and _sounds <= 5 and p > 0.52 + (_sounds - 1) * 0.1:
		Sfx.play("pop", -18.0, 1.5 + _sounds * 0.08)
		_sounds += 1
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
		var p := t / Splash.ANIM  # 0..1 akış
		var u := minf(vs.x, vs.y)
		var center := vs / 2.0
		_sparkles(vs, center, u, t)
		_ring(center, u, t, p)
		# Ortada sütun: logo, altında karakterler
		var lw := u * 0.42
		var lh := lw * 500.0 / 580.0
		var crew_h := u * 0.085
		var gap := u * 0.012
		var bar_h := u * 0.012
		var bar_gap := u * 0.03
		var top := center.y - (lh + gap + crew_h + bar_gap + bar_h) / 2.0
		_logo(Vector2(center.x, top + lh / 2.0), lw, lh, u, t, p)
		_crew(Vector2(center.x, top + lh + gap + crew_h / 2.0), lw, crew_h, p)
		var k := clampf(t / (Splash.DURATION - 0.4), 0.0, 1.0)
		_bar(Vector2(center.x - lw * 0.31, top + lh + gap + crew_h + bar_gap), lw * 0.62, bar_h, 1.0 - pow(1.0 - k, 2.0), t)
		var out := clampf((t - (Splash.DURATION - Splash.FADE)) / Splash.FADE, 0.0, 1.0)
		if out > 0.0:   # girişte perde yok: iOS açılış resmi de aynı örgü zemin (assets/launch.png)
			draw_rect(Rect2(Vector2.ZERO, vs), Color(0.96, 0.93, 0.85, out))

	func _ph(p: float, a: float, b: float) -> float:
		return Splash._ease((p - a) / (b - a))

	## Arka planda marka renkli, yanıp sönen küçük parıltılar.
	func _sparkles(vs: Vector2, c: Vector2, u: float, t: float) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var cols := [Splash.PINK, Splash.BLUE, Splash.ORANGE, Splash.GREEN, Splash.GOLD]
		var inn := Splash._ease(t / 0.6)
		for i in 60:
			var q := Vector2(rng.randf() * vs.x, rng.randf() * vs.y)
			var r := rng.randf_range(1.2, 3.0)
			var ph := rng.randf() * TAU
			var col: Color = cols[i % 5]
			var tw := 0.35 + 0.65 * (0.5 + 0.5 * sin(t * 2.0 + ph))
			draw_circle(q, r, Color(col, 0.55 * tw * inn))

	## Logo dosyasının katmanları: EMU büyüyerek, LABS hemen ardından
	## yükselerek, yeşil yay soldan sağa çizilerek gelir.
	func _logo(c: Vector2, lw: float, lh: float, u: float, t: float, p: float) -> void:
		var full := Vector2(lw, lh)
		var o := c - full / 2.0
		var emu := _ph(p, 0.0, 0.32)
		if emu > 0.0:
			var sz := full * (0.94 + 0.06 * emu)
			draw_texture_rect(splash._emu, Rect2(c - sz / 2.0, sz), false, Color(1, 1, 1, emu))
		var word := _ph(p, 0.12, 0.40)
		if word > 0.0:
			draw_texture_rect(splash._labs, Rect2(o + Vector2(0, 10.0 * (1.0 - word)), full), false, Color(1, 1, 1, word))
		var k: float = clampf((p - 0.26) / 0.4, 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		if k > 0.0:
			var tw := float(splash._arc.get_width())
			var th := float(splash._arc.get_height())
			draw_texture_rect_region(splash._arc, Rect2(o, Vector2(lw * k, lh)), Rect2(0, 0, tw * k, th))
			if k < 1.0:
				var ax := mini(int(tw * k), splash._arc_y.size() - 1)
				var head := o + Vector2(lw * k, splash._arc_y[ax] * lh / th)
				for i in 4:
					var ang := t * 9.0 + i * PI / 2.0
					draw_line(head, head + Vector2(cos(ang), sin(ang)) * u * 0.025, Color(1, 0.95, 0.7, 0.9), 2.0, true)
				draw_circle(head, u * 0.008, Color(1, 0.97, 0.8))

	## Logonun altında oyunun karakterleri sırayla zıplayarak belirir (ortadaki büyük).
	func _crew(c: Vector2, lw: float, h: float, p: float) -> void:
		var looks: Array = Plush.LOOKS
		var sizes := [0.34, 0.37, 0.44, 0.37, 0.34]
		var xs := [-2.15, -1.08, 0.0, 1.08, 2.15]
		for i in 5:
			var k: float = Splash._back((p - 0.48 - i * 0.1) / 0.14)
			if k <= 0.0:
				continue
			var r: float = h * sizes[i] * clampf(k, 0.0, 1.2)
			if r < 2.0:
				continue
			var pos := Vector2(c.x + xs[i] * h * 0.95, c.y + 18.0 * (1.0 - clampf(k, 0.0, 1.0)) + h * 0.06)
			_head(pos, r, looks[[1, 3, 0, 2, 4][i] % looks.size()].color)

	## Dönen çark: iki ince çember, çentikler, aralarında oyun nesneleri (çarkla döner).
	func _ring(c: Vector2, u: float, t: float, p: float) -> void:
		var show := _ph(p, 0.05, 0.45)
		if show <= 0.0:
			return
		var d := u * 0.98 * (0.92 + 0.08 * show)
		var outer := d * 0.48
		var inner := d * 0.36
		var rot := t * TAU / 40.0
		var line := Color(0.45, 0.32, 0.28, 0.38 * show)
		draw_arc(c, outer, 0, TAU, 128, line, 1.4, true)
		draw_arc(c, inner, 0, TAU, 128, line, 1.4, true)
		draw_arc(c, outer + 8.0, 0, TAU, 128, Color(line, line.a * 0.45), 1.2, true)
		for i in 72:
			var a := rot + i * TAU / 72.0 - PI / 2.0
			var big := i % 6 == 3
			var r0 := inner if big else outer - (7.0 if i % 2 == 0 else 4.0)
			var dir := Vector2(cos(a), sin(a))
			draw_line(c + dir * r0, c + dir * outer, line, 1.2, true)
		var cols := [Splash.PINK, Splash.BLUE, Splash.ORANGE, Splash.GREEN]
		var n: int = Splash.ICONS.size()
		var rr := d * 0.42
		var br := d * 0.03
		for i in n:
			var a := rot + i * TAU / n - PI / 2.0
			var pos := c + Vector2(cos(a), sin(a)) * rr
			draw_set_transform(pos, a + PI / 2.0, Vector2.ONE)
			_badge(Vector2.ZERO, br, Splash.ICONS[i], Color(cols[i % 4], 1.0), 0.8 * show)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _badge(p: Vector2, r: float, icon: String, col: Color, a := 1.0) -> void:
		draw_circle(p + Vector2(0, r * 0.14), r * 1.05, Color(0.3, 0.2, 0.15, 0.22 * a))
		draw_circle(p, r * 1.04, Color(col.darkened(0.3), a))
		draw_circle(p, r, Color(col, a))
		draw_arc(p, r * 0.78, 0, TAU, 28, Color(col.lightened(0.3), a), 1.4, true)
		Icons.draw(self, icon, p, r * 1.15, Color(1, 1, 1, a))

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

	## İnce yükleme çubuğu: marka renkli ip parçaları, ucunda dönen küçük yumak.
	func _bar(p: Vector2, w: float, h: float, k: float, t: float) -> void:
		var a := Splash._ease(t / 0.5)
		var tr := StyleBoxFlat.new()
		tr.bg_color = Color(0.78, 0.7, 0.58, 0.4 * a)
		tr.set_corner_radius_all(int(ceil(h / 2.0)))
		tr.anti_aliasing = true
		draw_style_box(tr, Rect2(p, Vector2(w, h)))
		var cols := [Splash.PINK, Splash.BLUE, Splash.ORANGE, Splash.GREEN]
		var fw := w * k
		var seg := h * 3.0
		var x := 0.0
		var i := 0
		while x < fw:
			var st := StyleBoxFlat.new()
			st.bg_color = Color(cols[i % 4], a)
			st.set_corner_radius_all(int(ceil(h / 2.0)))
			st.anti_aliasing = true
			draw_style_box(st, Rect2(p + Vector2(x, 0), Vector2(minf(seg, fw - x) + 1.0, h)))
			x += seg
			i += 1
		if k > 0.0:
			var tip := p + Vector2(fw, h / 2.0)
			var r := h * 1.2
			var col: Color = cols[maxi(i - 1, 0) % 4]
			draw_circle(tip + Vector2(0, r * 0.3), r, Color(0.3, 0.2, 0.15, 0.2 * a))
			draw_circle(tip, r, Color(col.darkened(0.2), a))
			draw_circle(tip, r * 0.88, Color(col, a))
			for j in 2:
				draw_arc(tip, r * (0.35 + j * 0.3), t * 5.0 + j * 2.0, t * 5.0 + j * 2.0 + 2.0, 10, Color(col.lightened(0.4), a), 1.2, true)
