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


## Telefonda bir dokunuş hem dokunma hem fare olayı olarak gelir: anahtar bir kez dönmeli.
func _test_switch() -> void:
	var sw = load("res://scripts/menu.gd").Switch.new(true)
	root.add_child(sw)
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.pressed = true
	var tc := InputEventScreenTouch.new()
	tc.pressed = true
	sw._gui_input(m)
	sw._gui_input(tc)
	check(sw.on == false, "anahtar tek dokunuşta bir kez dönmeli")
	sw.free()


## Müziği kapatan oyuncuda hiçbir ekran müziği geri açmamalı.
func _test_music() -> void:
	var host := Node.new()
	root.add_child(host)
	await process_frame
	Sfx.init(host)
	var old := Profile.music
	Profile.music = true
	Sfx.music(true)
	check(Sfx._music.playing, "müzik açıkken çalmalı")
	Profile.music = false
	Sfx.refresh_music()
	Sfx.music(true)   # başka ekrana geçiş
	await create_timer(0.8).timeout
	check(not Sfx._music.playing, "müzik kapalıyken çalıyor")
	for i in 3:
		Sfx.music(true)
		Sfx.music(false)
	await create_timer(0.3).timeout
	check(not Sfx._music.playing, "ekran geçişi müziği geri açtı")
	# Hızlı kapat-aç: yarım kalan kısma müziği sonradan susturmamalı
	Profile.music = true
	Sfx.music(true)
	Profile.music = false
	Sfx.refresh_music()
	Profile.music = true
	Sfx.refresh_music()
	await create_timer(1.0).timeout
	check(Sfx._music.playing, "açılan müzik kendi kendine sustu")
	Profile.music = old
	host.free()


## Çeviri: koddaki her Türkçe metnin karşılığı var, %d / %s sırası aynı.
func _test_lang() -> void:
	var need := {}
	for g in MiniGames.LIST:
		need[g.name] = true
		need[g.sub] = true
		var intro: Array = MiniGames.INTRO[g.id]
		for s in [intro[0], intro[1], intro[2]] + (intro[3] as Array):
			need[s] = true
	for it in Shop.ITEMS:
		need[it.name] = true
	for p in [0, 350, 600, 2000, 5000]:
		need[Shop.rarity(p).name] = true
	# Kod içi metinler: Türkçe harf içerenler ve Tr.t("...") çağrıları
	var lit := RegEx.create_from_string('(Tr\\.t\\()?"((?:[^"\\\\]|\\\\.)*)"')
	var turkish := RegEx.create_from_string("[çğıöşüÇĞİÖŞÜ]")
	var skip := ["tr.gd", "shop.gd", "plush.gd", "minigames.gd"]
	var ok := ["Yumak Kartalları", "uygunsuz ad"]
	for f in DirAccess.get_files_at("res://scripts"):
		if not f.ends_with(".gd") or skip.has(f):
			continue
		for line in FileAccess.get_file_as_string("res://scripts/" + f).split("\n"):
			var l := line.strip_edges()
			if l.begins_with("#") or l.begins_with("print("):
				continue
			for m in lit.search_all(l):
				var s := m.get_string(2).c_unescape()
				if m.get_string(1) != "" or (turkish.search(s) and not ok.has(s)):
					need[s] = true
	for s in need:
		check(Tr.TEXTS.has(s), "çeviri yok: " + s)
	var spec := RegEx.create_from_string("%[-+0-9.]*[dsf]")
	var specs := func(q: String) -> Array:
		return spec.search_all(q.replace("%%", "")).map(func(m): return m.get_string())
	var font := UI.font()
	for k in Tr.TEXTS:
		var v: Array = Tr.TEXTS[k]
		check(v.size() == 2 and v[0] != "" and v[1] != "", "eksik dil: " + k)
		for x in v:
			check(specs.call(k) == specs.call(x), "değişken sırası farklı: " + x)
			for i in x.length():
				check(x[i] == "\n" or k.contains(x[i]) or font.has_char(x.unicode_at(i)), "yazı tipinde yok: " + x)
	var saved := Profile.lang
	for p in [["tr", "BAŞLA!"], ["en", "GO!"], ["es", "¡YA!"]]:
		Profile.lang = p[0]
		Tr.apply()
		check(Tr.t("BAŞLA!") == p[1], "dil geçişi çalışmıyor: " + p[0])
	Profile.lang = "tr"
	Tr.apply()
	check(Tr.up("Minder Kralı") == "MİNDER KRALI", "Türkçe büyük harf")
	Profile.lang = saved
	Tr.apply()


