extends SceneTree
## Hızlı birim testleri (ekran gerekmez):
##   godot --headless --script res://tests/run_tests.gd
## Sıfır olmayan çıkış kodu = başarısız test var.

var _fails := 0
var _count := 0


func check(cond: bool, msg: String) -> void:
	_count += 1
	if not cond:
		_fails += 1
		print("FAIL: ", msg)


func _init() -> void:
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	for g in MiniGames.LIST:
		var id: String = g.id
		# Her oyunun bir sahnesi var: GAMES tablosunda ya da düello modlarında
		check(main_src.contains('"%s": preload' % id) or MiniGames.DUEL_MODES.has(id), "oyun bağlı değil: " + id)
		check(MiniGames.INTRO.has(id), "tanıtım bilgisi yok: " + id)
		check((MiniGames.INTRO.get(id, []) as Array).size() == 4, "tanıtım 4 alanlı olmalı: " + id)
		check(MiniGames.preview(id) != null, "önizleme görseli yok: " + id)
	check(MiniGames.party_pick(3).size() == 3, "parti 3 oyun seçmeli")
	check(MiniGames.party_pick(3).size() == MiniGames.party_pick(3).duplicate().size(), "parti listesi tutarlı")

	# Karakterler: adlar benzersiz, kilitliler satın alınmadıkça görünmez
	var names := {}
	for l in Plush.LOOKS:
		check(not names.has(l.name), "tekrar eden karakter adı: " + l.name)
		names[l.name] = true
	Profile.owned_looks = []
	var open_looks := Plush.unlocked_looks()
	for l in open_looks:
		check(not l.get("locked", false), "kilitli karakter görünüyor: " + l.name)
	var locked_idx := -1
	for i in Plush.LOOKS.size():
		if Plush.LOOKS[i].get("locked", false):
			locked_idx = i
			break
	check(locked_idx >= 0, "kilitli karakter bulunamadı")
	if locked_idx >= 0:
		check(not Profile.look_unlocked(locked_idx), "kilitli karakter açık görünüyor")
		Profile.owned_looks = [Plush.LOOKS[locked_idx].name]
		check(Profile.look_unlocked(locked_idx), "satın alınan karakter açılmadı")
		check(Plush.unlocked_looks().size() == open_looks.size() + 1, "satın alınan karakter listeye girmedi")
		Profile.owned_looks = []

	# Rütbe ve ödüller
	check(MiniGames.MEDAL_REWARD.size() == 3, "madalya ödülleri 3 tane olmalı")
	check(Rank.tier(0).name != "", "rütbe adı boş")

	# Madalya: ilk sağlanan koşul, en iyi kayıt korunur
	check(Medals.tier([false, true, true]) == 1, "madalya: gümüş beklendi")
	check(Medals.tier([false, false, false]) == -1, "madalya: koşulsuz madalya verildi")
	var saved_m: Dictionary = Profile.medals.duplicate()
	var saved_d := Profile.diamonds
	Profile.medals = {}
	check(Profile.record_medal("test", 2), "bronz ilk kayıt değil")
	check(Profile.record_medal("test", 0), "altın rekor sayılmadı")
	check(not Profile.record_medal("test", 1), "gümüş altının üstüne yazıldı")
	check(Profile.best_medal("test") == 0, "en iyi madalya yanlış")
	check(Profile.best_medal("yok") == -1, "madalyasız oyun -1 değil")
	Profile.medals = saved_m
	Profile.diamonds = saved_d
	Profile.save()
	# Her oyun betiği yüklenebilmeli ve madalya koşulu olmalı
	for g in MiniGames.LIST:
		check(MiniGames.INTRO.has(g.id) and MiniGames.INTRO[g.id][3].size() == 3, "madalya koşulları eksik: " + g.id)
	for f2 in DirAccess.get_files_at("res://scripts"):
		if f2.begins_with("game_") and f2.ends_with(".gd"):
			var sc: GDScript = load("res://scripts/" + f2)
			check(sc != null and sc.can_instantiate(), "betik yüklenmedi: " + f2)
			if f2 != "game_intro.gd":
				check(sc != null and sc.source_code.contains("func _medal_tier"), "madalya koşulu yazılmamış: " + f2)

	# Online: ayar yokken kapalı, hata değil
	check(not Online.enabled(), "ayarsız online kapalı olmalı")

	# Fighter güvenli dönüş: zıt yönde hata vermemeli
	var f := Fighter.new()
	var d := f._turn_toward(Vector3.FORWARD, Vector3.BACK)
	check(d.is_finite() and absf(d.length() - 1.0) < 0.01, "zıt yönde dönüş geçersiz")
	f.free()

	print("TESTS: %d kontrol, %d hata" % [_count, _fails])
	quit(1 if _fails > 0 else 0)
