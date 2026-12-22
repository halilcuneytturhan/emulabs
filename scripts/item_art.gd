extends RefCounted
## Mağaza ürünlerinin çizimi. Şekiller SVG olarak yazılır, bir kez yüksek
## çözünürlükte resme çevrilir: kenarlar pürüzsüz ve her ekranda net durur.

const SPAN := 136.0       ## çizim karesi, merkez (0,0)
const PIXELS := 3.0       ## birim başına piksel (telefon ekranında da net)

static var _cache := {}


static func texture(it: Dictionary) -> Texture2D:
	if not _cache.has(it.id):
		var img := Image.new()
		if img.load_svg_from_string(svg(it), PIXELS) != OK:
			return null
		img.generate_mipmaps()
		_cache[it.id] = ImageTexture.create_from_image(img)
	return _cache[it.id]


static func svg(it: Dictionary) -> String:
	var c1: Color = it.c1
	var c2: Color = it.c2
	var defs := ""
	defs += _grad("a", _lit(c1, 0.24), _dim(c1, 0.16))
	defs += _grad("b", _lit(c2, 0.22), _dim(c2, 0.14))
	defs += _grad("d", _dim(c1, 0.12), _dim(c1, 0.42))
	defs += "<radialGradient id='p' cx='0.36' cy='0.32' r='0.75'><stop offset='0' stop-color='#ffffff'/><stop offset='0.45' stop-color='%s'/><stop offset='1' stop-color='%s'/></radialGradient>" % [_h(c1), _h(_dim(c1, 0.25))]
	defs += "<radialGradient id='q' cx='0.38' cy='0.32' r='0.75'><stop offset='0' stop-color='%s'/><stop offset='1' stop-color='%s'/></radialGradient>" % [_h(_lit(c2, 0.35)), _h(_dim(c2, 0.2))]
	var body := ""
	match it.slot:
		"hat": body = _hat(it, c1, c2)
		"glasses": body = _glasses(it, c1, c2)
		"necklace": body = _necklace(it, c1, c2)
		"watch": body = _watch(it, c1, c2)
		"shoes": body = _shoe(it, c1, c2)
	return "<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d' viewBox='%d %d %d %d'><defs>%s</defs><g stroke-linejoin='round' stroke-linecap='round'>%s</g></svg>" % [SPAN, SPAN, -SPAN / 2, -SPAN / 2, SPAN, SPAN, defs, body]


# ------------------------------------------------------------ yardımcılar

static func _h(c: Color) -> String:
	return "#" + c.to_html(false)


static func _lit(c: Color, k: float) -> Color:
	return c.lerp(Color.WHITE, k)


static func _dim(c: Color, k: float) -> Color:
	return c.lerp(Color("1c1530"), k)


static func _grad(id: String, top: Color, bottom: Color) -> String:
	return "<linearGradient id='%s' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='%s'/><stop offset='1' stop-color='%s'/></linearGradient>" % [id, _h(top), _h(bottom)]


## Dış çizgi: ürünün koyu tonu (siyah ürünlerde de kenar okunur).
static func _edge(c: Color) -> String:
	return _h(_dim(c, 0.5))


static func _path(d: String, fill: String, line := "none", w := 0.0, extra := "") -> String:
	return "<path d='%s' fill='%s' stroke='%s' stroke-width='%.2f' %s/>" % [d, fill, line, w, extra]


static func _dot(x: float, y: float, r: float, fill: String, line := "none", w := 0.0, extra := "") -> String:
	return "<circle cx='%.2f' cy='%.2f' r='%.2f' fill='%s' stroke='%s' stroke-width='%.2f' %s/>" % [x, y, r, fill, line, w, extra]


static func _rect(x: float, y: float, w: float, h: float, r: float, fill: String, line := "none", lw := 0.0, extra := "") -> String:
	return "<rect x='%.2f' y='%.2f' width='%.2f' height='%.2f' rx='%.2f' fill='%s' stroke='%s' stroke-width='%.2f' %s/>" % [x, y, w, h, r, fill, line, lw, extra]


static func _seg(x1: float, y1: float, x2: float, y2: float, col: String, w: float, extra := "") -> String:
	return "<path d='M%.2f %.2f L%.2f %.2f' fill='none' stroke='%s' stroke-width='%.2f' %s/>" % [x1, y1, x2, y2, col, w, extra]


## Beş köşeli yıldız.
static func _star(x: float, y: float, r: float) -> String:
	var d := ""
	for k in 10:
		var p := Vector2.UP.rotated(TAU * k / 10.0) * (r if k % 2 == 0 else r * 0.5)
		d += "%s%.2f %.2f " % ["M" if k == 0 else "L", x + p.x, y + p.y]
	return d + "Z"


const SHINE := "opacity='0.38'"
const STITCH := "stroke-dasharray='3.2 3.6' opacity='0.75'"


# ------------------------------------------------------------ şapkalar