## iPhone eklentisi taklidi: ne istendiğini kaydeder.
class FakeNative extends Object:
	signal notify_answer(granted: bool)
	var log: Array = []

	func share(t: String) -> void: log.append(["share", t])
	func review() -> void: log.append(["review"])
	func ask_notify() -> void: log.append(["ask"])
	func notify_in(s: float, _t: String, _b: String) -> void: log.append(["notify", s])
	func cancel_notify() -> void: log.append(["cancel"])
	var gc := false
	func gc_start() -> void: log.append(["gc_start"])
	func gc_score(b: String, v: int) -> void: log.append(["gc", b, v])
	func gc_open() -> bool: return gc


## Davet, puan isteme ve "canların doldu" bildirimi.
func _test_native() -> void:
	var t := Time.get_unix_time_from_system()
	Profile.review_at = 0.0
	Profile.played = 50
	Native.gold()
	Native.paused()
	check(not Native.available() and not Native.review_due(), "eklenti yokken puan soruluyor")
	var f := FakeNative.new()
	Native.fake = f
	Native.invite("ABCDE")
	check(f.log[0][0] == "share" and "ABCDE" in f.log[0][1], "davette oda kodu yok")
	Profile.played = 1
	check(not Native.review_due(t), "yeni oyuncuya puan soruldu")
	Profile.played = 5
	check(Native.review_due(t), "altın madalyadan sonra puan sorulmadı")
	Native.review(t)
	Native.gold()
	check(f.log.back() == ["review"] and not Native.review_due(t + 86400.0) and Native.review_due(t + 61 * 86400.0), "puan sorma aralığı yanlış")
	Native._gold = false
	check(not Native.review_due(t + 61 * 86400.0), "altın madalya yokken puan soruldu")
	# Bildirim: yalnız isteyene, bütün canların dolacağı ana
	Profile.plus = false
	Profile.hearts = 2
	Profile.hearts_at = t
	f.log.clear()
	Profile.notify = false
	Native.paused()
	check(f.log.is_empty(), "istemeyene bildirim kuruldu")
	Profile.notify = true
	Native.paused()
	check(f.log.size() == 1 and absf(f.log[0][1] - 2700.0) < 3.0, "bildirim zamanı yanlış: %s" % [f.log])
	Profile.hearts = 5
	f.log.clear()
	Native.paused()
	check(f.log.is_empty(), "can doluyken bildirim kuruldu")
	Native.resumed()
	check(f.log == [["cancel"]], "oyuna dönünce bildirim silinmedi")
	Profile.notify = false
	# Game Center: parti bitince en yüksek kupa ve haftanın kupası gider
	var mon := 1766966400.0   # 2025-12-29 pazartesi 00:00 UTC
	check(Profile.week_of(mon) == Profile.week_of(mon - 1.0) + 1 and Profile.week_of(mon + 604799.0) == Profile.week_of(mon), "hafta pazartesi değişmiyor")
	var now := Time.get_unix_time_from_system()
	Profile.trophies = 100
	Profile.best_trophies = 120
	Profile.week_no = Profile.week_of(now) - 1
	Profile.week_cups = 500
	f.log.clear()
	Native.gc_start()
	check(f.log == [["gc_start"], ["gc", Native.GC_ALL, 120]], "geçen haftanın kupası yollandı: %s" % [f.log])
	f.log.clear()
	Profile.add_party_place(1)
	check(Profile.week_cups == 30 and f.log == [["gc", Native.GC_ALL, 130], ["gc", Native.GC_WEEK, 30]], "Game Center skoru yanlış: %s" % [f.log])
	Profile.add_party_place(3)
	check(Profile.week_cups == 30 and Profile.trophies == 122, "kaybedilen kupa haftadan düştü")
	check(not Native.gc_open(), "girişsiz Game Center açıldı")
	f.gc = true
	check(Native.gc_open(), "Game Center açılmadı")
	Native.fake = null
	check(not Native.gc_open(), "eklenti yokken Game Center")
	f.free()


