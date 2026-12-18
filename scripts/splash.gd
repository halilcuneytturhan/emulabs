class_name Splash
extends Node
## AÇILIŞ EKRANI (EMU Labs markası): logodaki krem örgü zemin, yün dikişli
## EMU Labs logosu (harfler sırayla zıplar, yeşil kıvrım çizilir, LABS oturur),
## uçuşan renkli yumaklar, "Mini Oyunlar" etiketi, yün ipliği ilerleme çubuğu
## ve sırayla zıplayan karakterler. Bitince krem perdeyle kapanır, `done` yayınlanır.

signal done

const DURATION := 3.9
const FADE := 0.45
const LOGO_SIZE := Vector2(580, 500)
const PINK := Color("f56fae")
const BLUE := Color("2aa5ee")
const ORANGE := Color("f08a2e")
const GREEN := Color("22cc6e")
const GOLD := Color("f6c744")

var _t := 0.0
var _canvas: Control
var _stars: Array = []
var _curl: PackedVector2Array
var _finished := false


func _ready() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(UI.background())
	_canvas = _Canvas.new()
	_canvas.splash = self
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_canvas)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 46:
		_stars.append({"p": Vector2(rng.randf(), rng.randf()), "r": rng.randf_range(1.2, 2.8), "ph": rng.randf() * TAU, "sp": rng.randf_range(0.8, 2.2)})
	_curl = _sample([Vector2(222, 160), Vector2(222, 92), Vector2(252, 42), Vector2(298, 34), Vector2(344, 36), Vector2(366, 72),
		Vector2(366, 112), Vector2(384, 138), Vector2(424, 130), Vector2(462, 140), Vector2(490, 170), Vector2(490, 208)])
	Sfx.play("whoosh", -8.0, 0.8)


func _process(delta: float) -> void:
	_t += delta
	_canvas.queue_redraw()
	if _t >= DURATION and not _finished:
		_finished = true
		done.emit()


## Catmull-Rom ile yumuşak eğri örnekler.
static func _sample(pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in pts.size() - 1:
		var p0: Vector2 = pts[maxi(i - 1, 0)]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[i + 1]
		var p3: Vector2 = pts[mini(i + 2, pts.size() - 1)]
		for s in 12:
			var t := s / 12.0
			out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t * t * t))
	out.append(pts[-1])
	return out


static func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)


