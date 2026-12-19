class_name Icons
extends RefCounted
## Marka stili vektör ikonlar (yuvarlak uçlu, kalın çizgi). Pixel emote'lar
## ayrı; menü/HUD ikonları burada çizilir.


static func draw(ci: CanvasItem, name: String, c: Vector2, s: float, col: Color) -> void:
	var w := s * 0.13   # çizgi kalınlığı
	match name:
		"play":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.28, -s * 0.36), c + Vector2(s * 0.38, 0), c + Vector2(-s * 0.28, s * 0.36)]), col)
		"grid":
			for x in [-1, 1]:
				for y in [-1, 1]:
					_rrect(ci, Rect2(c + Vector2(x * s * 0.22 - s * 0.17, y * s * 0.22 - s * 0.17), Vector2(s * 0.34, s * 0.34)), s * 0.08, col)
		"bag":
			# Alışveriş arabası (eski çanta kilide benziyordu)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-s * 0.44, -s * 0.34), c + Vector2(-s * 0.3, -s * 0.34), c + Vector2(-s * 0.16, s * 0.15), c + Vector2(s * 0.3, s * 0.15)]), col, w * 0.75, true)
			ci.draw_circle(c + Vector2(-s * 0.44, -s * 0.34), w * 0.37, col)
			ci.draw_circle(c + Vector2(s * 0.3, s * 0.15), w * 0.37, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.25, -s * 0.22), c + Vector2(s * 0.44, -s * 0.22), c + Vector2(s * 0.33, s * 0.06), c + Vector2(-s * 0.17, s * 0.06)]), col)
			ci.draw_circle(c + Vector2(-s * 0.1, s * 0.32), s * 0.085, col)
			ci.draw_circle(c + Vector2(s * 0.24, s * 0.32), s * 0.085, col)
		"home":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.42), c + Vector2(s * 0.42, -s * 0.04), c + Vector2(-s * 0.42, -s * 0.04)]), col)
			_rrect(ci, Rect2(c + Vector2(-s * 0.3, -s * 0.1), Vector2(s * 0.6, s * 0.48)), s * 0.06, col)
		"person":
			ci.draw_circle(c + Vector2(0, -s * 0.16), s * 0.19, col)
			ci.draw_arc(c + Vector2(0, s * 0.42), s * 0.32, PI + 0.15, TAU - 0.15, 20, col, s * 0.2, true)
		"gear":
			for i in 8:
				var a := i * TAU / 8.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * s * 0.2, c + Vector2(cos(a), sin(a)) * s * 0.42, col, s * 0.16, true)
			ci.draw_circle(c, s * 0.3, col)
			ci.draw_circle(c, s * 0.12, Color(1, 1, 1, 0.9))
		"close":
			ci.draw_line(c + Vector2(-s, -s) * 0.28, c + Vector2(s, s) * 0.28, col, w * 1.3, true)
			ci.draw_line(c + Vector2(s, -s) * 0.28, c + Vector2(-s, s) * 0.28, col, w * 1.3, true)
		"note":
			ci.draw_circle(c + Vector2(-s * 0.2, s * 0.26), s * 0.13, col)
			ci.draw_circle(c + Vector2(s * 0.22, s * 0.18), s * 0.13, col)
			ci.draw_line(c + Vector2(-s * 0.11, s * 0.26), c + Vector2(-s * 0.11, -s * 0.3), col, s * 0.07, true)
			ci.draw_line(c + Vector2(s * 0.31, s * 0.18), c + Vector2(s * 0.31, -s * 0.38), col, s * 0.07, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.145, -s * 0.32), c + Vector2(s * 0.345, -s * 0.42), c + Vector2(s * 0.345, -s * 0.24), c + Vector2(-s * 0.145, -s * 0.14)]), col)
		"check":
			var cw := s * 0.17
			var cp := PackedVector2Array([c + Vector2(-s * 0.32, s * 0.02), c + Vector2(-s * 0.08, s * 0.26), c + Vector2(s * 0.34, -s * 0.22)])
			ci.draw_polyline(cp, col, cw, true)
			for q in cp:
				ci.draw_circle(q, cw / 2.0, col)
		"left", "right":
			var d := -1.0 if name == "left" else 1.0
			ci.draw_polyline(PackedVector2Array([c + Vector2(-d * s * 0.12, -s * 0.3), c + Vector2(d * s * 0.16, 0), c + Vector2(-d * s * 0.12, s * 0.3)]), col, w * 1.3, true)
		"pause":
			_rrect(ci, Rect2(c + Vector2(-s * 0.26, -s * 0.3), Vector2(s * 0.18, s * 0.6)), s * 0.05, col)
			_rrect(ci, Rect2(c + Vector2(s * 0.08, -s * 0.3), Vector2(s * 0.18, s * 0.6)), s * 0.05, col)
		"jump":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.4), c + Vector2(s * 0.34, -s * 0.02), c + Vector2(-s * 0.34, -s * 0.02)]), col)
			_rrect(ci, Rect2(c + Vector2(-s * 0.12, -s * 0.06), Vector2(s * 0.24, s * 0.3)), s * 0.04, col)
			_rrect(ci, Rect2(c + Vector2(-s * 0.3, s * 0.3), Vector2(s * 0.6, s * 0.1)), s * 0.05, col)
		"spear":
			ci.draw_line(c + Vector2(-s * 0.34, s * 0.34), c + Vector2(s * 0.2, -s * 0.2), col, w, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.4, -s * 0.4), c + Vector2(s * 0.06, -s * 0.26), c + Vector2(s * 0.26, -s * 0.06)]), col)
		"bolt":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.08, -s * 0.44), c + Vector2(-s * 0.26, s * 0.06), c + Vector2(-s * 0.02, s * 0.06),
				c + Vector2(-s * 0.1, s * 0.44), c + Vector2(s * 0.26, -s * 0.08), c + Vector2(s * 0.02, -s * 0.08)]), col)
		"star":
			var pts := PackedVector2Array()
			for i in 10:
				var a := -PI / 2 + i * PI / 5.0
				var r := s * (0.42 if i % 2 == 0 else 0.18)
				pts.append(c + Vector2(cos(a), sin(a)) * r)
			ci.draw_colored_polygon(pts, col)
		"target":
			ci.draw_arc(c, s * 0.34, 0, TAU, 28, col, w, true)
			ci.draw_circle(c, s * 0.12, col)
			for a in [0.0, PI / 2, PI, PI * 1.5]:
				ci.draw_line(c + Vector2(cos(a), sin(a)) * s * 0.34, c + Vector2(cos(a), sin(a)) * s * 0.46, col, w, true)
		"gem":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.36, -s * 0.12), c + Vector2(-s * 0.18, -s * 0.34), c + Vector2(s * 0.18, -s * 0.34),
				c + Vector2(s * 0.36, -s * 0.12), c + Vector2(0, s * 0.38)]), col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.18, -s * 0.34), c + Vector2(s * 0.18, -s * 0.34), c + Vector2(0, -s * 0.12)]), col.lightened(0.45))
		"trophy":
			ci.draw_arc(c + Vector2(0, -s * 0.12), s * 0.26, 0, PI, 16, col, s * 0.24, true)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.3, -s * 0.34), Vector2(s * 0.6, s * 0.18)), col)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.06, s * 0.1), Vector2(s * 0.12, s * 0.2)), col)
			_rrect(ci, Rect2(c + Vector2(-s * 0.24, s * 0.28), Vector2(s * 0.48, s * 0.12)), s * 0.04, col)
		"sound":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.36, -s * 0.12), c + Vector2(-s * 0.16, -s * 0.12), c + Vector2(s * 0.06, -s * 0.34),
				c + Vector2(s * 0.06, s * 0.34), c + Vector2(-s * 0.16, s * 0.12), c + Vector2(-s * 0.36, s * 0.12)]), col)
			ci.draw_arc(c + Vector2(s * 0.08, 0), s * 0.2, -0.9, 0.9, 12, col, w * 0.8, true)
			ci.draw_arc(c + Vector2(s * 0.08, 0), s * 0.34, -0.9, 0.9, 12, col, w * 0.8, true)
		"vibrate":
			_rrect(ci, Rect2(c + Vector2(-s * 0.16, -s * 0.34), Vector2(s * 0.32, s * 0.68)), s * 0.07, col)
			for d in [-1.0, 1.0]:
				ci.draw_line(c + Vector2(d * s * 0.28, -s * 0.16), c + Vector2(d * s * 0.28, s * 0.16), col, w * 0.7, true)
				ci.draw_line(c + Vector2(d * s * 0.4, -s * 0.1), c + Vector2(d * s * 0.4, s * 0.1), col, w * 0.7, true)
		"shield":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.32, -s * 0.34), c + Vector2(s * 0.32, -s * 0.34), c + Vector2(s * 0.3, s * 0.06),
				c + Vector2(0, s * 0.42), c + Vector2(-s * 0.3, s * 0.06)]), col)
		"scissors":
			ci.draw_arc(c + Vector2(-s * 0.2, s * 0.24), s * 0.12, 0, TAU, 14, col, w * 0.8, true)
			ci.draw_arc(c + Vector2(s * 0.2, s * 0.24), s * 0.12, 0, TAU, 14, col, w * 0.8, true)
			ci.draw_line(c + Vector2(-s * 0.12, s * 0.14), c + Vector2(s * 0.24, -s * 0.4), col, w, true)
			ci.draw_line(c + Vector2(s * 0.12, s * 0.14), c + Vector2(-s * 0.24, -s * 0.4), col, w, true)
		"ball":
			ci.draw_arc(c, s * 0.36, 0, TAU, 32, col, w, true)
			var pent := PackedVector2Array()
			for i in 5:
				var a := -PI / 2 + i * TAU / 5.0
				pent.append(c + Vector2(cos(a), sin(a)) * s * 0.14)
			ci.draw_colored_polygon(pent, col)
			for i in 5:
				var a := -PI / 2 + i * TAU / 5.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * s * 0.14, c + Vector2(cos(a), sin(a)) * s * 0.34, col, w * 0.6, true)
		"flag":
			ci.draw_line(c + Vector2(-s * 0.26, -s * 0.4), c + Vector2(-s * 0.26, s * 0.42), col, w, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.22, -s * 0.4), c + Vector2(s * 0.36, -s * 0.24), c + Vector2(-s * 0.22, -s * 0.06)]), col)
		"tower":
			for i in 3:
				ci.draw_circle(c + Vector2(0, s * 0.28 - i * s * 0.26), s * (0.2 - i * 0.03), col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.12, -s * 0.36), c + Vector2(0, -s * 0.48), c + Vector2(s * 0.12, -s * 0.36)]), col)
		"pins":
			for i in 3:
				var px := (i - 1) * s * 0.26
				ci.draw_circle(c + Vector2(px, -s * 0.2 + absf(i - 1) * s * 0.0), s * 0.1, col)
				_rrect(ci, Rect2(c + Vector2(px - s * 0.09, -s * 0.12), Vector2(s * 0.18, s * 0.34)), s * 0.07, col)
			ci.draw_circle(c + Vector2(0, s * 0.36), s * 0.14, col)
		"rope":
			ci.draw_arc(c + Vector2(0, -s * 0.05), s * 0.36, 0.1, PI - 0.1, 20, col, w, true)
			ci.draw_circle(c + Vector2(-s * 0.36, -s * 0.02), s * 0.09, col)
			ci.draw_circle(c + Vector2(s * 0.36, -s * 0.02), s * 0.09, col)
			ci.draw_circle(c + Vector2(0, -s * 0.34), s * 0.09, col)
		"stack":
			_rrect(ci, Rect2(c + Vector2(-s * 0.34, s * 0.16), Vector2(s * 0.68, s * 0.2)), s * 0.05, col)
			_rrect(ci, Rect2(c + Vector2(-s * 0.26, -s * 0.07), Vector2(s * 0.52, s * 0.2)), s * 0.05, col)
			_rrect(ci, Rect2(c + Vector2(-s * 0.16, -s * 0.3), Vector2(s * 0.32, s * 0.2)), s * 0.05, col)
		"hide":
			ci.draw_arc(c, s * 0.38, PI + 0.2, TAU - 0.2, 20, col, w, true)
			ci.draw_circle(c + Vector2(0, s * 0.02), s * 0.13, col)
			ci.draw_line(c + Vector2(-s * 0.4, s * 0.3), c + Vector2(s * 0.4, s * 0.3), col, w, true)
		"wool":
			ci.draw_circle(c, s * 0.34, col)
			ci.draw_arc(c, s * 0.2, 0.3, 4.2, 16, Color(1, 1, 1, 0.8), w * 0.6, true)
			ci.draw_arc(c + Vector2(s * 0.04, 0), s * 0.3, 2.0, 5.2, 16, Color(1, 1, 1, 0.6), w * 0.5, true)
		"memory":
			for x in [-1, 1]:
				for y in [-1, 1]:
					ci.draw_circle(c + Vector2(x * s * 0.2, y * s * 0.2), s * (0.15 if x * y > 0 else 0.1), col)
		_:
			ci.draw_circle(c, s * 0.3, col)


static func _rrect(ci: CanvasItem, r: Rect2, rad: float, col: Color) -> void:
	ci.draw_rect(Rect2(r.position + Vector2(rad, 0), r.size - Vector2(rad * 2, 0)), col)
	ci.draw_rect(Rect2(r.position + Vector2(0, rad), r.size - Vector2(0, rad * 2)), col)
	for p in [r.position + Vector2(rad, rad), r.position + Vector2(r.size.x - rad, rad),
			r.position + Vector2(rad, r.size.y - rad), r.position + r.size - Vector2(rad, rad)]:
		ci.draw_circle(p, rad, col)


## İkonu gösteren basit Control.
class View extends Control:
	var icon := ""
	var color := Color.WHITE

	func _init(p_icon: String, p_size: float, p_color := Color.WHITE) -> void:
		icon = p_icon
		color = p_color
		custom_minimum_size = Vector2(p_size, p_size)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		Icons.draw(self, icon, size / 2.0, minf(size.x, size.y), color)