## İndirim yüzdeleri ve eksik elmasa uygun paket.
func _test_offers() -> void:
	var store := FakeStore.new()
	var iap := Iap.new()
	root.add_child(iap)
	var was := Iap.inst
	Iap.inst = iap
	check(Iap.yearly_saving() == 0 and Iap.gem_bonus("emulabs_gems_7000") == 0 and Iap.pack_for(10) == "" and not Iap.can_offer_plus(), "fiyat yokken teklif çıkıyor")
	iap.connect_store(store)
	var list := []
	for p in [["plus_weekly", "49.99"], ["plus_monthly", "129.99"], ["plus_yearly", "799.99"], ["gems_500", "39.99"], ["gems_1200", "79.99"], ["gems_3000", "179.99"], ["gems_7000", "349.99"]]:
		list.append({"id": "emulabs_" + p[0], "displayPrice": "₺" + p[1], "price": p[1]})
	iap._on_response("products", {"result": "success", "products": list})
	check(Iap.yearly_saving() == 49, "yıllık indirim yanlış: %d" % Iap.yearly_saving())
	check(Iap.GEMS.keys().map(Iap.gem_bonus) == [0, 20, 33, 60], "paket kazancı yanlış: %s" % [Iap.GEMS.keys().map(Iap.gem_bonus)])
	check(Iap.pack_for(500) == "emulabs_gems_500" and Iap.pack_for(501) == "emulabs_gems_1200" and Iap.pack_for(9000) == "emulabs_gems_7000", "eksik elmasa yanlış paket")
	Profile.member = false
	check(Iap.can_offer_plus(), "üyelik teklif edilemiyor")
	Profile.member = true
	check(not Iap.can_offer_plus(), "üyeye üyelik teklif edildi")
	Profile.member = false
	Profile.plus = false
	# "Reklamsız oyna": yalnız az önce reklam görene, günde bir
	Profile.upsell_day = ""
	Ads._last_inter = -INF
	check(not Ads.upsell_due(), "reklam görmeyene teklif çıktı")
	Ads._last_inter = Ads.now()
	check(Ads.upsell_due(), "reklamdan sonra teklif çıkmadı")
	Ads.upsell_shown()
	check(not Ads.upsell_due(), "teklif aynı gün iki kez çıktı")
	Ads._last_inter = -INF
	# 30 dakika oyun kapalıyken bittiyse de açılışta anlaşılır
	Profile.pass_over = false
	Profile.pass_until = Time.get_unix_time_from_system() - 100.0
	check(Profile.tick_passes() and Profile.pass_over and Profile.pass_until == 0.0, "kapalıyken biten Plus anlaşılmadı")
	Profile.pass_over = false
	Iap.inst = was
	iap.free()
	store.free()


## App Store taklidi: istekleri kaydeder, cevabı testin kendisi yollar.
class FakeStore extends Object:
	signal response(what: String, data: Dictionary)
	var calls: Array = []

	func request(what: String, data: Dictionary) -> int:
		calls.append([what, data])
		return 0


