extends "res://scripts/game_course.gd"
## ŞİŞ ORMANI: dört boşluk, art arda hızlı dönen şişler ve sallanan yumaklar.
## Yün Parkuru'ndan zor: dinlenecek düz yer yok.


func _init() -> void:
	title = "Şiş Ormanı"
	hint = "Şişlerin ritmini yakala, boşluklarda zıpla!"
	time_limit = 180.0
	finish_z = -166.0
	_segs = [[6.0, -12.0, 0.0], [-15.0, -38.0, 0.0], [-41.0, -60.0, 0.0], [-63.0, -84.0, 0.0], [-87.0, -110.0, 0.0], [-110.0, -134.0, 0.0], [-140.0, -172.0, 0.0]]
	_gaps = [Vector2(-12.0, -15.0), Vector2(-38.0, -41.0), Vector2(-60.0, -63.0), Vector2(-84.0, -87.0)]
	_cps = [0.0, -15.0, -41.0, -63.0, -87.0, -110.0, -140.0]
	_narrow = []


func _build_course() -> void:
	_floor()
	# Şiş koridoru: üç şiş, her biri ters yönde ve hızlanarak
	_bar(Vector3(0, 0, -20), 6.0, 1.9)
	_bar(Vector3(0, 0, -27), 6.0, -2.3)
	_bar(Vector3(0, 0, -34), 6.0, 2.6)
	# Yumak salınımı
	for i in 3:
		_pendulum(Vector3(0, 9.0, -45.0 - i * 5.0), 7.5, 2.1 + i * 0.25, float(i) * 1.6)
	# Şiş + kayan blok karışık
	_bar(Vector3(0, 0, -67), 6.0, -2.6)
	_slider(Vector3(0, 1.1, -74.0), 4.2, 2.1, Vector3(3.4, 2.2, 2.0), 0.0)
	_bar(Vector3(0, 0, -80), 6.0, 2.9)
	# Son düzlük: iki yumak ve hızlı şiş
	for i in 2:
		_pendulum(Vector3(0, 9.0, -92.0 - i * 5.0), 7.5, 2.4 + i * 0.3, float(i) * 2.0)
	_bar(Vector3(0, 0, -102), 6.0, -3.1)
	# Yürüyen bantta iki şiş: bant seni şişe doğru geri taşır
	_belt(-112.0, -128.0, 1.8)
	_bar(Vector3(0, 0, -116), 6.0, 2.4)
	_bar(Vector3(0, 0, -124), 6.0, -2.7)
	_pad(-130.0, -134.0)
	# Şiş ormanının sonu: dört şiş art arda
	for i in 4:
		_bar(Vector3(0, 0, -145.0 - i * 6.0), 6.0, (2.5 + i * 0.25) * (1.0 if i % 2 == 0 else -1.0))


## Madalya: Yün Parkuru ile aynı (1. / ilk 2 / bitirmek).
func _medal_tier(won: bool) -> int:
	return super._medal_tier(won)