static func _hat(it: Dictionary, c1: Color, c2: Color) -> String:
	var e1 := _edge(c1)
	var e2 := _edge(c2)
	var s := ""
	match Shop.kind(it):
		"tac":
			# Kadife astar, altın taç, taşlar
			s += _path("M-38 12 Q-34 -18 0 -20 Q34 -18 38 12 Z", "url(#b)", e2, 2)
			s += _path("M-43 22 L-47 -17 Q-34 -8 -26 2 Q-14 -8 0 -27 Q14 -8 26 2 Q34 -8 47 -17 L43 22 Q0 30 -43 22 Z", "url(#a)", e1, 2.4)
			s += _path("M-40 8 Q0 17 40 8", "none", _h(_lit(c1, 0.55)), 2, "opacity='0.8'")
			for p in [[-47, -19, 4.6], [0, -29, 5.6], [47, -19, 4.6]]:
				s += _dot(p[0], p[1], p[2], "url(#q)", e1, 1.8)
				s += _dot(p[0] - 1.4, p[1] - 1.6, 1.3, "#ffffff", "none", 0, "opacity='0.8'")
			s += _path("M0 9 L7 16 L0 23 L-7 16 Z", "url(#b)", e1, 1.6)
			s += _path("M0 9 L3 15 L0 17 L-5 15 Z", "#ffffff", "none", 0, SHINE)
			for x: float in [-24.0, 24.0]:
				s += _dot(x, 14.5, 4.2, "#fff6e6", e1, 1.5)
				s += _dot(x - 1.2, 13.2, 1.2, "#ffffff")
		"beyzbol":
			s += _path("M-46 15 C-47 -10 -30 -27 -7 -27 C17 -27 33 -11 33 13 Q-6 22 -46 15 Z", "url(#a)", e1, 2.4)
			s += _path("M-7 -26 C-19 -14 -22 2 -21 18 M-7 -26 C8 -14 12 0 12 17", "none", e1, 1.4, "opacity='0.55'")
			s += _path("M-38 2 C-35 -10 -27 -18 -17 -21", "none", "#ffffff", 3.4, SHINE)
			s += _path("M3 13 C18 6 43 7 55 16 Q58 20 53 21 C38 18 20 19 3 22 Q-7 20 3 13 Z", "url(#d)", e1, 2.2)
			s += _path("M8 15.5 C22 11 38 11.5 49 17", "none", _h(_lit(c1, 0.5)), 1.4, STITCH)
			s += _dot(-7, -27.5, 3.4, "url(#a)", e1, 1.6)
			s += _dot(-4, -5, 10.5, "url(#b)", e2, 1.6)
			s += _path("M-4 -11.5 L-2.1 -7.4 L2.4 -6.9 L-1 -3.9 L0 0.6 L-4 -1.7 L-8 0.6 L-7 -3.9 L-10.4 -6.9 L-5.9 -7.4 Z", "url(#a)")
		"fotr":
			s += "<ellipse cx='0' cy='17' rx='57' ry='10.5' fill='url(#d)' stroke='%s' stroke-width='2.4'/>" % e1
			s += "<ellipse cx='0' cy='14.5' rx='52' ry='7.6' fill='url(#a)'/>"
			s += _path("M-33 15 C-34 -4 -31 -30 -17 -31 C-9 -31 -7 -25 0 -25 C7 -25 9 -31 17 -31 C31 -30 34 -4 33 15 Q0 23 -33 15 Z", "url(#a)", e1, 2.4)
			s += _path("M0 -24 C-3 -16 -3 -10 -1 -4", "none", e1, 1.8, "opacity='0.5'")
			s += _path("M-27 -3 C-27 -14 -24 -23 -19 -25", "none", "#ffffff", 3.4, "opacity='0.28'")
			s += _path("M-33.6 3 Q0 11 33.6 3 L33.2 14 Q0 22 -33.2 14 Z", "url(#b)", e2, 1.8)
			s += _path("M20 6 L31 2 L30 17 L20 13 L10 18 L10 5 Z", "url(#b)", e2, 1.6)
			s += _dot(20.2, 9.6, 2.8, "url(#q)", e2, 1.3)
		"kasket":
			s += "<clipPath id='k'><path d='M-40 16 C-50 4 -36 -18 -8 -24 C18 -28 42 -14 43 14 Q4 24 -40 16 Z'/></clipPath>"
			s += _path("M-40 16 C-50 4 -36 -18 -8 -24 C18 -28 42 -14 43 14 Q4 24 -40 16 Z", "url(#a)", e1, 2.4)
			var plaid := ""
			for x in range(-60, 70, 15):
				plaid += _seg(x, -30, x + 14, 26, _h(c2), 2.6, "opacity='0.5'")
			for y in range(-22, 24, 12):
				plaid += _path("M-52 %d Q0 %d 50 %d" % [y + 5, y - 5, y + 3], "none", _h(c2), 2.2, "opacity='0.42'")
			s += "<g clip-path='url(#k)'>%s</g>" % plaid
			s += _path("M-40 16 C-50 4 -36 -18 -8 -24 C18 -28 42 -14 43 14 Q4 24 -40 16 Z", "none", e1, 2.4)
			s += _path("M-31 -2 C-25 -12 -16 -17 -6 -19", "none", "#ffffff", 3.2, SHINE)
			s += _path("M-57 24 C-54 13 -36 9 -10 15 Q-4 17 -8 21 C-26 19 -42 22 -54 27 Q-58 27 -57 24 Z", "url(#b)", e2, 2.2)
			s += _dot(-4, -24.5, 4, "url(#q)", e2, 1.6)
		"sihir":
			s += "<ellipse cx='0' cy='17' rx='57' ry='10.5' fill='url(#d)' stroke='%s' stroke-width='2.4'/>" % e1
			s += "<ellipse cx='0' cy='14.5' rx='52' ry='7.6' fill='url(#a)'/>"
			s += _path("M-33 15 C-22 0 -14 -20 -4 -39 Q1 -46 6 -39 C15 -20 23 0 33 15 Q0 23 -33 15 Z", "url(#a)", e1, 2.4)
			s += _path("M-19 0 C-14 -10 -9 -21 -4 -31", "none", "#ffffff", 3.4, "opacity='0.28'")
			s += _path("M-29.5 9 Q0 17 29.5 9 L33 15 Q0 23 -33 15 Z", "url(#b)", e2, 1.8)
			for p in [[1, -5, 7.5], [-11, 2.5, 4], [13, 1, 4.5], [3, -23, 4.5]]:
				s += _path(_star(p[0], p[1], p[2]), "url(#b)", e2, 1.1)
			s += _dot(1, -42, 4.6, "url(#q)", e2, 1.6)
		"silindir":
			s += "<ellipse cx='0' cy='17' rx='57' ry='10.5' fill='url(#d)' stroke='%s' stroke-width='2.4'/>" % e1
			s += "<ellipse cx='0' cy='14.5' rx='52' ry='7.6' fill='url(#a)'/>"
			s += _path("M-31 15 L-36 -33 L36 -33 L31 15 Q0 23 -31 15 Z", "url(#a)", e1, 2.4)
			s += "<ellipse cx='0' cy='-33' rx='36' ry='7' fill='%s' stroke='%s' stroke-width='2.2'/>" % [_h(_lit(c1, 0.18)), e1]
			s += _path("M-28 -20 L-26 -2", "none", "#ffffff", 3.4, "opacity='0.28'")
			s += _path("M-32.6 0 Q0 8 32.6 0 L31.2 14 Q0 22 -31.2 14 Z", "url(#b)", e2, 1.8)
			s += _dot(0, 11.5, 5.2, "#ffc93c", e2, 1.6)
			s += _dot(-1.5, 9.8, 1.5, "#ffffff", "none", 0, "opacity='0.8'")
		"kulaklik":
			s += _path("M-38 8 C-40 -30 40 -30 38 8", "none", e1, 11)
			s += _path("M-38 8 C-40 -30 40 -30 38 8", "none", "url(#a)", 7)
			s += _path("M-28 -14 C-20 -24 -8 -27 2 -27", "none", "#ffffff", 2.4, SHINE)
			for q: float in [-1.0, 1.0]:
				s += _rect(q * 40 - 13, -4, 26, 34, 12, "url(#a)", e1, 2.4)
				s += _rect(q * 40 - 8 - q * 6, 1, 16, 24, 8, "url(#q)", e2, 1.6)
				s += _path("M%.1f 2 L%.1f 12" % [q * 40 - 7, q * 40 - 7], "none", "#ffffff", 2.4, SHINE)
		"cicek":
			s += "<ellipse cx='0' cy='8' rx='46' ry='14' fill='none' stroke='#2f7d48' stroke-width='9'/>"
			s += "<ellipse cx='0' cy='8' rx='46' ry='14' fill='none' stroke='#4caf6a' stroke-width='5.4'/>"
			for k in 7:
				var a := PI + PI * k / 6.0
				var p := Vector2(cos(a) * 44.0, 8 + sin(a) * 13.0 - 4)
				for q in 5:
					var b := TAU * q / 5.0
					s += _dot(p.x + cos(b) * 6.4, p.y + sin(b) * 6.4, 5.4, "url(#a)", e1, 1.3)
				s += _dot(p.x, p.y, 4, "url(#q)", e2, 1.1)
		"boynuz":
			for q: float in [-1.0, 1.0]:
				s += _path("M%.1f 4 C%.1f 5 %.1f -12 %.1f -37 C%.1f -23 %.1f -15 %.1f -13 Z" % [q * 32, q * 54, q * 60, q * 52, q * 47, q * 40, q * 28], "url(#b)", e2, 2.2)
				s += _path("M%.1f -1 Q%.1f -6 %.1f -19" % [q * 40, q * 49, q * 51], "none", e2, 1.4, "opacity='0.4'")
			s += _path("M-36 12 C-38 -14 -22 -29 0 -29 C22 -29 38 -14 36 12 Z", "url(#a)", e1, 2.4)
			s += _path("M-5 -28 L-5 8 M5 -28 L5 8", "none", e1, 1.5, "opacity='0.5'")
			s += _path("M-28 -4 C-25 -13 -19 -19 -12 -22", "none", "#ffffff", 3.6, "opacity='0.55'")
			s += _rect(-41, 7, 82, 15, 7, "#ffc93c", "#8a5a14", 2.2)
			for x: float in [-28.0, -14.0, 0.0, 14.0, 28.0]:
				s += _dot(x, 14.5, 2.6, "#fff3c4", "#8a5a14", 1.1)
		_:
			# Ponponlu bere: örgü çizgileri + kıvrık kenar
			s += "<clipPath id='k'><path d='M-39 12 C-41 -13 -24 -27 0 -27 C24 -27 41 -13 39 12 Z'/></clipPath>"
			s += _path("M-39 12 C-41 -13 -24 -27 0 -27 C24 -27 41 -13 39 12 Z", "url(#a)", e1, 2.4)
			var ribs := ""
			for k in 7:
				var u := (k - 3) / 3.5
				ribs += _path("M%.1f -28 Q%.1f -10 %.1f 14" % [u * 12.0, u * 40.0, u * 38.0], "none", e1, 1.7, "opacity='0.35'")
			s += "<g clip-path='url(#k)'>%s</g>" % ribs
			s += _path("M-30 -3 C-27 -13 -20 -19 -12 -21", "none", "#ffffff", 3.6, SHINE)
			s += _rect(-43, 8, 86, 17, 8.5, "url(#d)", e1, 2.4)
			for k in 11:
				var x := -35.0 + k * 7.0
				s += _seg(x, 11.5, x, 21.5, _h(_lit(c1, 0.35)), 2.0, "opacity='0.55'")
			for k in 9:
				var a := TAU * k / 9.0
				s += _dot(cos(a) * 7.6, -31 + sin(a) * 6.6, 5.2, "url(#q)", e2, 1.8)
			s += _dot(0, -31, 9.6, "url(#q)")
			s += _path("M-6 -33 Q-4 -38 1 -38 M-2 -28 Q2 -32 7 -31", "none", "#ffffff", 1.8, "opacity='0.6'")
	return s