## Satın alma: elmas bir kez verilir, üyelik açılır/kapanır, iptal ve hata düğmeyi kilitlemez.
func _test_iap() -> void:
	var store := FakeStore.new()
	var iap := Iap.new()
	root.add_child(iap)
	iap.connect_store(store)
	check(store.calls[0][0] == "setAutoFinish" and store.calls[0][1].autoFinish == false, "satın alma teslimden önce bitiriliyor")
	Profile.diamonds = 100
	Profile.txns = []
	Profile.plus = false
	Profile.member = false
	Profile.pass_until = 0.0
	iap.buy("emulabs_gems_500")
	check(not iap.busy, "fiyatı gelmemiş ürün satılıyor")
	iap._on_response("products", {"result": "success", "products": [{"id": "emulabs_gems_500", "displayPrice": "₺1"}, {"id": "emulabs_plus_weekly", "displayPrice": "₺2"}]})
	iap.buy("emulabs_gems_500")
	check(iap.busy and store.calls.back() == ["purchase", {"productID": "emulabs_gems_500"}], "satın alma isteği gitmedi")
	var bought := {"result": "success", "productID": "emulabs_gems_500", "transactionID": "7", "purchasedQuantity": "1"}
	iap._on_response("purchase", bought)
	check(Profile.diamonds == 600 and not iap.busy, "elmas eklenmedi")
	check(store.calls.back() == ["finishTransaction", {"transactionID": "7"}], "işlem bitirilmedi")
	iap._on_response("purchase", bought)
	check(Profile.diamonds == 600, "aynı işlem iki kez elmas verdi")
	for r in ["userCancelled", "pending", "error", "unverified"]:
		iap.buy("emulabs_gems_500")
		iap._on_response("purchase", {"result": r})
		check(not iap.busy and Profile.diamonds == 600, "satın alma sonucu yanlış: " + r)
	var week := {"productID": "emulabs_plus_weekly"}
	iap._on_response("transactionCurrentEntitlements", {"result": "success", "transactions": [week]})
	check(Profile.plus, "üyelik açılmadı")
	iap._on_response("transactionCurrentEntitlements", {"result": "error"})
	check(Profile.plus, "bağlantı hatası üyeliği kapattı")
	for bad in [week.merged({"error": "x"}), week.merged({"revocationDate": "x"}), {"productID": "emulabs_gems_500"}]:
		iap._on_response("transactionCurrentEntitlements", {"result": "success", "transactions": [bad]})
		check(not Profile.plus, "geçersiz işlem üyelik açtı")
	# Deneme build'inde aboneliği yok sayma; yayın build'inde işaret kalmış olsa da etkisiz
	var ent := {"result": "success", "transactions": [week]}
	var ads_cfg := "user://test_ads.cfg"
	for c in [["ca-app-pub-3940256099942544/1712485313", true], ["ca-app-pub-1111111111111111/2222222222", false]]:
		var f := ConfigFile.new()
		f.set_value("ads", "rewarded", c[0])
		f.save(ads_cfg)
		check(Iap.test_build(ads_cfg) == c[1], "deneme build'i yanlış tanındı: " + c[0])
	DirAccess.remove_absolute(ads_cfg)
	check(not Iap.test_build("user://yok.cfg"), "ayar dosyası yokken deneme build'i sayıldı")
	var was_testing := Iap.testing
	Iap.testing = true
	iap._on_response("transactionCurrentEntitlements", ent)
	iap.ignore_plus(true)
	check(not Profile.member and not Profile.plus and Profile.heart_cap() == 5, "abonelik yok sayılmadı")
	iap._on_response("transactionCurrentEntitlements", ent)
	iap._on_response("purchase", {"result": "success", "productID": "emulabs_plus_weekly", "transactionID": "80"})
	iap._on_response("transactionCurrentEntitlements", ent)
	check(not Profile.member, "Apple cevabı ya da yenileme yok sayılan aboneliği açtı")
	Iap.testing = false
	iap._on_response("transactionCurrentEntitlements", ent)
	check(Profile.member, "yayın build'inde abonelik yok sayıldı")
	Iap.testing = true
	iap.ignore_plus(false)
	check(Profile.member and Profile.plus, "abonelik geri açılmadı")
	iap.ignore_plus(true)
	iap.buy("emulabs_plus_weekly")
	iap._on_response("purchase", {"result": "success", "productID": "emulabs_plus_weekly", "transactionID": "81"})
	iap._on_response("transactionCurrentEntitlements", ent)
	check(Profile.member and not Profile.sub_off, "yeniden satın alınan üyelik açılmadı")
	iap.start_free()
	iap._on_response("transactionCurrentEntitlements", ent)
	check(not Profile.member, "deneme build'i Plus ile açıldı")
	iap.restore()
	iap._on_response("appStoreSync", {"result": "success"})
	iap._on_response("transactionCurrentEntitlements", ent)
	check(Profile.member and not iap.busy, "geri yükleme üyeliği açmadı")
	Iap.testing = false
	iap.start_free()
	check(Profile.member, "yayın build'i üyeliği kapattı")
	Iap.testing = was_testing
	iap._on_response("transactionCurrentEntitlements", {"result": "success", "transactions": []})
	# Açılışta gelen yenileme sessizce açılır; "satın alındı" yalnız oyuncu gerçekten alınca, bir kez çıkar
	var said := []
	iap.bought.connect(func(x): said.append(x))
	iap.notice.connect(func(x): said.append(x))
	iap._on_response("purchase", {"result": "success", "productID": "emulabs_plus_weekly", "transactionID": "82"})
	iap._on_response("transactionCurrentEntitlements", ent)
	check(Profile.member and said.is_empty(), "açılışta gelen yenileme satın alma yazısı çıkardı: %s" % [said])
	iap._on_response("transactionCurrentEntitlements", {"result": "success", "transactions": []})
	iap.buy("emulabs_plus_weekly")
	iap._on_response("purchase", {"result": "success", "productID": "emulabs_plus_weekly", "transactionID": "83"})
	iap._on_response("transactionCurrentEntitlements", ent)
	iap._on_response("transactionCurrentEntitlements", ent)
	check(said.size() == 1, "satın alınca yazı bir kez çıkmadı: %s" % [said])
	iap._on_response("transactionCurrentEntitlements", {"result": "success", "transactions": []})
	# Plus ayrıcalıkları: günlük elmas, 8 can, özel taç, altın ad; üyelik bitince gider
	iap._on_response("transactionCurrentEntitlements", {"result": "success", "transactions": [week]})
	var d0 := Profile.diamonds
	Profile.plus_day = ""
	check(Profile.claim_plus("2026-01-01") == 50 and Profile.claim_plus("2026-01-01") == 0 and Profile.claim_plus("2026-01-02") == 50 and Profile.diamonds == d0 + 100, "Plus günlük elması yanlış")
	check(Profile.heart_cap() == 8 and Profile.hearts == 8, "Plus canı 8 değil")
	check(Profile.owns("plustac") and not Profile.buy_item("plustac"), "Plus tacı üyede açık değil ya da satılıyor")
	Profile.outfit = {}
	Profile.toggle_equip("plustac")
	check(Plush.player_look(0).plus and NetMatch.clean_outfit(Profile.shown_outfit()) == {"hat": "plustac"}, "Plus görünüşü odaya gitmiyor")
	check(NetMatch.clean_outfit({"hat": "plustac"}) == {}, "üye olmayan Plus tacı takıyor")
	iap._on_response("transactionCurrentEntitlements", {"result": "success", "transactions": []})
	check(not Profile.owns("plustac") and Profile.outfit == {} and Profile.claim_plus("2026-01-03") == 0 and Profile.heart_cap() == 5, "üyelik bitince ayrıcalık kaldı")
	# Reklamla 30 dakikalık Plus: günde 1, günlük elmas yok, süre bitince her şey kapanır
	var t0 := Time.get_unix_time_from_system()
	Profile.pass_day = ""
	check(Profile.start_pass(t0, "2026-01-05") and Profile.plus and not Profile.member and Profile.owns("plussaat"), "30 dakikalık Plus açılmadı")
	check(Profile.claim_plus("2026-01-05") == 0, "30 dakikalık Plus günlük elmas verdi")
	Profile.toggle_equip("plussaat")
	Profile.look_index = Plush.LOOKS.size() - 1
	check(Profile.look_unlocked(Profile.look_index) and Plush.LOOKS[Profile.look_index].plus, "Plus karakteri açılmadı")
	iap._on_response("transactionCurrentEntitlements", {"result": "success", "transactions": []})
	check(Profile.plus, "Apple cevabı 30 dakikalık Plus'ı kapattı")
	check(not Profile.tick_passes(t0 + 1799.0) and Profile.tick_passes(t0 + 1801.0), "30 dakikalık Plus süresi yanlış")
	check(not Profile.plus and Profile.outfit == {} and Profile.look_index == 0 and not Profile.start_pass(t0, "2026-01-05"), "30 dakikalık Plus bitince ayrıcalık kaldı")
	# Reklamla 24 saat deneme
	Profile.owned = []
	Profile.trials = {}
	check(not Profile.start_trial("tac") and Profile.start_trial("kasket") and not Profile.start_trial("kasket"), "deneme listesi yanlış")
	Profile.toggle_equip("kasket")
	check(Profile.outfit.get("hat", "") == "kasket", "denenen parça giyilmedi")
	Profile.diamonds = 1000
	check(Profile.start_trial("kalp") and Profile.buy_item("kalp") and Profile.owned == ["kalp"], "denenen parça satın alınamadı")
	check(Profile.tick_passes(t0 + Profile.TRIAL_SECS + 60.0) and Profile.outfit == {"glasses": "kalp"}, "süresi dolan deneme üstte kaldı ya da alınan gitti: %s" % [Profile.outfit])
	for key: String in Shop.TRY:
		check(not Shop.item(key).is_empty() if not key.begins_with("look:") else Plush.LOOKS.any(func(l): return l.name == key.substr(5)), "deneme listesinde olmayan ürün: " + key)
	for slot in Shop.SLOTS:
		check(Shop.of_slot(slot).any(func(x): return x.get("plus", false)), "Plus'a özel parça yok: " + slot)
	# Bütün verileri silme: cihazdaki her şey gider, abonelik kalır
	Profile.member = true
	Profile.plus = true
	Profile.trophies = 90
	Profile.medals = {"ip": 0}
	Profile.wipe()
	check(Profile.diamonds == 265 and Profile.owned.is_empty() and Profile.outfit.is_empty() and Profile.trophies == 0 and Profile.medals.is_empty() and Profile.member, "veri silme eksik")
	Profile.member = false
	Profile.plus = false
	iap.restore()
	iap._on_response("appStoreSync", {"result": "success"})
	iap._on_response("transactionCurrentEntitlements", {"result": "success", "transactions": []})
	check(not iap.busy, "geri yükleme takılı kaldı")
	iap.free()
	store.free()


