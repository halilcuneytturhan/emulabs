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
var _finished := false


func _ready() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(UI.background())
	_logo = load("res://assets/logo_mark.png")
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
		_ring(center, u, t)
		_logo(center, u, t)
		_bar(vs, u, t)
		var out := clampf((t - (Splash.DURATION - Splash.FADE)) / Splash.FADE, 0.0, 1.0)
		var inn := 1.0 - clampf(t / 0.35, 0.0, 1.0)
		var veil := maxf(out, inn)
		if veil > 0.0:
			draw_rect(Rect2(Vector2.ZERO, vs), Color(0.96, 0.93, 0.85, veil))

	## Logo dosyası aynen çizilir; sadece yumuşakça büyüyerek gelir.
	func _logo(c: Vector2, u: float, t: float) -> void:
		var tex: Texture2D = splash._logo
		var h := u * 0.43
		var w := h * tex.get_width() / float(tex.get_height())
		var k: float = Splash._back((t - 0.15) / 0.6)
		var a := clampf((t - 0.1) / 0.3, 0.0, 1.0)
		var s := Vector2(w, h) * k
		draw_texture_rect(tex, Rect2(c - s / 2.0, s), false, Color(1, 1, 1, a))

	## Dönen halka: ip çizgisi + üstünde karakter başları ve oyun nesneleri.
	func _ring(c: Vector2, u: float, t: float) -> void:
		var R := u * 0.37
		var kk: float = Splash._ease((t - 0.2) / 0.8)
		var rr := R * kk
		var spin := t * 0.7 + (1.0 - kk) * 2.5
		# Kesikli ip halkası (marka renkleri)
		var cols := [Splash.PINK, Splash.BLUE, Splash.ORANGE, Splash.GREEN]
		var dashes := 48
		for i in dashes:
			var a0 := -spin * 0.6 + i * TAU / dashes
			var col: Color = cols[i % 4]
			draw_arc(c, rr, a0, a0 + TAU / dashes * 0.55, 6, Color(col, 0.75 * kk), u * 0.006, true)
		var looks: Array = Plush.LOOKS
		var n := 12
		for i in n:
			var k: float = Splash._back((t - 0.5 - i * 0.07) / 0.5)
			if k <= 0.0:
				continue
			var ang := spin + i * TAU / n - PI / 2.0
			var p := c + Vector2(cos(ang), sin(ang)) * rr
			var r := u * 0.052 * k
			var bob := sin(t * 2.4 + i) * u * 0.004
			p.y += bob
			if i % 12 in [0, 2, 5, 7, 10]:
				var idx := [0, 2, 5, 7, 10].find(i)
				_head(p, r, looks[idx % looks.size()].color)
			else:
				var ii := i - [0, 2, 5, 7, 10].filter(func(x): return x < i).size()
				_badge(p, r, Splash.ICONS[ii % Splash.ICONS.size()], cols[ii % 4])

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