# ------------------------------------------------------------ gözlükler

static func _glasses(it: Dictionary, c1: Color, c2: Color) -> String:
	var e1 := _edge(c1)
	var s := ""
	if Shop.kind(it) == "kayak":   # kar gözlüğü: kalın bant, tek yuvarlak cam
		s += _rect(-60, -9, 120, 16, 6, "url(#a)", e1, 2.2)
		s += _rect(-48, -24, 96, 46, 22, "url(#a)", e1, 2.6)
		s += _rect(-41, -17, 82, 32, 15, "url(#b)", e1, 1.6)
		s += _path("M-30 10 L-14 -12 L-4 -12 L-20 12 Z M8 10 L20 -12 L26 -12 L14 12 Z", "#ffffff", "none", 0, "opacity='0.42'")
		return s
	if Shop.kind(it) == "vizor":   # tek parça cam, sapı bant
		s += _path("M-46 -8 L-55 -5 L-55 6 L-45 6 Z M46 -8 L55 -5 L55 6 L45 6 Z", "url(#a)", e1, 2.2)
		var v := "M-46 -15 Q0 -23 46 -15 Q52 3 41 15 Q22 20 9 9 Q0 3 -9 9 Q-22 20 -41 15 Q-52 3 -46 -15 Z"
		s += _path(v, "url(#b)", e1, 7.6) + _path(v, "url(#b)", _h(_lit(c1, 0.12)), 4.4)
		s += _path("M-36 9 L-24 -13 L-13 -14 L-26 12 Z M20 8 L30 -13 L35 -13 L25 12 Z", "#ffffff", "none", 0, "opacity='0.45'")
		return s
	# Saplar
	for q: float in [-1.0, 1.0]:
		s += _path("M%.1f -6 Q%.1f -12 %.1f -2" % [q * 46, q * 54, q * 55], "none", e1, 6.2)
		s += _path("M%.1f -6 Q%.1f -12 %.1f -2" % [q * 46, q * 54, q * 55], "none", _h(c1), 3.4)
	match Shop.kind(it):
		"kalp":
			s += _path("M-9 -4 Q0 -11 9 -4", "none", e1, 7.4) + _path("M-9 -4 Q0 -11 9 -4", "none", _h(c1), 4.4)
			for x: float in [-27.0, 27.0]:
				var heart := "M%.1f 21 C%.1f 9 %.1f 1 %.1f -8 C%.1f -20 %.1f -22 %.1f -11 C%.1f -22 %.1f -20 %.1f -8 C%.1f 1 %.1f 9 %.1f 21 Z"
				s += _path(heart % [x, x - 15, x - 23, x - 22, x - 20, x - 4, x, x + 4, x + 20, x + 22, x + 23, x + 15, x], "url(#a)", e1, 2.2)
				s += _path(heart % [x, x - 15, x - 23, x - 22, x - 20, x - 4, x, x + 4, x + 20, x + 22, x + 23, x + 15, x], "url(#b)", e1, 1.6, "transform='translate(%.2f 0) scale(0.72) translate(%.2f 0)'" % [x, -x])
				s += _path("M%.1f -3 Q%.1f -11 %.1f -11" % [x - 12, x - 11, x - 6], "none", "#ffffff", 3, "opacity='0.7'")
		"yildiz":
			s += _path("M-9 -4 Q0 -9 9 -4", "none", e1, 7.4) + _path("M-9 -4 Q0 -9 9 -4", "none", _h(c1), 4.4)
			for x: float in [-27.0, 27.0]:
				s += _path(_star(x, 1, 23), "url(#a)", e1, 2.4)
				s += _path(_star(x, 1, 14.5), "url(#b)", e1, 1.4)
				s += _path("M%.1f 3 L%.1f -5" % [x - 5, x - 1], "none", "#ffffff", 2.6, "opacity='0.7'")
		"kalin":
			s += _path("M-7 -6 Q0 -10 7 -6", "none", e1, 9.4) + _path("M-7 -6 Q0 -10 7 -6", "none", _h(c1), 6.4)
			for x: float in [-27.0, 27.0]:
				s += _rect(x - 23, -19, 46, 37, 12, "url(#a)", e1, 2.2)
				s += _rect(x - 16, -12, 32, 23.5, 7.5, "url(#b)", e1, 1.4)
				s += _path("M%.1f 8 L%.1f -9 L%.1f -9 L%.1f 8 Z" % [x - 11, x - 1, x + 6, x - 4], "#ffffff", "none", 0, "opacity='0.42'")
				s += _path("M%.1f -15.6 L%.1f -15.6" % [x - 12, x + 12], "none", "#ffffff", 1.8, "opacity='0.35'")
		_:
			# Damla camlı güneş gözlüğü, çift köprü
			s += _path("M-9 -13 L9 -13", "none", e1, 4.8) + _path("M-9 -13 L9 -13", "none", _h(_lit(c1, 0.2)), 2.6)
			s += _path("M-8 -3 Q0 -9 8 -3", "none", e1, 5.0) + _path("M-8 -3 Q0 -9 8 -3", "none", _h(_lit(c1, 0.1)), 2.8)
			for q: float in [-1.0, 1.0]:
				var lens := "M%.1f -14 Q%.1f -18 %.1f -15 Q%.1f -13 %.1f 0 Q%.1f 18 %.1f 18 Q%.1f 17 %.1f -2 Q%.1f -12 %.1f -14 Z" % [
					q * 12, q * 28, q * 44, q * 50, q * 48, q * 43, q * 28, q * 11, q * 7.5, q * 7.5, q * 12]
				s += _path(lens, "url(#b)", e1, 7.2)
				s += _path(lens, "url(#b)", "url(#a)", 4.4)
				var x := q * 28.0
				s += _path("M%.1f 7 L%.1f -10 L%.1f -10 L%.1f 11 Z" % [x - 11, x - 2, x + 5, x - 6], "#ffffff", "none", 0, "opacity='0.3'")
	return s