## Reklam kuralları: ilk partide yok, tek oyunda 3'te 1, arada 3 dk, üyeye hiç.
func _test_ads() -> void:
	# Yasal sayfalar oyunun dilinde açılır ve üç dilde de vardır
	var lang0 := Profile.lang
	for l in Tr.LANGS:
		Profile.lang = l
		for p in ["privacy", "terms", "support"]:
			check(FileAccess.file_exists("res://docs/" + Online.page(p).trim_prefix(Online.SITE)), "sayfa yok: %s" % Online.page(p))
	Profile.lang = lang0
	Profile.plus = false
	Profile.ad_parties = 0
	Ads._last_full = -INF
	Ads._singles = 0
	check(not Ads.party_done(), "ilk partide reklam")
	check(Ads.party_done(), "ikinci partide reklam yok")
	var shown := []
	for i in 6:
		Ads.single_started()
		shown.append(Ads.single_done())
	check(shown == [false, false, true, false, false, true], "tek oyun sıklığı yanlış: %s" % [shown])
	Ads._last_full = Ads.now()
	check(not Ads.party_done(), "üst üste reklam")
	Ads._last_full = -INF
	Profile.plus = true
	check(not Ads.party_done(), "üyeye reklam")
	var got := []
	Ads.reward(func(w): got.append(w))         # elmas: üye de reklam izlemeli
	Ads.reward_hearts(func(w): got.append(w))  # can: üyeye reklamsız
	Profile.plus = false
	Ads.reward(func(w): got.append(w))
	Ads.between(func(): got.append("geçti"))
	check(got == [false, true, false, "geçti"], "reklamsız cihazda akış durdu: %s" % [got])
	Profile.free_day = ""
	var d := Profile.diamonds
	for i in Ads.FREE_PER_DAY + 2:
		Ads.take_free()
	check(Profile.diamonds == d + Ads.FREE_PER_DAY * Ads.FREE_GEMS and Ads.free_left() == 0, "günlük bedava elmas sınırı")
	Profile.free_day = "2000-01-01"
	check(Ads.free_left() == Ads.FREE_PER_DAY, "ertesi gün hak yenilenmedi")
	var old_h := [Profile.hearts, Profile.hearts_at, Profile.heart_day, Profile.heart_used]
	Profile.hearts_at = Time.get_unix_time_from_system()
	Profile.heart_day = ""
	Profile.hearts = Profile.heart_cap()
	check(Ads.take_hearts() == 0 and Ads.hearts_left() == Ads.HEARTS_PER_DAY, "can doluyken reklam hakkı harcandı")
	for i in 7:
		Profile.hearts = 0
		check(Ads.take_hearts() == (2 if i < Ads.HEARTS_PER_DAY else 0), "günlük reklam canı sınırı")
	Profile.heart_day = ""
	Profile.hearts = Profile.heart_cap() - 1
	check(Ads.take_hearts() == 1 and Profile.hearts == Profile.heart_cap(), "reklam canı sınırı aştı")
	Profile.hearts = old_h[0]
	Profile.hearts_at = old_h[1]
	Profile.heart_day = old_h[2]
	Profile.heart_used = old_h[3]
	Profile.save()


