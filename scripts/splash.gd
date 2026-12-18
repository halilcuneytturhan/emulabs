class_name Splash
extends Node
## AÇILIŞ EKRANI: turuncu→erik gradyanı, yavaş dönen oyun ikonlu halka, yün
## dikişli EMU logosu (harfler sırayla belirir, üstteki kıvrım çizilir),
## alt yazı, ince ilerleme çubuğu ve tek tek beliren karakter kafaları.
## Bitince yumuşakça kararır ve `done` yayınlanır.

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
		var center := Vector2(vs.x / 2.0, vs.y * 0.44)
		_gradient(vs)
		_stars(vs, t)
		_ring(center, u, t)
		_logo(center, u, t)
		_subtitle(center, u, t)
		_heads(center, u, t)
		_bar(vs, u, t)
		# Çıkış kararması
		var out := clampf((t - (Splash.DURATION - Splash.FADE)) / Splash.FADE, 0.0, 1.0)
		if out > 0.0:
			draw_rect(Rect2(Vector2.ZERO, vs), Color(0.1, 0.05, 0.12, out))
		# Giriş
		var inn := 1.0 - clampf(t / 0.35, 0.0, 1.0)
		if inn > 0.0:
			draw_rect(Rect2(Vector2.ZERO, vs), Color(0.1, 0.05, 0.12, inn))

	func _gradient(vs: Vector2) -> void:
		var top := Color("d9602f")
		var mid := Color("b2403c")
		var bot := Color("56203f")
		var steps := 48
		for i in steps:
			var k := i / float(steps - 1)
			var c := top.lerp(mid, k * 2.0) if k < 0.5 else mid.lerp(bot, (k - 0.5) * 2.0)
			draw_rect(Rect2(0, vs.y * i / steps, vs.x, vs.y / steps + 1.0), c)

	func _stars(vs: Vector2, t: float) -> void:
		for s in splash._stars:
			var a := 0.25 + 0.35 * (0.5 + 0.5 * sin(t * s.sp + s.ph))
			draw_circle(s.p * vs, s.r, Color(1.0, 0.9, 0.7, a))

	func _ring(c: Vector2, u: float, t: float) -> void:
		var appear: float = Splash._ease(t / 0.9)
		var r := u * 0.37 * (0.88 + 0.12 * appear)
		var a := 0.22 * appear
		var col := Color(1.0, 0.8, 0.5, a)
		draw_arc(c, r, 0, TAU, 96, col, 2.0, true)
		draw_arc(c, r * 0.8, 0, TAU, 96, Color(col, a * 0.8), 1.5, true)
		var rot := t * 0.18
		for i in 36:
			var ang := rot + i * TAU / 36.0
			var d := Vector2(cos(ang), sin(ang))
			draw_line(c + d * r * 0.8, c + d * r, Color(col, a * (1.0 if i % 3 == 0 else 0.5)), 1.5, true)
		var n := 12
		for i in n:
			var g: Dictionary = MiniGames.LIST[i % MiniGames.LIST.size()]
			var ang := rot + i * TAU / n
			var p := c + Vector2(cos(ang), sin(ang)) * r * 0.9
			var tw := Splash._ease((t - 0.3 - i * 0.04) / 0.5)
			draw_circle(p, u * 0.036 * tw, Color(0.25, 0.08, 0.2, 0.25 * tw))
			Icons.draw(self, g.icon, p, u * 0.056 * tw, Color(g.color.lightened(0.3), 0.85 * tw))

	## EMU: pembe E, mavi M, turuncu U, yeşil kıvrım. Yün dikişi: koyu çerçeve,
	## taban renk, parlak şerit ve kısa çapraz dikiş çizgileri.
	func _stroke(pts: PackedVector2Array, col: Color, w: float, k := 1.0) -> void:
		if pts.size() < 2 or k <= 0.0:
			return
		var n := maxi(2, int(ceil(pts.size() * k)))
		var seg := pts.slice(0, mini(n, pts.size()))
		draw_polyline(seg, Color(0.2, 0.08, 0.15, 0.55), w + 8.0, true)
		draw_polyline(seg, col.darkened(0.25), w + 3.0, true)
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
		var k: float = Splash._ease((t - 1.0) / 0.5)
		if k <= 0.0:
			return
		var f := UI.font_bold()
		var fs := int(u * 0.056)
		var text := "Mini Oyunlar"
		var sz := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var pos := Vector2(c.x - sz.x / 2.0, c.y + u * 0.285 + (1.0 - k) * 14.0)
		draw_string_outline(f, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 10, Color(0.25, 0.08, 0.15, 0.8 * k))
		draw_string(f, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(GOLD, k))

	func _heads(c: Vector2, u: float, t: float) -> void:
		var looks: Array = Plush.LOOKS
		var n := 5
		var gap := u * 0.095
		var y := size.y - u * 0.165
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
		var w := u * 0.36
		var h := 5.0
		var p := Vector2(vs.x / 2.0 - w / 2.0, vs.y - u * 0.085)
		var k := clampf(t / (Splash.DURATION - 0.5), 0.0, 1.0)
		var a := Splash._ease(t / 0.6)
		draw_rect(Rect2(p, Vector2(w, h)), Color(1, 0.85, 0.6, 0.2 * a))
		draw_rect(Rect2(p, Vector2(w * k, h)), Color(GOLD, a))