# ------------------------------------------------------------ kolyeler

static func _necklace(it: Dictionary, c1: Color, c2: Color) -> String:
	var e1 := _edge(c1)
	var e2 := _edge(c2)
	var s := ""
	match Shop.kind(it):
		"inci":
			var pe := _h(_dim(c1, 0.38))
			for k in 17:
				var a := PI * k / 16.0
				var r := 4.2 + 2.9 * sin(a)
				s += _dot(cos(a) * 50.0, sin(a) * 34.0 - 18.0, r, "url(#p)", pe, 1.2)
		"gerdanlik":
			s += _path("M-50 -18 C-44 20 44 20 50 -18", "none", e1, 17)
			s += _path("M-50 -18 C-44 20 44 20 50 -18", "none", _h(_lit(c1, 0.12)), 13.4)
			s += _path("M-48 -21.5 C-41 13 41 13 48 -21.5", "none", _h(c2), 1.8)
			s += _path("M-53 -14.5 C-46 27 46 27 53 -14.5", "none", _h(c2), 1.8)
			s += _path("M0 11 L0 17", "none", e2, 4)
			s += _dot(0, 10.5, 9.4, "url(#b)", e2, 1.8)
			s += _path("M0 4.6 L5.6 10.5 L0 16.4 L-5.6 10.5 Z", "#c03a6b", e2, 1.2)
			s += _path("M0 4.6 L2.4 10 L0 12 L-4.4 10 Z", "#ffffff", "none", 0, "opacity='0.5'")
		"papyon":
			for q: float in [-1.0, 1.0]:
				s += _path("M%.1f -5 C%.1f -14 %.1f -25 %.1f -23 Q%.1f 0 %.1f 23 C%.1f 25 %.1f 14 %.1f 5 Z" % [q * 5, q * 18, q * 34, q * 45, q * 51, q * 45, q * 34, q * 18, q * 5], "url(#a)", e1, 2.4)
				s += _path("M%.1f -3 L%.1f -9 M%.1f 3 L%.1f 9" % [q * 11, q * 27, q * 11, q * 27], "none", e1, 1.8, "opacity='0.5'")
				for d in [Vector2(36, -13), Vector2(39, 2), Vector2(35, 14)]:
					s += _dot(q * d.x, d.y, 2.6, _h(c2))
			s += _path("M-40 -17 Q-30 -17 -20 -11", "none", "#ffffff", 3, SHINE)
			s += _rect(-9, -10, 18, 20, 6.5, "url(#b)", e2, 2.2)
			s += _path("M-4.5 -5 L-4.5 3", "none", "#ffffff", 2.2, "opacity='0.6'")
		"lei":
			for k in 13:
				var a := PI * k / 12.0
				var p := Vector2(cos(a) * 48.0, sin(a) * 32.0 - 16.0)
				var fill := "url(#b)" if k % 3 == 2 else "url(#a)"
				for q in 5:
					var b := TAU * q / 5.0 + a
					s += _dot(p.x + cos(b) * 5.2, p.y + sin(b) * 5.2, 4.6, fill, e1 if k % 3 != 2 else e2, 1.1)
				s += _dot(p.x, p.y, 2.6, "#ffe27a")
		"atki":
			# Boyna dolanan örgü, önde püsküllü uç
			for k in 4:
				s += _seg(11 + k * 6.0, 34, 11 + k * 6.0, 41, e1, 4.6) + _seg(11 + k * 6.0, 34, 11 + k * 6.0, 41, _h(_dim(c2, 0.06)), 2.6)
			s += _path("M7 2 L32 0 L32 35 L7 35 Z", "url(#a)", e1, 2.4)
			for y: float in [15.0, 24.0]:
				s += _path("M8.2 %.1f L30.8 %.1f" % [y, y], "none", _h(c2), 4.6)
			s += _path("M-42 -17 C-36 13 36 13 42 -17", "none", e1, 25)
			s += _path("M-42 -17 C-36 13 36 13 42 -17", "none", _h(_lit(c1, 0.1)), 20.4)
			for p in [[-36, -5, -26, -19], [-20, 7, -14, -9], [0, 11, 0, -6], [20, 7, 14, -9], [36, -5, 26, -19]]:
				s += _seg(p[0] * 0.98, p[1] + 1.5, p[2] * 1.05, p[3] + 2.5, _h(c2), 4.6)
			s += _path("M-45 -20 C-41 -6 -30 1 -18 3", "none", "#ffffff", 2.4, "opacity='0.25'")
		_:
			# Zincir: sırayla yatık ve dik baklalar + madalyon
			for k in 21:
				var a := PI * k / 20.0
				var p := Vector2(cos(a) * 50.0, sin(a) * 32.0 - 20.0)
				var t := rad_to_deg(Vector2(-sin(a) * 50.0, cos(a) * 32.0).angle())
				var ry := 3.6 if k % 2 == 0 else 1.5
				for q in [[e1, 4.0], ["url(#a)" if k % 2 == 0 else _h(_dim(c1, 0.12)), 2.2]]:
					s += "<ellipse cx='%.2f' cy='%.2f' rx='5.2' ry='%.2f' fill='none' stroke='%s' stroke-width='%.1f' transform='rotate(%.1f %.2f %.2f)'/>" % [p.x, p.y, ry, q[0], q[1], t, p.x, p.y]
			s += _dot(0, 11, 3.4, "none", e1, 4.2) + _dot(0, 11, 3.4, "none", _h(c1), 2.2)
			if Shop.kind(it) == "madalyon":
				# Düğme madalyon: dört delikli
				s += _dot(0, 24, 14.4, "url(#a)", e1, 2.2)
				s += _dot(0, 24, 10.2, "url(#q)", e2, 1.5)
				for d in [Vector2(-3, -3), Vector2(3, -3), Vector2(-3, 3), Vector2(3, 3)]:
					s += _dot(d.x, 24 + d.y, 1.6, _h(_dim(c2, 0.6)))
				s += _path("M-3 21 L3 27 M3 21 L-3 27", "none", _h(c1), 1.5)
				s += _path("M-11 19 Q-8 13.5 -2 12.6", "none", "#ffffff", 1.8, "opacity='0.7'")
			else:
				s += _dot(0, 24, 14, "url(#a)", e1, 2.2)
				s += _dot(0, 24, 10.6, "none", _h(_dim(c1, 0.28)), 1.3)
				s += _path("M0 31 C-9 25 -8 17.5 -3.6 17.5 Q-1 17.5 0 20.5 Q1 17.5 3.6 17.5 C8 17.5 9 25 0 31 Z", "url(#d)")
				s += _path("M-11 19.5 Q-8 13.5 -2 12.6", "none", "#ffffff", 2, "opacity='0.75'")
	return s