## Sadeleşen modeller: aynı düzen, yüzler dışa bakar, her hâl bir öncekinden hafif.
func _test_lod() -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 3.0
	torus.outer_radius = 3.6
	for m in [Plush.sphere(1.0), Plush.capsule(0.5, 2.0), Plush.cylinder(1.0, 2.0), Plush.cylinder(0.6, 0.9, 0.75), Plush.cone(1.0, 2.0), torus]:
		var src: Array = m.get_mesh_arrays()
		var v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var nr: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var all := Lod.variants(m, v)
		check(all.size() >= 3, "%s: sadeleşen hâl yok" % m.get_class())
		var last := [-1.0, 1 << 30]
		for a in all:
			check(a[0] > last[0] and a[1].size() < last[1], "%s: hâller sıralı değil" % m.get_class())
			last = [a[0], a[1].size()]
			var bad := 0
			for i in range(0, a[1].size(), 3):
				var p := [a[1][i], a[1][i + 1], a[1][i + 2]]
				var face := (v[p[2]] - v[p[0]]).cross(v[p[1]] - v[p[0]])
				if face.length() > 0.0001 and face.dot(nr[p[0]] + nr[p[1]] + nr[p[2]]) < 0.0:
					bad += 1
			check(bad == 0, "%s: %d yüz içe bakıyor" % [m.get_class(), bad])
		check(Lod.of(m) is ArrayMesh and Lod.of(m).has_meta("lods"), "%s: modele çevrilmedi" % m.get_class())
	check(Lod.of(Plush.sphere(0.37)) == Lod.of(Plush.sphere(0.37)), "aynı küre paylaşılmıyor")
	check(Plush.wool(Color.RED) == Plush.wool(Color.RED), "aynı yün paylaşılmıyor")
	var a := Node3D.new()
	var b := Node3D.new()
	check(Plush.build_body(a, Plush.LOOKS[0]).mat != Plush.build_body(b, Plush.LOOKS[0]).mat, "iki karakter birlikte parlar")
	a.free()
	b.free()


func _init() -> void:
	_test_lod()
	_test_necklace()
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

	_test_lang()
	_test_switch()
	await _test_music()
	# Bu testler kayda yazar: gerçek kayıt dosyası geri konur
	var real := FileAccess.get_file_as_bytes(Profile.PATH)
	var had := FileAccess.file_exists(Profile.PATH)
	_test_iap()
	_test_offers()
	_test_native()
	_test_ads()
	_test_quests()
	_test_league()
	if had:
		FileAccess.open(Profile.PATH, FileAccess.WRITE).store_buffer(real)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Profile.PATH))

	_test_hearts()
	_test_earn()

	# Online: ayar yokken kapalı, hata değil
	check(not Online.enabled(), "ayarsız online kapalı olmalı")

	# Fighter güvenli dönüş: zıt yönde hata vermemeli
	var f := Fighter.new()
	var d := f._turn_toward(Vector3.FORWARD, Vector3.BACK)
	check(d.is_finite() and absf(d.length() - 1.0) < 0.01, "zıt yönde dönüş geçersiz")
	f.free()

	print("TESTS: %d kontrol, %d hata" % [_count, _fails])
	quit(1 if _fails > 0 else 0)