class _Canvas extends Control:
	var splash: Splash

	func _draw() -> void:
		var vs := size
		var t: float = splash._t
		var u := minf(vs.x, vs.y)
		var center := Vector2(vs.x / 2.0, vs.y * 0.37)
		_yarn_balls(vs, u, t)
		_logo(center, u, t)
		_subtitle(center, u, t)
		_heads(center, u, t)
		_bar(vs, u, t)
		# Giriş / çıkış: krem perde
		var out := clampf((t - (Splash.DURATION - Splash.FADE)) / Splash.FADE, 0.0, 1.0)
		var inn := 1.0 - clampf(t / 0.35, 0.0, 1.0)
		var veil := maxf(out, inn)
		if veil > 0.0:
			draw_rect(Rect2(Vector2.ZERO, vs), Color(0.96, 0.93, 0.85, veil))

	## Marka renkli yumaklar yavaşça süzülür (üstlerinde ilmek çizgileri).
	func _yarn_balls(vs: Vector2, u: float, t: float) -> void:
		var cols := [Splash.PINK, Splash.BLUE, Splash.ORANGE, Splash.GREEN]
		for i in 10:
			var ph := i * 1.7
			var col: Color = cols[i % 4]
			var xr := fposmod(i * 0.173 + 0.08, 1.0) * 0.18
			var base := Vector2((0.04 + xr if i % 2 == 0 else 0.78 + xr) * vs.x, (0.1 + fposmod(i * 0.377, 0.65)) * vs.y)
			var p := base + Vector2(sin(t * 0.6 + ph) * 12.0, cos(t * 0.5 + ph) * 16.0)
			var k := Splash._ease((t - 0.2 - i * 0.07) / 0.6)
			var r := u * (0.022 + 0.012 * (i % 3)) * k
			if r < 1.0:
				continue
			draw_circle(p + Vector2(0, r * 0.35), r, Color(0.35, 0.25, 0.2, 0.12))
			draw_circle(p, r, col.darkened(0.2))
			draw_circle(p, r * 0.92, col)
			for j in 3:
				draw_arc(p, r * (0.35 + j * 0.2), t * 0.3 + j + ph, t * 0.3 + j + ph + 2.2, 12, col.lightened(0.35), 1.6, true)

	## EMU: pembe E, mavi M, turuncu U, yeşil kıvrım. Yün dikişi: koyu çerçeve,
	## taban renk, parlak şerit ve kısa çapraz dikiş çizgileri.
	func _stroke(pts: PackedVector2Array, col: Color, w: float, k := 1.0) -> void:
		if pts.size() < 2 or k <= 0.0:
			return
		var n := maxi(2, int(ceil(pts.size() * k)))
		var seg := pts.slice(0, mini(n, pts.size()))
		var sh := PackedVector2Array()
		for q in seg:
			sh.append(q + Vector2(0, w * 0.16))
		draw_polyline(sh, Color(0.3, 0.2, 0.15, 0.2), w + 8.0, true)
		draw_polyline(seg, col.darkened(0.3), w + 3.0, true)
		draw_polyline(seg, col, w, true)
		draw_polyline(seg, col.lightened(0.3), w * 0.28, true)
		# Dikişler
		var acc := 0.0
		for i in range(1, seg.size()):
			var d := seg[i] - seg[i - 1]
			acc += d.length()
			if acc > 9.0 and d.length() > 0.01:
				acc = 0.0
				var nrm := Vector2(-d.y, d.x).normalized()
				var dir := d.normalized()
				draw_line(seg[i] - nrm * w * 0.36 - dir * 3.0, seg[i] + nrm * w * 0.36 + dir * 3.0, Color(col.darkened(0.35), 0.5), 1.6, true)
		draw_circle(seg[0], w * 0.5, col)
		draw_circle(seg[seg.size() - 1], w * 0.5, col)

	func _logo(c: Vector2, u: float, t: float) -> void:
		var sc := u * 0.62 / Splash.LOGO_SIZE.y
		var origin := c - Splash.LOGO_SIZE * sc / 2.0 + Vector2(0, u * 0.02)
		# Harfler sırayla zıplayarak gelir
		var parts := [
			{"col": PINK, "t0": 0.25, "pts": [[Vector2(95, 226), Vector2(165, 226)], [Vector2(95, 282), Vector2(165, 282)], [Vector2(95, 338), Vector2(165, 338)]]},
			{"col": BLUE, "t0": 0.5, "pts": [[Vector2(218, 346), Vector2(218, 218), Vector2(284, 304), Vector2(350, 218), Vector2(350, 346)]]},
			{"col": ORANGE, "t0": 0.75, "pts": [[Vector2(420, 218), Vector2(420, 300), Vector2(440, 336), Vector2(470, 346), Vector2(500, 330), Vector2(516, 300), Vector2(516, 224)]]},
		]
		for pr in parts:
			var k: float = Splash._ease((t - pr.t0) / 0.5)
			if k <= 0.0:
				continue
			var bounce := 1.0 + 0.12 * sin(clampf((t - pr.t0) / 0.5, 0.0, 1.0) * PI)
			for path in pr.pts:
				var pts := PackedVector2Array()
				for p in path:
					var q: Vector2 = Vector2(290, 290) + ((p - Vector2(290, 290)) * k * bounce)
					pts.append(origin + q * sc)
				if pts.size() == 2:
					pts = Splash._sample([pts[0], pts[1]])
				elif pts.size() > 2:
					pts = Splash._sample(Array(path).map(func(p): return origin + (Vector2(290, 290) + (p - Vector2(290, 290)) * k * bounce) * sc))
				_stroke(pts, pr.col, 40.0 * sc * k)
		# LABS: lacivert yün harfler, en son yerine oturur
		var lk := Splash._ease((t - 1.9) / 0.45)
		if lk > 0.0:
			var f := UI.font_bold()
			var fs := int(u * 0.1)
			var lt := "LABS"
			var lsz := f.get_string_size(lt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
			var lp := Vector2(c.x - lsz.x / 2.0, c.y + 165.0 * sc + u * 0.085 + (1.0 - lk) * 18.0)
			draw_string_outline(f, lp + Vector2(0, 3), lt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0.3, 0.2, 0.15, 0.18 * lk))
			draw_string(f, lp, lt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(UI.NAVY, lk))
		# Kıvrım: sonradan çizilir
		var ck: float = clampf((t - 1.15) / 0.9, 0.0, 1.0)
		if ck > 0.0:
			var cp := PackedVector2Array()
			for p in splash._curl:
				cp.append(origin + p * sc)
			_stroke(cp, GREEN, 40.0 * sc, Splash._ease(ck))
			# Ucunda parıltı
			var idx := mini(int(cp.size() * Splash._ease(ck)), cp.size() - 1)
			if ck < 1.0:
				var head := cp[idx]
				for i in 4:
					var a := t * 9.0 + i * PI / 2.0
					draw_line(head, head + Vector2(cos(a), sin(a)) * u * 0.035, Color(1, 0.95, 0.7, 0.9), 2.0, true)
				draw_circle(head, u * 0.012, Color(1, 0.97, 0.8))
			else:
				var pulse := clampf((t - 2.05) / 0.35, 0.0, 1.0)
				var tip := origin + Vector2(490, 208) * sc
				if pulse < 1.0:
					draw_arc(tip, u * 0.03 + pulse * u * 0.07, 0, TAU, 32, Color(1, 0.95, 0.7, 0.8 * (1.0 - pulse)), 3.0, true)

	func _subtitle(c: Vector2, u: float, t: float) -> void:
		var k: float = Splash._ease((t - 2.2) / 0.45)
		if k <= 0.0:
			return
		var f := UI.font_bold()
		var fs := int(u * 0.04)
		var text := "MİNİ OYUNLAR"
		var sz := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var pad := Vector2(u * 0.04, u * 0.014)
		var rect := Rect2(Vector2(c.x - sz.x / 2.0 - pad.x, c.y + u * 0.35 + (1.0 - k) * 12.0), sz + pad * 2.0)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(Splash.PINK, k)
		sb.set_corner_radius_all(int(rect.size.y / 2.0))
		sb.shadow_color = Color(0.3, 0.15, 0.2, 0.22 * k)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0, 4)
		sb.anti_aliasing = true
		draw_style_box(sb, rect)
		draw_string(f, Vector2(rect.position.x + pad.x, rect.position.y + pad.y + f.get_ascent(fs)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, k))

	func _heads(c: Vector2, u: float, t: float) -> void:
		var looks: Array = Plush.LOOKS
		var n := 5
		var gap := u * 0.095
		var y := size.y - u * 0.115
		for i in n:
			var k: float = Splash._ease((t - 1.7 - i * 0.22) / 0.35)
			if k <= 0.0:
				continue
			var l: Dictionary = looks[i]
			var p := Vector2(c.x + (i - (n - 1) / 2.0) * gap, y - sin(k * PI) * u * 0.02)
			_head(p, u * 0.034 * k, l.color)

	func _head(p: Vector2, r: float, col: Color) -> void:
		draw_circle(p + Vector2(-r * 0.62, -r * 0.82), r * 0.36, col.darkened(0.12))
		draw_circle(p + Vector2(r * 0.62, -r * 0.82), r * 0.36, col.darkened(0.12))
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
		# Dolu kısım: marka renkli ip parçaları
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
		# Ucundaki dönen yumak
		if k > 0.0:
			var tip := p + Vector2(fw, h / 2.0)
			var r := h * 1.15
			var col: Color = cols[(i - 1) % 4]
			draw_circle(tip + Vector2(0, r * 0.3), r, Color(0.3, 0.2, 0.15, 0.2))
			draw_circle(tip, r, col.darkened(0.2))
			draw_circle(tip, r * 0.9, col)
			for j in 3:
				draw_arc(tip, r * (0.3 + j * 0.22), t * 5.0 + j * 2.0, t * 5.0 + j * 2.0 + 2.0, 10, col.lightened(0.4), 1.5, true)