# ------------------------------------------------------------ saatler

static func _watch(it: Dictionary, c1: Color, c2: Color) -> String:
	var k := Shop.kind(it)
	var c3: Color = it.get("c3", c2)
	var strap: Color = it.get("strap", c1)
	var leather: bool = it.has("strap")
	var e1 := _edge(c1)
	var s := _grad("s", _lit(strap, 0.16), _dim(strap, 0.14)).replace("<linearGradient", "<defs><linearGradient") + "</defs>"
	# Kordon: yukarıda ve aşağıda daralan şerit, metalde bakla çizgileri
	var band := "M-14 -43 Q0 -46 14 -43 L17 -18 L-17 -18 Z M-17 18 L17 18 L14 43 Q0 46 -14 43 Z"
	s += _path(band, "url(#s)", _edge(strap), 2.2)
	if leather:
		s += _path("M-10.5 -40 L-12.5 -24 M10.5 -40 L12.5 -24 M-12.5 24 L-10.5 40 M12.5 24 L10.5 40", "none", _h(_lit(strap, 0.5)), 1.3, STITCH)
	else:
		for y: float in [-38.5, -33.0, -27.5, 27.5, 33.0, 38.5]:
			s += _seg(-14.5, y, 14.5, y, _edge(strap), 1.3, "opacity='0.6'")
		s += _path("M-5.5 -43 L-6 -24 M5.5 -43 L6 -24 M-6 24 L-5.5 43 M6 24 L5.5 43", "none", _edge(strap), 1.2, "opacity='0.5'")
	if k == "akilli":
		s += _rect(-26, -31, 52, 62, 16, "url(#a)", e1, 2.4)
		s += _rect(-21, -26, 42, 52, 11, "#121218", e1, 1.4)
		s += _dot(0, -2, 10, "none", _h(c2), 4.2)
		s += _path("M-9 14 L9 14", "none", _h(c2), 3, "opacity='0.8'")
		s += _rect(26, -9, 5, 10, 2, "url(#a)", e1, 1.2)
		s += _path("M-17 -14 Q-17 -22 -9 -23", "none", "#ffffff", 2.4, "opacity='0.4'")
		return s
	var square := k == "kare" or k == "yastik"
	var pale := c2.get_luminance() > 0.45
	var mark := _h(Color("2a2433") if pale else Color("f6f3ea"))
	# Kurma kolu
	s += _rect(27 if square else 29, -3.6, 6.5, 7.2, 2, "url(#a)", e1, 1.5)
	if k == "krono":
		s += _rect(26, -18, 8, 6.5, 2, "url(#a)", e1, 1.4, "transform='rotate(-30 30 -15)'")
		s += _rect(26, 11.5, 8, 6.5, 2, "url(#a)", e1, 1.4, "transform='rotate(30 30 15)'")
	if square:
		var w := 29.0 if k == "yastik" else 26.0
		var h := 30.0
		var r := 15.0 if k == "yastik" else 7.0
		s += _rect(-w, -h, w * 2, h * 2, r, "url(#a)", e1, 2.4)
		s += _rect(-w + 3.2, -h + 3.2, w * 2 - 6.4, h * 2 - 6.4, r - 2.5, "none", "#ffffff", 1.2, "opacity='0.5'")
		s += _rect(-w + 7, -h + 7, w * 2 - 14, h * 2 - 14, maxf(r - 5, 3), "url(#b)", e1, 1.6)
		if k == "yastik":
			for y in range(-18, 21, 6):
				s += _seg(-w + 9.5, y, w - 9.5, y, _h(c3), 1.9, "opacity='0.85'")
		if it.get("gems", false):
			for i in 26:
				var a := TAU * i / 26.0
				var p := Vector2(cos(a), sin(a))
				# Yuvarlatılmış kare üzerinde dizilim
				p *= 1.0 / pow(pow(absf(p.x), 4.0) + pow(absf(p.y), 4.0), 0.25)
				s += _dot(p.x * (w - 3.6), p.y * (h - 3.6), 2.1, "#eefaff", "#86b3d2", 0.8)
		for a in 4:
			var d := Vector2.UP.rotated(a * PI / 2.0)
			var e := Vector2(w - 11, h - 11)
			s += _seg(d.x * e.x, d.y * e.y, d.x * (e.x - 4), d.y * (e.y - 4), mark, 2)
	else:
		s += _dot(0, 0, 31, "url(#a)", e1, 2.4)
		s += _dot(0, 0, 28.6, "none", "#ffffff", 1.2, "opacity='0.5'")
		var dial := 23.0
		if k == "dalgic":
			s += _dot(0, 0, 27, _h(_dim(c2, 0.1)), e1, 1.2)
			for i in 12:
				var d := Vector2.UP.rotated(TAU * i / 12.0)
				s += _seg(d.x * 22.6, d.y * 22.6, d.x * 25.2, d.y * 25.2, "#ffffff", 1.6, "opacity='0.9'")
			s += _path("M-2.8 -26 L2.8 -26 L0 -21 Z", "#ffffff")
			s += _dot(0, 0, 19.4, _h(_dim(c2, 0.55)), e1, 1.2)
			dial = 19.4
			mark = "#f6f3ea"
		elif k == "krono":
			var bz: Color = it.get("bezel", c1)
			s += _dot(0, 0, 27, _h(bz), e1, 1.2)
			for i in 24:
				var d := Vector2.UP.rotated(TAU * i / 24.0)
				s += _seg(d.x * 23.8, d.y * 23.8, d.x * 25.4, d.y * 25.4, _h(Color("f1eee4") if bz.get_luminance() < 0.5 else Color("2a2433")), 1.0)
			s += _dot(0, 0, 21.6, "url(#b)", e1, 1.2)
			dial = 21.6
		else:
			s += _dot(0, 0, dial, "url(#b)", e1, 1.6)
		if k == "pirlanta":
			for i in 24:
				var d := Vector2.UP.rotated(TAU * i / 24.0)
				s += _dot(d.x * 26.6, d.y * 26.6, 2.6, "#eefaff", "#86b3d2", 0.9)
		for i in 12:
			var d := Vector2.UP.rotated(TAU * i / 12.0)
			var big := i % 3 == 0
			s += _seg(d.x * (dial - 3), d.y * (dial - 3), d.x * (dial - (6.4 if big else 4.6)), d.y * (dial - (6.4 if big else 4.6)), mark, 2.0 if big else 1.2)
		if k == "krono":
			for p in [Vector2(-8.6, 0), Vector2(8.6, 0), Vector2(0, 9.2)]:
				s += _dot(p.x, p.y, 5.2, _h(c3), e1, 1.0)
				s += _seg(p.x, p.y, p.x + 1.8, p.y - 2.8, _h(Color("2a2433") if c3.get_luminance() > 0.45 else Color.WHITE), 1.1)
		if k == "gunluk" or k == "pirlanta":
			s += _rect(7.5, -4, 11, 8, 1.6, "#ffffff", e1, 1.0)
			s += _path("M11 -1.8 L13 -2.6 L13 2.4", "none", "#2a2433", 1.3)
	# Akrep, yelkovan, cam parlaması
	s += _seg(0, 0, -7.5, -6.5, mark, 3.0)
	s += _seg(0, 0, 5.5, -13.5, mark, 2.3)
	s += _dot(0, 0, 2.5, _h(_lit(c1, 0.1)), mark, 1.0)
	s += _path("M-17 4 Q-18 -13 -3 -18 Q-13 -10 -17 4 Z", "#ffffff", "none", 0, "opacity='0.3'")
	return s


