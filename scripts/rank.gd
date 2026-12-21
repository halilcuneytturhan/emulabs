class_name Rank
extends RefCounted
## RÜTBE SİSTEMİ: partilerden kupa kazanılır, kupaya göre lig.
## 1. olan +30, 2. olan +12, 3. olan -8 kupa. gems / item: lige ilk çıkışta bir kez alınan ödül.

const TIERS := [
	{"name": "Yün Çırağı", "min": 0, "color": Color("c98a5a"), "icon": "star"},
	{"name": "Örgü Kalfası", "min": 100, "color": Color("a9b4c6"), "icon": "star", "gems": 50},
	{"name": "İlmek Ustası", "min": 250, "color": Color("f7b733"), "icon": "trophy", "gems": 100},
	{"name": "Yumak Elması", "min": 500, "color": Color("5fd0e6"), "icon": "gem", "item": "ligmadalyon"},
	{"name": "Efsane Makara", "min": 900, "color": Color("b06cf0"), "icon": "tower", "item": "ligtac"},
]
const GAIN := [30, 12, -8]


static func tier_index(trophies: int) -> int:
	var idx := 0
	for i in TIERS.size():
		if trophies >= int(TIERS[i].min):
			idx = i
	return idx


static func tier(trophies: int) -> Dictionary:
	return TIERS[tier_index(trophies)]


## Sonraki lige ilerleme (0..1); son ligde 1.
static func progress(trophies: int) -> float:
	var i := tier_index(trophies)
	if i >= TIERS.size() - 1:
		return 1.0
	var a: int = TIERS[i].min
	var b: int = TIERS[i + 1].min
	return clampf(float(trophies - a) / float(b - a), 0.0, 1.0)


## Kalkan biçimli rütbe rozeti.
class Badge extends Control:
	var trophies := 0
	var show_text := false

	func _init(p_trophies := 0, p_size := 64.0) -> void:
		trophies = p_trophies
		custom_minimum_size = Vector2(p_size, p_size)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var t: Dictionary = Rank.tier(trophies)
		var col: Color = t.color
		var s := minf(size.x, size.y)
		var c := Vector2(size.x / 2.0, s / 2.0)
		var pts := PackedVector2Array()
		var w := s * 0.42
		var h := s * 0.48
		pts.append(c + Vector2(-w, -h * 0.75))
		pts.append(c + Vector2(0, -h))
		pts.append(c + Vector2(w, -h * 0.75))
		pts.append(c + Vector2(w, h * 0.1))
		pts.append(c + Vector2(0, h))
		pts.append(c + Vector2(-w, h * 0.1))
		var sh := PackedVector2Array()
		for p in pts:
			sh.append(p + Vector2(0, s * 0.05))
		Icons._p(self, sh, Color(0, 0, 0, 0.25))
		Icons._p(self, pts, UI.NAVY)
		var inner := PackedVector2Array()
		for p in pts:
			inner.append(c + (p - c) * 0.82)
		Icons._p(self, inner, col)
		var hi := PackedVector2Array()
		for p in inner:
			hi.append(c + (p - c) * 0.62 + Vector2(0, -s * 0.04))
		Icons._p(self, hi, col.lightened(0.25))
		Icons.draw(self, t.icon, c + Vector2(0, -s * 0.02), s * 0.42, Color.WHITE)
		# Lig basamağı: küçük yıldızlar
		var n := Rank.tier_index(trophies) + 1
		for i in n:
			var p := c + Vector2((i - (n - 1) / 2.0) * s * 0.13, h * 0.62)
			draw_circle(p, s * 0.045, Color("ffd34d"), true, -1.0, true)
