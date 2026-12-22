extends "res://scripts/game_course.gd"
## DAR KÖPRÜLER: boşluğun üstünde kenarsız dar köprüler. Kayan bloklar ve
## sallanan yumaklar seni köprüden iter; düşen kontrol noktasından devam eder.


func _init() -> void:
	title = "Dar Köprüler"
	hint = "Köprü dar: blok geçince koş, yumağı bekle!"
	time_limit = 180.0
	finish_z = -166.0
	_segs = [[6.0, -10.0, 0.0], [-10.0, -40.0, 5.0], [-40.0, -48.0, 0.0], [-48.0, -80.0, 5.0], [-80.0, -90.0, 0.0], [-93.0, -110.0, 0.0], [-110.0, -140.0, 5.0], [-140.0, -150.0, 0.0], [-156.0, -172.0, 0.0]]
	_gaps = [Vector2(-90.0, -93.0)]
	_cps = [0.0, -40.0, -80.0, -93.0, -140.0, -156.0]
	_narrow = [Vector2(-8.0, -41.0), Vector2(-46.0, -81.0), Vector2(-108.0, -141.0)]


func _build_course() -> void:
	_floor()
	# 1. köprü: üç kayan blok, köprünün iki yanına savrulur
	for i in 2:
		_slider(Vector3(0, 1.1, -18.0 - i * 8.0), 4.4, 1.1 + i * 0.25, Vector3(2.6, 2.2, 2.0), float(i) * 2.1)
	# 2. köprü: dört sallanan yumak
	for i in 4:
		_pendulum(Vector3(0, 9.0, -54.0 - i * 6.5), 7.5, 1.3 + i * 0.12, float(i) * 1.4)
	# Son: boşluk ve iki hızlı şiş
	_bar(Vector3(0, 0, -98), 6.0, 2.6)
	_bar(Vector3(0, 0, -104), 6.0, -2.9)
	# 3. köprü: yürüyen bant + yanlardan kayan bloklar
	_belt(-112.0, -138.0, 1.4, 5.0)
	for i in 3:
		_slider(Vector3(0, 1.1, -117.0 - i * 8.0), 4.4, 1.3 + i * 0.25, Vector3(2.6, 2.2, 2.0), float(i) * 1.8)
	# Zıplama minderi ile son boşluk, bitişte iki yumak
	_pad(-146.0, -150.0)
	for i in 2:
		_pendulum(Vector3(0, 9.0, -160.0 - i * 5.0), 7.5, 2.2 + i * 0.3, float(i) * 1.7)


## Madalya: Yün Parkuru ile aynı (1. / ilk 2 / bitirmek).
func _medal_tier(won: bool) -> int:
	return super._medal_tier(won)
