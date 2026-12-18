class_name HUDDraw
extends RefCounted
## Piksel sanatı arayüz çizim yardımcıları (joystick ve butonlar için).

## Piksel sanatı disk: düşük çözünürlüklü ızgarada hücre hücre çizilir.
## renkler: outline, edge, body, shade, light, base (alt kalınlık)
static func disc(ci: CanvasItem, center: Vector2, radius: float, cols: Dictionary,
		cells := 14, dotted := false, depth := 2) -> void:
	var u := radius / cells
	var origin := center - Vector2(cells, cells) * u
	# Alt kalınlık (3D buton hissi)
	for gy in cells * 2:
		for gx in cells * 2:
			var p := Vector2(gx - cells + 0.5, gy - cells + 0.5)
			if p.length() / cells <= 1.0:
				ci.draw_rect(Rect2(origin + Vector2(gx, gy + depth) * u, Vector2(u, u) + Vector2(0.6, 0.6)), cols.base)
	for gy in cells * 2:
		for gx in cells * 2:
			var p := Vector2(gx - cells + 0.5, gy - cells + 0.5)
			var d := p.length() / cells
			if d > 1.0:
				continue
			var c: Color
			if d > 0.88:
				c = cols.outline
			elif d > 0.76:
				c = cols.edge
				if dotted and (gx + gy) % 3 == 0:
					c = Color(1, 1, 1, 0.95)
			else:
				var lit := (p / cells).dot(Vector2(-0.7, -0.7))
				c = cols.body
				if lit > 0.42 and d < 0.62:
					c = cols.light
				elif lit < -0.3:
					c = cols.shade
			ci.draw_rect(Rect2(origin + Vector2(gx, gy) * u, Vector2(u, u) + Vector2(0.6, 0.6)), c)


static func palette(name: String) -> Dictionary:
	var base: Color = {
		"gold": Color("f2b630"), "green": Color("3fbf7f"), "red": Color("e0524f"),
		"blue": Color("3f6fd8"), "olive": Color("5d7444"),
	}[name]
	return {
		"outline": Color("1f1424"), "edge": base.darkened(0.35), "body": base,
		"shade": base.darkened(0.18), "light": base.lightened(0.35), "base": base.darkened(0.6),
	}


static func text(ci: CanvasItem, text: String, center: Vector2, fs: int, color := Color.WHITE) -> void:
	var font := UI.font()
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := center + Vector2(-w / 2.0, fs * 0.35)
	ci.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, max(6, fs / 3), Color("1f1424"))
	ci.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)


