extends Control
## TUR ŞERİDİ: madalyon görünümlü 3 tur. Bitmiş turlar sonucu (yeşil tik /
## kırmızı çarpı) ve oyunun ikonuyla, sıradaki tur nabız gibi parlar.
## Rulet ve şampiyon ekranında kullanılır.

var n := 3
var current := 0          ## şu anki tur (0'dan); -1 = hepsi bitti
var ids: Array = []       ## turlarda çıkan oyunlar
var results: Array = []   ## bitmiş turların sonucu
var _t := 0.0
var _pop := 1.0


func reveal() -> void:
	_pop = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	_pop = minf(1.0, _pop + delta * 3.0)
	queue_redraw()


func _draw() -> void:
	var gap := size.x / n
	var cy := 50.0
	var R := 40.0
	# Bağlantı çizgisi (biten kısım altın)
	var x0 := gap / 2.0
	var x1 := size.x - gap / 2.0
	draw_line(Vector2(x0, cy + 4), Vector2(x1, cy + 4), Color(0, 0, 0, 0.25), 12.0, true)
	draw_line(Vector2(x0, cy), Vector2(x1, cy), Color(1, 1, 1, 0.25), 10.0, true)
	var done_to := x0 + gap * (results.size() if current >= 0 else n - 1)
	if results.size() > 0 or current < 0:
		draw_line(Vector2(x0, cy), Vector2(minf(done_to, x1), cy), Color("f7b733"), 10.0, true)
	var f := UI.font_bold()
	for i in n:
		var c := Vector2(x0 + gap * i, cy)
		var finished := i < results.size()
		var is_cur := i == current
		var has_game := i < ids.size()
		var g: Dictionary = MiniGames.info(ids[i]) if has_game else {}
		var r := R
		if is_cur:
			r = R * (1.0 + 0.06 * sin(_t * 5.0))
			if has_game:
				r *= lerpf(0.6, 1.0, ease(_pop, -2.0))
			# Parıltı
			for k in 4:
				draw_circle(c, r + 10 + k * 6, Color(1, 0.85, 0.35, 0.10 - k * 0.02), true, -1.0, true)
		# Madalyon: lacivert dış, altın/gümüş halka, renkli iç
		draw_circle(c + Vector2(0, 5), r + 6, Color(0, 0, 0, 0.3), true, -1.0, true)
		draw_circle(c, r + 6, UI.NAVY, true, -1.0, true)
		var ring := Color("f7b733") if (finished or is_cur) else Color(0.75, 0.75, 0.85)
		draw_circle(c, r + 2, ring, true, -1.0, true)
		var inner: Color = g.color if has_game else Color(0.32, 0.29, 0.5)
		draw_circle(c, r - 4, inner, true, -1.0, true)
		draw_arc(c, r - 9, PI * 1.1, PI * 1.9, 20, Color(1, 1, 1, 0.35), 4.0, true)
		if has_game:
			Icons.draw(self, g.icon, c, r * 1.0, Color.WHITE)
		else:
			var num := str(i + 1)
			var fs := int(r * 1.1)
			var w := f.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(f, c + Vector2(-w / 2.0, fs * 0.36), num, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.85))
		# Sonuç rozeti
		if finished:
			var won: bool = results[i]
			var bc := c + Vector2(r * 0.72, -r * 0.72)
			draw_circle(bc, 15, Color.WHITE, true, -1.0, true)
			draw_circle(bc, 12, UI.GREEN if won else Color("e5566b"), true, -1.0, true)
			if won:
				draw_polyline(PackedVector2Array([bc + Vector2(-6, 0), bc + Vector2(-1, 5), bc + Vector2(7, -5)]), Color.WHITE, 3.5, true)
			else:
				draw_line(bc + Vector2(-5, -5), bc + Vector2(5, 5), Color.WHITE, 3.5, true)
				draw_line(bc + Vector2(5, -5), bc + Vector2(-5, 5), Color.WHITE, 3.5, true)
		# Alt yazı
		var cap: String = (Tr.t("TUR %d") % (i + 1)) if not has_game else Tr.t(g.name)
		var fs2 := UI.fit_size(cap, 20, gap - 8)
		var w2 := f.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x
		var cp := Vector2(c.x - w2 / 2.0, cy + R + 34)
		draw_string_outline(f, cp, cap, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, 6, Color(UI.NAVY, 0.9))
		draw_string(f, cp, cap, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, Color("ffd34d") if is_cur else Color.WHITE)