# ------------------------------------------------------------ ayakkabılar

static func _shoe(it: Dictionary, c1: Color, c2: Color) -> String:
	var k := Shop.kind(it)
	var e1 := _edge(c1)
	var e2 := _edge(c2)
	var s := ""
	match k:
		"bot":
			s += _path("M-44 14 L-43 -48 L-5 -48 L-5 -18 C2 -8 18 -8 33 -5 C47 -2 52 5 51 14 Z", "url(#a)", e1, 2.4)
			s += _path("M-41 -8 Q-24 -2 -6 -12", "none", e1, 1.6, "opacity='0.5'")
			s += _path("M32 -5 Q27 4 29 14", "none", e1, 1.6, "opacity='0.5'")
			s += _path("M-37 -38 L-37.5 -14", "none", "#ffffff", 3.4, "opacity='0.3'")
			for y: float in [-34.0, -25.0, -16.0]:
				s += _seg(-16, y, -3.5, y + 2.5, _h(_lit(c2, 0.2)), 2.8)
				s += _dot(-16, y, 2.1, "url(#q)", e2, 1.0)
			# Peluş yaka
			for i in 7:
				s += _dot(-44 + i * 6.8, -52, 6.2, "url(#q)", e2, 1.6)
			s += _rect(-45, -55, 42, 7, 3.5, _h(_lit(c2, 0.12)))
			s += _path("M-47 13 L52 13 Q55 19 51 25 L-12 25 L-14 21 L-22 21 L-24 25 L-46 25 Q-50 19 -47 13 Z", "url(#d)", e1, 2.2)
			s += _path("M-42 17 L48 17", "none", _h(_lit(c2, 0.1)), 1.5, STITCH)
		"paten":
			s += _path("M-44 6 L-44 -46 L-6 -46 L-6 -18 C2 -10 18 -10 33 -7 C47 -4 52 0 51 6 Z", "url(#a)", e1, 2.4)
			s += _rect(-47, -52, 44, 9, 4.5, "url(#q)", e2, 1.6)
			for y: float in [-34.0, -25.0, -16.0]:
				s += _seg(-18, y, -6, y + 2.5, _h(_lit(c2, 0.2)), 2.8)
			s += _path("M-38 -38 L-38 -12", "none", "#ffffff", 3.2, "opacity='0.3'")
			s += _rect(-48, 4, 102, 10, 5, "url(#b)", e2, 2.0)
			for x: float in [-34.0, -12.0, 12.0, 34.0]:
				s += _dot(x, 24, 9, _h(Color("ffd54a") if c1.get_luminance() < 0.4 else Color("3a3a46")), "#1c1530", 2.0)
				s += _dot(x, 24, 3, "#ffffff", "none", 0, "opacity='0.7'")
		"terlik":
			s += "<ellipse cx='2' cy='16' rx='54' ry='12' fill='url(#b)' stroke='%s' stroke-width='2.2'/>" % e2
			s += "<ellipse cx='2' cy='12' rx='50' ry='9' fill='url(#a)' stroke='%s' stroke-width='1.6'/>" % e1
			s += _path("M-18 10 C-16 -16 22 -16 26 10 Z", "url(#a)", e1, 2.4)
			s += _path("M-10 -4 Q4 -11 18 -4", "none", "#ffffff", 3, SHINE)
			s += _path("M-14 4 L22 4", "none", _h(_lit(c1, 0.45)), 1.6, STITCH)
		"loafer":
			s += _path("M-47 14 C-50 0 -49 -14 -43 -20 C-35 -23 -24 -15 -10 -13 C4 -13 16 -12 32 -7 C46 -2 53 5 52 14 Z", "url(#a)", e1, 2.4)
			s += _path("M-42 -18 C-34 -9 -22 -6 -9 -12 C-22 -14 -34 -22 -42 -18 Z", _h(_dim(c1, 0.5)), e1, 1.4)
			s += _path("M9 -12 C13 -1 28 2 46 2", "none", _h(_lit(c1, 0.4)), 1.7, STITCH)
			s += _path("M-4 -13 C1 -4 6 2 5 10 L19 10 C20 0 17 -6 13 -12 Z", "url(#a)", e1, 1.8)
			s += _path("M1 -5 Q9 -9 17 -5", "none", e2, 6.4) + _path("M1 -5 Q9 -9 17 -5", "none", _h(c2), 3.8)
			s += _path("M30 -3 Q41 0 46 7", "none", "#ffffff", 3, "opacity='0.32'")
			s += _path("M-49 13 L53 13 Q54 18 50 19 L-18 19 L-19 25 L-47 25 Q-51 19 -49 13 Z", _h(_dim(c1, 0.62)), e1, 2)
		"platform":
			s += _path("M-46 6 L-47 -16 Q-46 -24 -38 -23 L-14 -23 Q-8 -22 -4 -17 C5 -7 20 -11 35 -7 C48 -4 53 0 52 6 Z", "url(#a)", e1, 2.4)
			s += _path("M28 -8 Q24 -2 26 6", "none", e1, 1.6, "opacity='0.5'")
			s += _path("M-35 -23 L-35 6", "none", e1, 1.5, "opacity='0.45'")
			for p in [[-9, -19, 1, -11], [-3, -14, 8, -8], [4, -10, 15, -7]]:
				s += _path("M%d %d Q%d %d %d %d" % [p[0], p[1] + 9, p[0], p[1], p[2], p[3] - 1], "none", e2, 4.4)
				s += _path("M%d %d Q%d %d %d %d" % [p[0], p[1] + 9, p[0], p[1], p[2], p[3] - 1], "none", _h(_lit(c2, 0.3)), 2.6)
			s += _path("M-41 -6 Q-42 -16 -38 -19", "none", "#ffffff", 2.8, SHINE)
			s += _rect(-50, 4, 104, 21, 7, "url(#b)", e2, 2.2)
			s += _path("M-46 11 L50 11", "none", _h(_dim(c1, 0.05)), 3.4)
			s += _path("M-45 19 L49 19", "none", e2, 1.4, STITCH)
		_:
			# Spor ayakkabı
			if k == "kanat":   # topukta üç tüylü kanat
				for q in ["M-14 -8 C-30 -14 -40 -26 -40 -46 C-26 -42 -10 -30 -4 -14 Z", "M-18 -5 C-36 -8 -50 -20 -53 -38 C-38 -34 -20 -26 -8 -12 Z", "M-20 0 C-38 0 -54 -10 -59 -25 C-42 -23 -24 -19 -12 -8 Z"]:
					s += _path(q, "#ffffff", e2, 2.2)
				s += _path("M-14 -14 C-23 -21 -31 -30 -35 -40 M-20 -10 C-31 -15 -42 -24 -47 -33 M-24 -5 C-35 -7 -46 -14 -52 -21", "none", _h(c2), 2.2, "opacity='0.7'")
			s += _path("M-46 13 L-48 -15 Q-47 -24 -38 -23 C-30 -18 -22 -18 -13 -24 Q-8 -24 -4 -18 C6 -5 22 -6 37 -2 C49 1 53 7 52 13 Z", "url(#a)", e1, 2.4)
			s += _path("M28 -4 C22 1 22 8 23 13 L52 13 C53 6 48 0 37 -2 Z", _h(_dim(c1, 0.1)), e1, 1.5)
			s += _path("M-47 -14 Q-40 -10 -36 -1 L-36 13 L-46 13 Z", "url(#b)", e1, 1.5)
			s += _path("M-27 9 C-17 10 -4 4 6 -8 L12 -5 C3 8 -12 14 -27 9 Z", "url(#b)", e2, 1.3)
			for p in [[-12, -13, -1, -19], [-6, -8, 5, -13], [1, -4, 12, -9]]:
				s += _seg(p[0], p[1], p[2], p[3], e1, 4.4)
				s += _seg(p[0], p[1], p[2], p[3], _h(_lit(c2, 0.45)), 2.6)
			s += _path("M-50 11 Q2 15 53 11 Q56 18 50 24 Q2 27 -47 24 Q-53 18 -50 11 Z", "url(#b)", e2, 2.2)
			s += _path("M-45 18 Q2 21 49 18", "none", "#ffffff", 1.8, "opacity='0.65'")
	return s