## Can: harcama, madalyada geri verme, zamanla dolma, saat geri alınması.
func _test_hearts() -> void:
	var old := [Profile.hearts, Profile.hearts_at, Profile.diamonds]
	var t0 := 1000000.0
	Profile.hearts = Profile.heart_cap()
	for i in Profile.heart_cap():
		check(Profile.spend_heart(t0), "can varken oyun başlamadı")
	check(Profile.hearts == 0 and not Profile.spend_heart(t0 + 1.0), "can yokken oyun başladı")
	check(Profile.settle_heart(true) == "" and Profile.hearts == 0, "harcanmayan can geri verildi")
	check(Profile.tick_hearts(t0 + Profile.HEART_SECS - 1.0) == 1.0 and Profile.hearts == 0, "can erken doldu")
	check(Profile.tick_hearts(t0 + Profile.HEART_SECS * 2.5) == Profile.HEART_SECS * 0.5 and Profile.hearts == 2, "iki can dolmalıydı")
	check(Profile.spend_heart(t0 + Profile.HEART_SECS * 2.5) and Profile.hearts == 1, "can düşmedi")
	check(Profile.settle_heart(true) != "" and Profile.hearts == 2, "madalyada can geri gelmedi")
	Profile.settle_heart(true)
	check(Profile.hearts == 2, "can iki kez geri verildi")
	Profile.spend_heart(t0 + Profile.HEART_SECS * 2.5)
	Profile.settle_heart(false)
	check(Profile.hearts == 1, "kaybedince can gitmeli")
	check(Profile.tick_hearts(5.0) == Profile.HEART_SECS and Profile.hearts == 1, "saat geri alınınca süre bozuldu")
	check(Profile.tick_hearts(t0 * 9.0) == 0.0 and Profile.hearts == Profile.heart_cap(), "canlar dolmadı ya da sınırı aştı")
	Profile.hearts = 1
	Profile.diamonds = Profile.HEARTS_PRICE - 1
	check(not Profile.refill_hearts() and Profile.hearts == 1, "elmassız can doldu")
	Profile.diamonds = Profile.HEARTS_PRICE
	check(Profile.refill_hearts() and Profile.hearts == Profile.heart_cap() and Profile.diamonds == 0, "elmasla can dolmadı")
	Profile.hearts = old[0]
	Profile.hearts_at = old[1]
	Profile.diamonds = old[2]
	Profile.save()


## Elmas kazancı: rekor madalya tam ödül, tekrar küçük ödül, günlük sınır.
func _test_earn() -> void:
	var old := [Profile.diamonds, Profile.medals.duplicate(), Profile.earned_today, Profile.earned_day]
	Profile.diamonds = 0
	Profile.medals = {}
	Profile.earned_day = Time.get_date_string_from_system()
	Profile.earned_today = 0
	Medals.grant("boling", 2)
	check(Profile.diamonds == MiniGames.MEDAL_REWARD[2] and Profile.earned_today == 0, "ilk bronz tam ödül vermedi ya da sınıra sayıldı")
	Medals.grant("boling", 0)
	check(Profile.diamonds == MiniGames.MEDAL_REWARD[2] + MiniGames.MEDAL_REWARD[0], "altın rekoru tam ödül vermedi")
	var d := Profile.diamonds
	Medals.grant("boling", 0)
	check(Profile.diamonds == d + MiniGames.MEDAL_REPEAT[0] and Profile.earned_today == MiniGames.MEDAL_REPEAT[0], "tekrar altın küçük ödül vermedi")
	check(Medals.last_reward == MiniGames.MEDAL_REPEAT[0], "kazanana 2 katı reklamı çıkmıyor")
	d = Profile.diamonds
	Medals.grant("boling", 1, false)
	check(Profile.diamonds == d + MiniGames.MEDAL_REPEAT[1] and Medals.last_reward == 0, "kaybedene 2 katı reklamı çıkıyor ya da madalya elması verilmedi")
	check(Profile.medals["boling"] == 0, "kötü madalya rekoru bozdu")
	Profile.earned_today = Profile.DAILY_EARN_CAP - 3
	check(Profile.earn_diamonds(20) == 3 and Profile.earned_today == Profile.DAILY_EARN_CAP, "günlük sınır aşıldı")
	check(Profile.earn_diamonds(5) == 0, "sınır dolunca elmas verildi")
	check(Profile.earn_diamonds(5, "2099-01-01") == 5 and Profile.earned_today == 5, "yeni günde sınır sıfırlanmadı")
	check(Profile.earn_diamonds(-4, "2099-01-01") == 0, "eksi kazanç kabul edildi")
	Profile.diamonds = old[0]
	Profile.medals = old[1]
	Profile.earned_today = old[2]
	Profile.earned_day = old[3]
	Profile.save()


## Günlük görevler: her gün üç farklı görev, bir kez ödül, dünün ödülü kaybolmaz.
func _test_quests() -> void:
	var seen := {}
	for d in 40:
		var day := Time.get_date_string_from_unix_time(1767225600 + d * 86400)
		var ids := Quests.ids(day)
		check(ids.size() == 3 and ids[0] != ids[1] and ids[1] != ids[2] and ids[0] != ids[2], "aynı güne tekrar eden görev: " + day)
		for id in ids:
			seen[id] = true
			check(Quests.ALL.has(id), "bilinmeyen görev: %s" % id)
		check(not MiniGames.info(Quests.game_of(day)).is_empty(), "görevin oyunu yok: " + day)
	check(seen.size() == Quests.ALL.size(), "hiç gelmeyen görev var")
	var sum := 0
	for r in Quests.REWARD:
		sum += r
	check(sum + Profile.DAILY_EARN_CAP == 250, "günlük elmas toplamı 250 değil")
	# play + medal + gold günü
	var day := ""
	for d in 6:
		day = Time.get_date_string_from_unix_time(1767225600 + d * 86400)
		if Quests.ids(day) == ["play", "medal", "gold"]:
			break
	Profile.quest_day = ""
	Profile.diamonds = 0
	check(Quests.claim(0, day) == 0, "yapılmayan görev ödül verdi")
	check(not Quests.on_game("ip", false, -1, day), "tek oyunla görev bitti")
	check(Quests.on_game("ip", true, 0, day), "altın görevi bitmedi")
	check(Quests.on_game("ip", true, 1, day), "3 oyun görevi bitmedi")
	check(not Quests.on_game("ip", true, 0, day), "biten görev yeniden bitti dedi")
	check(Quests.claim(0, day) == 15 and Quests.claim(0, day) == 0 and Profile.diamonds == 15, "ödül bir kez verilmedi")
	Profile._loaded = false
	Profile.quest_got = []
	Profile.load_data()
	check(Quests.claim(0, day) == 0, "alınan ödül kaydedilmedi")
	Profile.wipe()
	check(Quests.claim(0, day) == 0, "veri silince görev ödülü yeniden alındı")
	Profile.diamonds = 0
	var next := Quests.today("2027-03-01")
	check(Profile.diamonds == 45 and next.all(func(q): return q.n == 0 and not q.ready and not q.got), "gün değişince ödül kayboldu ya da sayaç kaldı")
	Quests.today("2027-03-01")
	check(Profile.diamonds == 45, "dünün ödülü iki kez verildi")


## Lig ödülü: her lig bir kez, kupa düşse de hak kalır, ödül parçası satılmaz.
func _test_league() -> void:
	Profile.wipe()
	Profile.diamonds = 100000
	for i in range(1, Rank.TIERS.size()):
		var t: Dictionary = Rank.TIERS[i]
		check(t.has("gems") != t.has("item"), "lig ödülü eksik: " + t.name)
		check(not Profile.claim_league(i), "ulaşılmayan lig ödül verdi")
		if t.has("item"):
			check(int(Shop.item(t.item).league) == i and not Profile.buy_item(t.item), "lig parçası satın alındı")
	check(not Profile.claim_league(0), "ilk lig ödül verdi")
	Profile.trophies = 899
	Profile.add_party_place(1)
	Profile.trophies = 0
	Profile.diamonds = 0
	for i in range(1, Rank.TIERS.size()):
		check(Profile.claim_league(i) and not Profile.claim_league(i), "lig ödülü bir kez verilmedi: %d" % i)
	check(Profile.diamonds == 150 and Profile.owns("ligtac") and Profile.owns("ligmadalyon"), "lig ödülleri eksik")
	check(NetMatch.clean_outfit({"hat": "ligtac"}) == {"hat": "ligtac"}, "lig parçası odada görünmüyor")
	Profile._loaded = false
	Profile.league_got = []
	Profile.load_data()
	check(not Profile.league_ready(4), "alınan lig ödülü kaydedilmedi")
	Profile.wipe()
	check(not Profile.league_ready(1), "veri silince lig hakkı kaldı")


## Kolyenin önü ağzın (y 0.12) altında ve gövdenin dışında durur.
func _test_necklace() -> void:
	for it in Shop.of_slot("necklace"):
		var n := Node3D.new()
		Plush.necklace(n, it)
		var hold: Node3D = n.get_child(0)
		var front: Vector3 = hold.transform * Vector3(0, 0, -0.62)
		check(front.y < 0.02 and front.y > -0.3, "kolye ağızda ya da karında: %s %s" % [it.name, front])
		check(front.z < -0.6, "kolye gövdenin içinde: " + it.name)
		n.free()
