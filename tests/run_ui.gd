extends SceneTree
## Yerleşim testi (pencere açmaz): ikon-yazı hizası, mağaza kartları ve önizleme kadrajı.
## godot --headless --path . --script res://tests/run_ui.gd
## UI_RES=0|1|2 yalnız o ekran boyunu dener (üçü yan yana koşsun diye); verilmezse hepsi.

var fails := 0
var checks := 0


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: ", msg)


func _initialize() -> void:
	_run()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


## Aynı yatay satırdaki ikon ve yazıların dikey ortası aynı olmalı.
func _rows(node: Node, where: String) -> void:
	for h in node.find_children("*", "HBoxContainer", true, false):
		var icons: Array = h.get_children().filter(func(c): return c is Icons.View or c is Rank.Badge)
		for ic in icons.filter(func(x): return x.is_visible_in_tree()):
			for l in h.get_children():
				if (l is Label or l is VBoxContainer) and l.visible:
					var d := absf(ic.get_global_rect().get_center().y - l.get_global_rect().get_center().y)
					check(d <= 1.6, "%s: ikon-yazı hizası %.1f px kayık (%s)" % [where, d, ic.get("icon")])


class FakeNative extends Object:
	signal notify_answer(granted: bool)

	func share(_t: String) -> void: pass
	func review() -> void: pass
	func ask_notify() -> void: notify_answer.emit(true)
	func notify_in(_s: float, _t: String, _b: String) -> void: pass
	func cancel_notify() -> void: pass
	func gc_start() -> void: pass
	func gc_score(_b: String, _v: int) -> void: pass
	func gc_open() -> bool: return false


class FakeStore extends Object:
	signal response(what: String, data: Dictionary)

	func request(_what: String, _data: Dictionary) -> int:
		return 0


func _run() -> void:
	await process_frame
	Iap.testing = true   # Ayarlar'daki deneme düğmesi de ölçülsün
	Iap.boot(root)
	Iap.inst.connect_store(FakeStore.new())
	for id in Iap.PLUS + Iap.GEMS.keys():
		Iap.inst.prices[id] = "₺1.299,99"
	Iap.inst.amounts = {"emulabs_plus_monthly": 129.99, "emulabs_plus_yearly": 799.99, "emulabs_gems_500": 39.99,
		"emulabs_gems_1200": 79.99, "emulabs_gems_3000": 179.99, "emulabs_gems_7000": 349.99}
	Native.fake = FakeNative.new()   # can penceresindeki bildirim düğmesi de ölçülsün
	Profile.notify = false
	var sizes := [Vector2i(1560, 720), Vector2i(1280, 720), Vector2i(1280, 960)]
	var only := OS.get_environment("UI_RES")
	for res in sizes if only == "" else [sizes[int(only)]]:
		root.size = res
		for lang in ["tr", "en", "es"]:
			Profile.lang = lang
			Tr.apply()
			var m = load("res://scripts/menu.gd").new()
			root.add_child(m)
			await _frames(4)
			var tag := "%s %s" % [res, lang]
			_rows(m, "menü " + tag)
			# Üst kartlar: içerik yatayda da ortada
			for rb in m.find_children("*", "Control", true, false).filter(func(c): return c is Rank.Badge):
				var row: Control = rb.get_parent()
				if row.get_parent() is Button:
					var box: Rect2 = row.get_parent().get_global_rect()
					var last: Control = row.get_child(row.get_child_count() - 1)
					var left: float = rb.get_global_rect().position.x - box.position.x
					var right: float = box.end.x - last.get_global_rect().end.x
					check(absf(left - right) <= 2.0 and left >= 6.0, "%s: kupa kartı ortalı değil %.0f/%.0f" % [tag, left, right])
			await _modals(m, tag)
			await _gems(m, tag)
			await _board(m, tag)
			await _hud(tag)
			await _pause(tag)
			await _emotes(tag)
			await _leave(tag)
			_showcase(m, tag)
			await _inventory(m, tag)
			m._open_shop("hat")
			await _frames(4)
			_rows(m, "mağaza " + tag)
			var shop = m.find_children("*", "HBoxContainer", true, false).filter(func(n): return n.has_method("_set_tab"))[0]
			for t in ["gems", "look", "hat", "glasses", "necklace", "watch", "shoes"]:
				shop._set_tab(t)
				await _frames(3)
				for card in shop._grid.get_children():
					var v: Control = card.get_child(0)
					var price: Control = v.get_child(v.get_child_count() - 1)
					var gap: float = card.get_global_rect().end.y - price.get_global_rect().end.y
					check(gap >= 12.0, "%s %s: fiyat kartın altına değiyor (%.0f px)" % [tag, t, gap])
					check(v.get_child(0).get_global_rect().position.y >= card.get_global_rect().position.y + 6.0, "%s %s: yazı kartın üstüne taşıyor" % [tag, t])
			await _bought(m, shop, tag)
			shop._set_tab("hat")
			await _frames(3)
			# En az 2 sıra x 3 ürün kutunun içinde tam görünür
			var view: Rect2 = shop._grid.get_parent().get_parent().get_parent().get_global_rect()
			for k in 6:
				check(view.grow(0.5).encloses(shop._grid.get_child(k).get_global_rect()), "%s: mağazada %d. ürün tam görünmüyor" % [tag, k + 1])
			await _shop_extras(m, shop, tag)
			_preview(shop, tag)
			var sd: Control = m._ui.get_child(m._ui.get_child_count() - 1)
			await _plus(m, tag)
			shop._set_tab("gems")
			shop._store_action()
			check(m._ui.get_child(m._ui.get_child_count() - 1) != sd, tag + ": İNCELE üyelik penceresini açmadı")
			m.free()
			await _lobby(tag)
			await _winner(tag)
	await _heart_flow()
	await _delete_flow()
	_intro_bar()
	for it in Shop.ITEMS:
		var C = load("res://scripts/shop_ui.gd")._ItemIcon
		var area := Vector2(176, 92)
		var sz: Vector2 = C.bounds(it).size * C.card_scale(it, area)
		check(sz.x <= area.x and sz.y <= area.y, "ikon kart alanından taşıyor: " + it.name)
		check(maxf(sz.x, sz.y) >= 80.0, "ikon küçük kalıyor: %s %s" % [it.name, sz])
	print("YERLEŞİM: ", checks, " kontrol, ", fails, " hata")
	quit(1 if fails > 0 else 0)


## Tanıtım ekranındaki sayaç dolgusu yuvarlak barın dışına taşmamalı.
func _intro_bar() -> void:
	var T = load("res://scripts/game_intro.gd")._Track
	var sz := Vector2(560, 52)
	var r := sz.y / 2.0
	for i in range(0, 1001):
		var pts: PackedVector2Array = T.fill_shape(sz, i / 1000.0)
		if pts.is_empty():
			check(i < 10, "sayaç dolgusu boş: %d" % i)
			continue
		check(not Geometry2D.triangulate_polygon(pts).is_empty(), "sayaç dolgusu çizilemiyor: %d" % i)
		var far := 0.0
		for p in pts:
			far = maxf(far, p.distance_to(Vector2(clampf(p.x, r, sz.x - r), r)))
		check(far <= r, "sayaç dolgusu bardan taşıyor: %d" % i)


## Her pencere ekrana sığmalı, içindeki yazılar kartından taşmamalı.
func _modals(m, tag: String) -> void:
	var vs: Vector2 = m.get_viewport().get_visible_rect().size
	for fn in ["_open_rank", "_open_rank_ready", "_open_quests", "_open_quests_ready", "_open_profile", "_open_picker", "_open_clan", "_open_friends", "_open_modes", "_open_settings", "_open_shop", "_open_inventory", "_open_hearts", "_open_pass", "_confirm_delete"]:
		Profile.hearts = 0 if fn == "_open_hearts" else Profile.heart_cap()
		Profile.hearts_at = Time.get_unix_time_from_system()
		if fn == "_open_rank_ready":
			Profile.best_trophies = 900
			Profile.league_got = [1]
		if fn == "_open_quests_ready":
			Quests.today()
			for id in Quests.ALL:
				Profile.quest_n[id] = 9
			Profile.quest_got = [Quests.ids(Profile.quest_day)[0]]
		m._refresh_league()
		m._refresh_quests()
		check(m._rank_dot.visible == (fn == "_open_rank_ready"), tag + " " + fn + ": lig ödülü noktası yanlış")
		m.call(fn.trim_suffix("_ready"))
		await create_timer(0.3).timeout
		var dim: Control = m._ui.get_child(m._ui.get_child_count() - 1)
		var r: Rect2 = dim.get_child(0).get_global_rect()
		check(Rect2(Vector2.ZERO, vs).encloses(r), "%s %s: pencere ekrana sığmıyor %s / %s" % [tag, fn, r, vs])
		_rows(dim, fn + " " + tag)
		if fn == "_open_picker":
			var cards: Array = dim.find_children("*", "GridContainer", true, false)[0].get_children()
			check(cards.size() == MiniGames.LIST.size() + 1, tag + ": oyun kartı eksik (rastgele + oyunlar)")
			_levels(dim, tag)
			var sc: ScrollContainer = dim.find_children("*", "ScrollContainer", true, false)[0]
			var hint: Control = dim.find_children("*", "Control", true, false).filter(func(x): return x is UI.MoreHint)[0]
			check(hint.more(), tag + ": aşağıda başka oyun olduğu belli değil")
			var low: float = sc.get_global_rect().end.y
			check(cards.any(func(c): return c.get_global_rect().position.y < low - 20.0 and c.get_global_rect().end.y > low + 20.0), tag + ": alttaki sıra yarım görünmüyor")
			for c in cards:
				for l in c.find_children("*", "Label", true, false):
					check(c.get_global_rect().encloses(l.get_global_rect()), "%s: oyun kartından yazı taşıyor: %s" % [tag, l.text])
			for g in MiniGames.LIST:
				check(m.GAME_KINDS.filter(func(k): return g.id in k[2]).size() == 1, "oyun tek bir türde değil: " + g.id)
		if fn == "_open_modes":
			for c in dim.find_children("*", "Button", true, false):
				for l in c.find_children("*", "Label", true, false):
					check(c.get_global_rect().grow(-10.0).encloses(l.get_global_rect()), "%s: oynama kartından yazı taşıyor: %s" % [tag, l.text])
					check(l.get_visible_line_count() >= l.get_line_count(), "%s: oynama kartında yazı kesik: %s" % [tag, l.text])
				for iv in c.find_children("*", "Control", true, false).filter(func(x): return x is Icons.View):
					var head: Rect2 = iv.get_parent().get_parent().get_global_rect()
					check(head.grow(-12.0).encloses(iv.get_global_rect()), tag + ": oynama kartının simgesi kenara yapışık")
		if fn == "_open_friends":   # klavye açılınca kod alanı ve KATIL görünür kalır
			var e: LineEdit = dim.find_children("*", "LineEdit", true, false)[0]
			e.grab_focus()
			UI.KeyboardLift.fake = vs.y * 0.55
			await _frames(3)
			var er := e.get_global_rect()
			check(er.position.y >= 0.0 and er.end.y + 80.0 <= vs.y * 0.45, "%s: klavye kod alanını örtüyor %s / %s" % [tag, er, vs])
			UI.KeyboardLift.fake = 0.0
			await _frames(3)
			check(dim.get_child(0).get_global_rect().is_equal_approx(r), tag + ": klavye kapanınca pencere yerine dönmedi")
		if fn == "_open_settings":
			await _privacy(dim, tag, vs)
		if fn == "_open_profile":
			_profile_name(dim, tag)
		if fn.begins_with("_open_rank") or fn.begins_with("_open_quests"):
			var party: Control = m._quest_b.get_parent().get_parent().get_parent()
			var pr := party.get_global_rect()
			check(pr.end.y <= vs.y - 20.0 and pr.end.x <= vs.x - 28.0 and pr.size.x <= m.CARD_W + 1.0, "%s: parti kartı taşıyor %s / %s" % [tag, pr, vs])
			for b in [m._quest_b] + dim.find_children("*", "Button", true, false):
				for l in b.find_children("*", "Label", true, false):
					check(b.get_global_rect().grow(-4.0).encloses(l.get_global_rect()), "%s %s: düğmeden yazı taşıyor: %s %s %s" % [tag, fn, l.text, l.get_global_rect(), b.get_global_rect()])
			var claim: Array = dim.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("title") and b.get_meta("title").text == "ÖDÜLÜ AL")
			check(claim.size() == (3 if fn == "_open_rank_ready" else (2 if fn == "_open_quests_ready" else 0)), "%s %s: ödül düğmesi sayısı %d" % [tag, fn, claim.size()])
			if not claim.is_empty():
				var was := Profile.diamonds
				var at := dim.get_index()
				claim[0].pressed.emit()
				await _frames(3)
				check(Profile.diamonds > was, tag + " " + fn + ": ödül verilmedi")
				var again: Array = m._ui.get_children().filter(func(x): return x is ColorRect)
				check(again.size() == 1, tag + " " + fn + ": pencere yenilenmedi")
				for x in m._ui.get_children().slice(at):
					x.free()
			Profile.best_trophies = 0
			Profile.league_got = []
			Profile.quest_n = {}
			Profile.quest_got = []
			m._refresh_league()
			m._refresh_quests()
		if is_instance_valid(dim):
			dim.free()


## Plus bölümü, reklamla deneme, elmas düğmesi, "30 dakika Plus".
func _shop_extras(m, shop, tag: String) -> void:
	var vs := root.get_visible_rect()
	var old := [Profile.owned, Profile.outfit, Profile.trials, Profile.look_index, Profile.pass_day]
	Profile.owned = []
	Profile.outfit = {}
	Profile.trials = {}
	Ads.fake = true
	for t in ["look", "hat", "glasses", "necklace", "watch", "shoes", "emote"]:
		shop._set_tab(t)
		await _frames(2)
		# Plus ürünleri: her türde en az 6, listenin en sonunda; ayrı başlık yok
		var kids: Array = shop._grid.get_children().filter(func(c): return not c.is_queued_for_deletion())
		var plus: Array = []
		if t == "emote":
			plus = Pixel.plus_emotes()
		elif t == "look":
			plus = Plush.LOOKS.filter(func(l): return l.get("plus", false))
		else:
			plus = Shop.of_slot(t).filter(func(x): return x.get("plus", false))
			var ids: Array = kids.map(func(c): return c.get_meta("id"))
			check(ids.slice(-plus.size()) == plus.map(func(x): return x.id), "%s: Plus ürünleri sonda değil: %s" % [tag, t])
		check(plus.size() >= 6 and kids.size() > plus.size(), "%s: Plus ürünleri eksik: %s" % [tag, t])
		_rows(shop, "Plus bölümü " + tag)
	shop._set_tab("hat")
	shop._select("kasket")
	await _frames(3)
	check(shop._try_b.visible, tag + ": deneme düğmesi yok")
	check(vs.encloses(shop.get_global_rect()), "%s: iki düğmeli mağaza taşıyor %s" % [tag, shop.get_global_rect()])
	for b in [shop._try_b, shop._action]:
		for l in b.find_children("*", "Label", true, false):
			check(b.get_global_rect().grow_side(SIDE_LEFT, -8).grow_side(SIDE_RIGHT, -8).encloses(l.get_global_rect()), "%s: mağaza düğmesinden yazı taşıyor: %s" % [tag, l.text])
	shop._try_b.pressed.emit()
	await _frames(3)
	check(Profile.outfit.get("hat", "") == "kasket" and Profile.owned.is_empty() and shop._try_b.visible, tag + ": reklamla deneme açılmadı")
	shop._select("fotr")
	check(not shop._try_b.visible, tag + ": denenemeyen üründe deneme düğmesi var")
	var pill: Control = m._ui.find_children("*", "PanelContainer", true, false).filter(func(p): return p.has_meta("to_gems"))[0]
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = pill.size / 2.0
	pill.gui_input.emit(e)
	check(shop.tab == "gems", tag + ": elmasa dokununca elmas sekmesi açılmadı")
	# Üst ortadaki düğme: komşularına değmez, yazısı içinde
	Profile.pass_day = ""
	await create_timer(0.6).timeout
	var pb: Button = m._pass_b
	check(pb.visible, tag + ": 30 dakikalık Plus düğmesi yok")
	check(not pb.get_global_rect().intersects(m._top.get_global_rect()) and pb.get_global_rect().position.x >= 30.0 + 226.0, "%s: Plus düğmesi komşusuna biniyor %s %s" % [tag, pb.get_global_rect(), m._top.get_global_rect()])
	for l in pb.find_children("*", "Label", true, false):
		check(pb.get_global_rect().encloses(l.get_global_rect()), "%s: Plus düğmesinden yazı taşıyor: %s %s %s" % [tag, l.text, pb.get_global_rect(), l.get_global_rect()])
	check(m._cam.unproject_position(Vector3(0, 2.0, 0)).y >= pb.get_global_rect().end.y - 4.0, tag + ": Plus düğmesi kulakların üstünde")
	_showcase(m, tag + " (Plus düğmeli)")
	Ads.fake = false
	Profile.owned = old[0]
	Profile.outfit = old[1]
	Profile.trials = old[2]
	Profile.look_index = old[3]
	Profile.pass_day = old[4]
	Profile.save()
	shop._set_tab("hat")
	await _frames(3)


## Satın alınca ekranın ortasında küçük kart çıkar (pencereyi kaplamaz); sekmeler büyük ve yana kayar.
func _bought(m, shop, tag: String) -> void:
	var vs := root.get_visible_rect()
	var old := [Profile.diamonds, Profile.owned.duplicate(), Profile.outfit.duplicate()]
	Profile.diamonds = 9999
	Profile.owned = []
	shop._set_tab("hat")
	shop._select("fotr")
	shop._on_action()
	await _frames(3)
	var cards: Array = m._ui.get_children().filter(func(c): return c.has_meta("bought"))
	check(Profile.owns("fotr") and cards.size() == 1, tag + ": satın alındı kartı çıkmadı")
	if cards.size() == 1:
		var r: Rect2 = cards[0].get_child(0).get_global_rect()
		check(r.get_center().distance_to(vs.get_center()) < 3.0, "%s: satın alındı kartı ortada değil %s" % [tag, r])
		check(r.size.x < 620.0 and r.size.y < 300.0, "%s: satın alındı kartı büyük %s" % [tag, r.size])
		cards[0].free()
	for b in shop._tabs.get_children():
		check(b.size.y >= 56.0, tag + ": mağaza sekmesi küçük")
	shop._set_tab("emote")
	await _frames(4)
	var on: Control = shop._tabs.get_child(shop._tabs.get_child_count() - 1)
	check(shop._tab_sc.get_global_rect().grow(1).encloses(on.get_global_rect()), "%s: seçili sekme görünmüyor" % tag)
	Profile.diamonds = old[0]
	Profile.owned = old[1]
	Profile.outfit = old[2]
	Profile.save()


## Gerçek akış: oyun 1 can alır, can yoksa oyun yerine pencere açılır.
func _delete_flow() -> void:
	var m = load("res://scripts/menu.gd").new()
	root.add_child(m)
	await _frames(3)
	var ok_btn := func(text: String):
		var hit: Array = m._ui.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("title") and b.get_meta("title").text == text)
		return hit[0] if not hit.is_empty() else null
	Profile.diamonds = 900
	Profile.owned = ["fotr"]
	Profile.outfit = {"hat": "fotr"}
	m._confirm_delete()
	var b: Button = ok_btn.call("KALICI OLARAK SİL")
	b.pressed.emit()
	check(Profile.diamonds == 900 and Profile.owned == ["fotr"], "tek dokunuş verileri sildi")
	b.pressed.emit()
	await _frames(5)
	check(Profile.diamonds == 265 and Profile.owned.is_empty() and Profile.outfit.is_empty(), "veriler silinmedi")
	check(ok_btn.call("TAMAM") != null and is_instance_valid(m._pass_b), "silme sonrası ana sayfa kurulmadı")
	# Günlük elmas hakkı bitince düğme durur, yarını söyler
	Ads.fake = true
	for i in Ads.FREE_PER_DAY:
		Ads.take_free()
	await create_timer(1.2).timeout
	var subs: Array = m._ui.find_children("*", "Label", true, false).filter(func(l): return l.text == "Yarın yenilenir" and l.is_visible_in_tree())
	check(subs.size() == 1, "hak bitince elmas düğmesi kayboldu")
	Ads.fake = false
	m.free()


func _heart_flow() -> void:
	var old := [Profile.hearts, Profile.hearts_at]
	Profile.hearts = 1
	Profile.hearts_at = Time.get_unix_time_from_system()
	var M = load("res://scripts/main.gd").new()
	root.add_child(M)
	M.show_menu()
	await _frames(3)
	M._on_play(0, "lobby:online")
	check(Profile.hearts == 1, "can lobide değil maç başlarken alınır")
	Profile.hearts = 0
	M.show_menu()
	M._on_play(0, "lobby:online")
	await _frames(3)
	check(M.current.has_method("_open_hearts"), "cansız online odaya girilmemeli")
	Profile.hearts = 1
	# Plus üyesi reklamsız 2 can alır, pencere kapanır
	var was_plus := Profile.plus
	var day := Profile.heart_day
	Profile.plus = true
	Profile.heart_day = ""
	Profile.hearts = 0
	M.show_menu()
	await _frames(2)
	M.current._open_hearts()
	await _frames(3)
	var hd: Control = M.current._ui.get_child(M.current._ui.get_child_count() - 1)
	await create_timer(0.3).timeout
	check(root.get_visible_rect().encloses(hd.get_child(0).get_global_rect()), "iki düğmeli can penceresi taşıyor")
	_press(hd, Tr.t("+%d KALP AL") % 2)
	await _frames(3)
	check(Profile.hearts == 2 and not is_instance_valid(hd), "reklam canı verilmedi ya da pencere kapanmadı")
	Profile.plus = was_plus
	Profile.heart_day = day
	for id in ["sis", "mizrak"]:
		Profile.hearts = 1
		M.show_menu()
		M._on_play(0, id)
		await _frames(3)
		check(Profile.hearts == 0 and M.current.get("hud") != null, id + ": oyun can harcayıp başlamalı")
		M.current.hud.restart_pressed.emit()
		await _frames(4)
		check(M.current.has_method("_open_hearts"), id + ": cansız tekrar oynandı")
		check(M.find_children("*", "Label", true, false).any(func(l): return l.text == "Canın bitti"), id + ": can penceresi açılmadı")
	M.free()
	Profile.hearts = old[0]
	Profile.hearts_at = old[1]
	Profile.save()


## Şampiyon ekranı: ödül düğmesi ekranın içinde, alt şeride binmiyor.
func _winner(tag: String) -> void:
	var w = load("res://scripts/winner.gd").new()
	w.champion = Plush.LOOKS[0]
	w.second = Plush.LOOKS[1]
	w.third = Plush.LOOKS[2]
	w.bonus = 100
	w.party_ids = ["mizrak", "minder", "dugme"]
	w.party_results = [true, true, false]
	root.add_child(w)
	await create_timer(0.3).timeout
	var bar: Rect2 = w.find_children("*", "PanelContainer", true, false)[0].get_global_rect()
	var b: Button = w.find_children("*", "Button", true, false).filter(func(x): return x.has_meta("reward"))[0]
	var r: Rect2 = b.get_global_rect()
	check(Rect2(Vector2.ZERO, w.get_viewport().get_visible_rect().size).encloses(r), "%s: ödül düğmesi ekran dışında %s" % [tag, r])
	check(not r.intersects(bar), "%s: ödül düğmesi alt şeride biniyor %s / %s" % [tag, r, bar])
	w.free()


## Üyelik penceresi ekrana sığmalı, kart yazıları taşmamalı.
func _plus(m, tag: String) -> void:
	await _moments(m, tag)
	PlusUI.open(m._ui)
	await create_timer(0.3).timeout
	var dim: Control = m._ui.get_child(m._ui.get_child_count() - 1)
	var vs: Vector2 = m.get_viewport().get_visible_rect().size
	var r: Rect2 = dim.get_child(0).get_global_rect()
	check(Rect2(Vector2.ZERO, vs).encloses(r), "%s üyelik: pencere ekrana sığmıyor %s / %s" % [tag, r, vs])
	for b in dim.find_children("*", "Button", true, false):
		for l in b.find_children("*", "Label", true, false):
			check(b.get_global_rect().grow(1).encloses(l.get_global_rect()), "%s üyelik: yazı taşıyor: %s" % [tag, l.text])
	dim.free()


## Ana sayfadaki teklifler: açık pencerenin üstüne çıkmaz, bir kez çıkar, ekrana sığar.
func _moments(m, tag: String) -> void:
	var old := [Profile.member, Profile.plus, Profile.upsell_day]
	var shop_dim: Control = m._ui.get_child(m._ui.get_child_count() - 1)
	Profile.member = false
	Profile.plus = false
	Profile.pass_over = true
	var n: int = m._ui.get_child_count()
	m._moment()
	check(m._ui.get_child_count() == n and Profile.pass_over, tag + ": teklif açık pencerenin üstüne çıktı")
	m._ui.remove_child(shop_dim)
	var others: Array = m._ui.get_children().filter(func(c): return c is ColorRect)
	for o in others:
		m._ui.remove_child(o)
	for step in 2:
		m._moment()
		await create_timer(0.3).timeout
		var d: Array = m._ui.get_children().filter(func(c): return c is ColorRect)
		check(d.size() == 1, "%s: %d. teklif çıkmadı" % [tag, step])
		if d.size() == 1:
			var r: Rect2 = d[0].get_child(0).get_global_rect()
			check(root.get_visible_rect().encloses(r), "%s: teklif penceresi taşıyor %s" % [tag, r])
			d[0].free()
		Profile.upsell_day = ""
		Ads._last_inter = Ads.now()
	Ads.upsell_shown()
	m._moment()
	check(not m._ui.get_children().any(func(c): return c is ColorRect), tag + ": teklif aynı gün yine çıktı")
	Ads._last_inter = -INF
	for o in others + [shop_dim]:
		m._ui.add_child(o)
	Profile.member = old[0]
	Profile.plus = old[1]
	Profile.upsell_day = old[2]
	Profile.save()


## Bot seviyesi düğmeleri seçimi kaydeder.
func _levels(dim: Control, tag: String) -> void:
	var old := Profile.bot_level
	var b: Array = dim.find_children("*", "Button", true, false).filter(func(x): return x.text in ["Kolay", "Orta", "Zor"])
	check(b.size() == 3, tag + ": bot seviyesi düğmeleri eksik")
	for i in b.size():
		b[i].pressed.emit()
		check(Profile.bot_level == i, tag + ": bot seviyesi seçilmedi")
	Profile.bot_level = old
	Profile.save()


## Gizlilik kartı kapalı başlar, dokununca açılır ve pencere yine ekrana sığar.
func _privacy(dim: Control, tag: String, vs: Vector2) -> void:
	var t: Label = dim.find_children("*", "Label", true, false).filter(func(l): return l.text == "Gizlilik ve koşullar")[0]
	var head: Control = t.get_parent()
	var body: Control = head.get_parent().get_child(1)
	check(not body.visible, tag + ": gizlilik kartı açık başlıyor")
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	head.gui_input.emit(e)
	await _frames(3)
	check(body.visible, tag + ": gizlilik kartı açılmadı")
	var r: Rect2 = dim.get_child(0).get_global_rect()
	check(Rect2(Vector2.ZERO, vs).encloses(r), "%s: gizlilik açılınca ayarlar ekrana sığmıyor %s" % [tag, r])
	check(dim.find_children("*", "Label", true, false).any(func(l): return l.text == "Bütün verilerimi sil"), tag + ": veri silme düğmesi yok")


## Elmas yetmeyince: oyunda durup mağazaya götürür, mağazada oynamaya.
func _gems(m, tag: String) -> void:
	var vs := root.get_visible_rect()
	var old := Profile.diamonds
	Profile.diamonds = 5
	var h = load("res://scripts/hud.gd").new()
	root.add_child(h)
	h.setup(Plush.LOOKS[0], Plush.LOOKS[1], "x")
	var got := []
	h.shop_requested.connect(func(): got.append(1))
	for press in ["OYUNA DÖN", "MAĞAZAYA GİT"]:
		h.show_gem_short(200)
		await create_timer(0.3).timeout
		check(paused, tag + ": elmas penceresinde oyun durmadı")
		check(vs.encloses(h._gem_layer.get_child(0).get_child(0).get_global_rect()), tag + ": elmas penceresi taşıyor")
		_press(h._gem_layer, press)
		await _frames(3)
		check(not paused, tag + ": elmas penceresi kapanınca oyun devam etmedi")
	check(got.size() == 1, tag + ": mağazaya gitme isteği gelmedi")
	# Reklam hazırken pencerede elmas düğmesi de çıkar ve sığar
	var was := [Profile.plus, Profile.free_day, Profile.free_used]
	Profile.plus = true
	Profile.free_day = ""
	Ads.fake = true
	h.show_gem_short(200)
	await create_timer(0.3).timeout
	check(vs.encloses(h._gem_layer.get_child(0).get_child(0).get_global_rect()), tag + ": reklamlı elmas penceresi taşıyor")
	var w: Array = h._gem_layer.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("watch"))
	check(w.size() == 1, tag + ": elmas bitince reklam düğmesi yok")
	var pk: Array = h._gem_layer.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("pack"))
	check(pk.size() == 1 and pk[0].get_meta("pack") == "emulabs_gems_500", tag + ": eksik elmasa paket önerilmedi")
	pk[0].pressed.emit()
	check(pk[0].disabled and Iap.inst.busy, tag + ": paket satın alma başlamadı")
	Iap.inst._on_response("purchase", {"result": "userCancelled"})
	check(not pk[0].disabled and paused, tag + ": vazgeçince pencere kilitlendi")
	pk[0].pressed.emit()
	Profile.txns.clear()
	Iap.inst._on_response("purchase", {"result": "success", "productID": "emulabs_gems_500", "transactionID": "ui"})
	await _frames(3)
	check(Profile.diamonds == 505 and not paused, tag + ": paket alınınca pencere kapanmadı")
	Profile.txns.clear()
	Profile.diamonds = 5
	h.show_gem_short(200)
	await _frames(3)
	w = h._gem_layer.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("watch"))
	w[0].pressed.emit()
	await _frames(3)
	check(Profile.diamonds == 5 + Ads.FREE_GEMS and not paused, tag + ": reklam elması verilmedi ya da oyun devam etmedi")
	# Plus üyesi de elması reklamla alır: reklam yokken düğme çıkmaz
	var gb: Button = m._ui.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("gem_ad"))[0]
	await create_timer(0.6).timeout
	check(gb.visible and not gb.disabled, tag + ": reklam hazırken elmas düğmesi yok")
	Ads.fake = false
	await create_timer(0.6).timeout
	check(not gb.visible, tag + ": Plus üyesine reklamsız elmas düğmesi çıktı")
	Profile.plus = was[0]
	Profile.free_day = was[1]
	Profile.free_used = was[2]
	Profile.diamonds = 5
	# Sol sütun: kutular aynı boyda, yazılar içinde
	var lefts: Array = m._ui.find_children("*", "Button", true, false).filter(func(x): return x.has_meta("title") and x.size.x == m.LEFT_W)
	check(lefts.size() == 3, tag + ": sol sütunda düğme eksik")
	for b in lefts:
		b.visible = true
	await _frames(2)
	for b in lefts:
		check(b.size.y == m.LEFT_H, "%s: sol düğme boyu farklı %s" % [tag, b.size])
		for l in b.find_children("*", "Label", true, false):
			check(b.get_global_rect().encloses(l.get_global_rect()), "%s: sol düğmeden yazı taşıyor: %s %s %s" % [tag, l.text, b.get_global_rect(), l.get_global_rect()])
	h.free()
	m._open_shop("hat")
	await _frames(3)
	var shop = m.find_children("*", "HBoxContainer", true, false).filter(func(n): return n.has_method("_set_tab"))[0]
	shop._select("tac")
	shop._on_action()
	await _frames(3)
	check(Profile.diamonds == 5, tag + ": elmas yetmeden alındı")
	_press(m._ui, "OYNA VE KAZAN")
	await _frames(3)
	var left: Array = m._ui.get_children().filter(func(c): return c is ColorRect)
	check(left.size() == 1 and left[0].find_children("*", "Label", true, false).any(func(l): return l.text == "Nasıl oynamak istersin?"), tag + ": mağazadan oynama ekranı açılmadı")
	for d in left:
		d.free()
	Profile.diamonds = old
	Profile.save()


func _press(n: Node, text: String) -> void:
	var hit := n.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("title") and b.get_meta("title").text == text)
	check(hit.size() == 1, "düğme yok: " + text)
	if hit.size() == 1:
		hit[0].pressed.emit()


const STATS := [["SAKLANAN", "4", "YAKALANAN", "0"], ["TUR", "2/3", "SIRA", "3/3"], ["HAK", "3", "ŞÜPHELİ", "5"], ["KALAN", "4/4", "İP HIZI", "1.7"]]


## Oyun içi kartlar ortadaki skor tablosuna ve birbirine binmemeli.
func _hud(tag: String) -> void:
	for i in Plush.LOOKS.size():
		var h = load("res://scripts/hud.gd").new()
		root.add_child(h)
		h.setup(Plush.LOOKS[i], Plush.LOOKS[(i + 1) % Plush.LOOKS.size()], "x")
		h.set_hearts_visible(i % 2 == 0)
		h.set_sides("SEN" if i % 2 else "TAKIMIN", Plush.LOOKS[(i + 1) % Plush.LOOKS.size()].name if i % 2 else "RAKİP")
		await _frames(2)
		var chips: Array = h.find_children("*", "PanelContainer", true, false).filter(func(p): return p.has_meta("hearts"))
		var a: Rect2 = chips[0].get_global_rect()
		var b: Rect2 = chips[1].get_global_rect()
		var frame: Control = h._score_p.get_meta("panel").get_parent().get_parent()
		var board: Rect2 = frame.get_global_rect()
		check(board.encloses(h._time_bar.get_parent().get_global_rect()), tag + ": süre çubuğu tabeladan taşıyor")
		check(not h._info_pill.visible, tag + ": boş bilgi hapı görünüyor")
		check(a.end.x < board.position.x and b.position.x > board.end.x, tag + ": oyuncu kartı skor tablosuna biniyor")
		check(a.size.y >= 66.0 and a.end.y < 180.0, "%s: oyuncu kartı boyu %s" % [tag, a])
		for st in STATS:
			h.set_stats(st[0], st[1], st[2], st[3])
			h.set_timer(59.0)
			h.set_info("AVCI SAYIYOR")
			await _frames(2)
			board = frame.get_global_rect()
			check(a.end.x < board.position.x and b.position.x > board.end.x, "%s: %s tabelası oyuncu kartına biniyor %s %s %s" % [tag, st[0], a, board, b])
			check(not board.intersects(h._info_pill.get_global_rect()), tag + ": bilgi hapı tabelaya biniyor")
		# Kalabalık oyunlar: herkes görünür, hiçbir kutu tabelaya ya da ekran dışına taşmaz
		for crew in [[false, false], [false, false, false], [true, false, false], [true, true, false], [false, false, false, false, false]]:
			for old in h.find_children("*", "PanelContainer", true, false).filter(func(p): return p.has_meta("crew")):
				old.free()
			var list := []
			for k in crew.size():
				list.append({"look": Plush.LOOKS[(i + k + 1) % Plush.LOOKS.size()], "mate": crew[k]})
			h.set_players(list)
			for k in crew.size():
				h.set_player(k, "20" if k else "", k == 1)
			await _frames(2)
			board = frame.get_global_rect()
			check(h._crew.size() == crew.size() and not h._rival_chip.is_visible_in_tree(), tag + ": oyuncu sayısı yanlış")
			for c in h._crew:
				var r: Rect2 = c.get_global_rect()
				check(root.get_visible_rect().encloses(r) and not r.grow(4).intersects(board), "%s: %d kişilik tabela sığmıyor %s %s" % [tag, crew.size() + 1, r, board])
				check(c._name.get_minimum_size().x <= 64.0, "%s: ad kutuya sığmıyor %s" % [tag, c._name.text])
		h.free()


## Çarpı önce sorar: OYUNDA KAL devam ettirir, AYRIL çıkarır; maç bittiyse sormaz.
func _leave(tag: String) -> void:
	var h = load("res://scripts/hud.gd").new()
	root.add_child(h)
	h.setup(Plush.LOOKS[0], Plush.LOOKS[1], "x")
	var out := []
	h.menu_pressed.connect(func(): out.append(1))
	for stake in [false, true]:
		Profile._heart_due = stake
		h._ask_leave()
		await _frames(3)
		check(paused and out.is_empty(), tag + ": çarpı sormadan çıktı")
		var card: Control = h._pause_layer.get_child(0)
		check(root.get_visible_rect().encloses(card.get_global_rect()), tag + ": ayrılma penceresi taşıyor")
		if not stake:
			_press(h._pause_layer, "OYUNDA KAL")
			check(not paused and out.is_empty(), tag + ": OYUNDA KAL oyuna döndürmedi")
			await _frames(2)
	_press(h._pause_layer, "AYRIL")
	check(not paused and out.size() == 1, tag + ": AYRIL maçtan çıkarmadı")
	Profile._heart_due = false
	h.show_end(true)
	h._ask_leave()
	check(not paused and out.size() == 2, tag + ": biten maçta çarpı çıkarmadı")
	# Nasıl kazanılır kartı: tabelanın altında, ekran ortasındaki sayımın üstünde
	var ids: Array = MiniGames.LIST.map(func(g): return g.id)
	check(MiniGames.GOALS.keys().size() == ids.size() and ids.all(func(i): return MiniGames.GOALS.has(i)), "nasıl kazanılır yazısı eksik")
	h.set_info("HEDEF 30")
	for id in ids:
		h.show_goal(MiniGames.GOALS[id])
		await _frames(2)
		var r: Rect2 = h._goal.get_global_rect()
		check(h._goal.visible and r.end.y < root.get_visible_rect().size.y * 0.42, "%s %s: kazanma yazısı sayımı örtüyor %s" % [tag, id, r])
		h.show_banner("3")
		await _frames(1)
		check(h._banner.get_global_rect().get_center().y - 45.0 > r.end.y, "%s %s: sayım kazanma yazısının üstünde" % [tag, id])
		h.hide_goal()
		check(h._goal.visible, "kazanma yazısı birden kayboldu")
		check(not r.intersects(h._info_pill.get_global_rect()) and not r.intersects(h._p_hp.get_parent().get_parent().get_global_rect()), "%s %s: kazanma yazısı üst tabelaya biniyor" % [tag, id])
	h.free()


## Ana sayfa vitrini sol sütunla kart arasında kalır, isim kartına binmez.
func _showcase(m, tag: String) -> void:
	var vs := root.get_visible_rect().size
	var a: Vector2 = m._cam.unproject_position(Vector3(-2.0, -1.85, 0))
	var b: Vector2 = m._cam.unproject_position(Vector3(2.0, -1.85, 0))
	check(a.x >= 30.0 + m.LEFT_W - 4.0 and b.x <= vs.x - 30.0 - m.CARD_W + 4.0, "%s: vitrin taşıyor %s %s" % [tag, a, b])
	var low: float = m._cam.unproject_position(Vector3(0, -2.2, 1.9)).y
	check(low <= m._plate.get_global_rect().position.y + 2.0, "%s: minder isim kartına biniyor" % tag)
	check(m._cam.unproject_position(Vector3(0, 2.0, 0)).y >= 0.0, tag + ": kulaklar ekran dışında")
	for c in m._pick.get_children():
		check(c.get_global_rect().end.x <= vs.x - 30.0 - m.CARD_W, tag + ": ok düğmesi kartın altında")


func _inventory(m, tag: String) -> void:
	var old := [Profile.owned, Profile.outfit, Profile.emote_pack, Profile.look_index]
	Profile.owned = ["fotr", "inci"]
	Profile.outfit = {}
	Profile.emote_pack = false
	m._open_inventory()
	await _frames(4)
	var inv = m.find_children("*", "HBoxContainer", true, false).filter(func(n): return n.has_method("_set_tab"))[0]
	var ids := func(): return inv._grid.get_children().filter(func(c): return not c.is_queued_for_deletion()).map(func(c): return c.get_meta("id"))
	check(ids.call().has("fotr") and ids.call().has("inci") and not ids.call().has("kasket"), tag + ": envanterde yanlış ürünler %s" % [ids.call()])
	inv._select("inci")
	inv._on_action()
	check(Profile.outfit.get("necklace", "") == "inci", tag + ": envanterden giyilmedi")
	inv._on_action()
	check(Profile.outfit.get("necklace", "") == "", tag + ": envanterden çıkarılmadı")
	for t in ["all", "look", "hat", "glasses", "necklace", "watch", "shoes", "emote"]:
		inv._set_tab(t)
		await _frames(2)
	inv._set_tab("shoes")
	check(inv._sel_id == "", tag + ": boş sekmede seçim kaldı")
	inv._on_action()
	await _frames(3)
	var left: Array = m._ui.get_children().filter(func(c): return c is ColorRect)
	check(left.size() == 1 and left[0].find_children("*", "Label", true, false).any(func(l): return l.text == "Mağaza"), tag + ": boş envanterden mağaza açılmadı")
	for d in left:
		d.free()
	Profile.owned = old[0]
	Profile.outfit = old[1]
	Profile.emote_pack = old[2]
	Profile.look_index = old[3]
	Profile.save()


## Emote düğmeleri: Plus satırı ile paket satırı ekrana sığar, saldırı düğmesine binmez.
func _emotes(tag: String) -> void:
	var old := [Profile.plus, Profile.emote_pack]
	Profile.plus = true
	for pack in [true, false]:
		Profile.emote_pack = pack
		var h = load("res://scripts/hud.gd").new()
		root.add_child(h)
		h.setup(Plush.LOOKS[0], Plush.LOOKS[1], "x")
		await _frames(3)
		var r: Rect2 = h._shop_box.get_parent().get_global_rect()
		var btns: Array = h._shop_box.find_children("*", "Button", true, false)
		check(btns.filter(func(b): return b.has_meta("emote")).size() == Pixel.plus_emotes().size() + (4 if pack else 0), tag + ": emote düğmesi eksik")
		check(root.get_visible_rect().encloses(r) and r.position.y > root.get_visible_rect().size.y * 0.5, "%s: emote satırları taşıyor %s" % [tag, r])
		for b in h._controls.find_children("*", "Button", true, false):
			if not h._shop_box.is_ancestor_of(b) and b.is_visible_in_tree():
				check(not r.intersects(b.get_global_rect()), "%s: emote satırı düğmeye biniyor %s %s" % [tag, r, b.get_global_rect()])
		h.free()
	Profile.plus = old[0]
	Profile.emote_pack = old[1]


## Duraklatma perdesi çentikli telefonda da bütün ekranı kaplar; ses/müzik kayıtlı ayarı gösterir.
func _pause(tag: String) -> void:
	var old := [Profile.sound, Profile.music]
	UI.fake_notch = true
	for on in [true, false]:
		Profile.sound = on
		Profile.music = not on
		var h = load("res://scripts/hud.gd").new()
		root.add_child(h)
		h.setup(Plush.LOOKS[0], Plush.LOOKS[1], "x")
		h._toggle_pause()
		await _frames(3)
		var vs := root.get_visible_rect()
		check(h._pause_layer.get_global_rect().is_equal_approx(vs), "%s: duraklatma perdesi ekranı kaplamıyor %s" % [tag, h._pause_layer.get_global_rect()])
		check(vs.encloses(h._pause_layer.get_child(0).get_global_rect()), tag + ": duraklatma penceresi taşıyor")
		var texts: Array = h._pause_layer.find_children("*", "Label", true, false).map(func(l): return l.text)
		check(texts.has("Ses: Açık" if on else "Ses: Kapalı") and texts.has("Müzik: Kapalı" if on else "Müzik: Açık"), "%s: duraklatmada ses durumu yanlış %s" % [tag, texts])
		var chip: Control = h._e_hp.get_parent().get_parent().get_parent()
		check(chip.size.x <= chip.get_combined_minimum_size().x + 1.0, tag + ": rakip kartı boşuna uzuyor")
		h._toggle_pause()
		h.free()
	UI.fake_notch = false
	Profile.sound = old[0]
	Profile.music = old[1]


## Sunucu yerine geçen sahte online: gerçek sunucuya istek gitmez.
class FakeOnline extends Online:
	var log: Array = []
	var fail := ""
	var host := "ben"
	var solo := false      ## odada tek başına
	var board := ""        ## liderlik cevabı

	func sync_profile() -> void:
		pass

	func call_rpc(fn: String, args := {}) -> Dictionary:
		log.append(fn)
		await get_tree().process_frame
		if fn.ends_with("leaderboard"):
			var rows := range(20).map(func(i): return {"id": "p%d" % i, "name": "WWWWWWWWWWWWWW", "trophies": 99999 - i})
			if board == "hata" or (board == "eski" and fn == "weekly_leaderboard"):
				return {"ok": false, "code": 404 if board == "eski" else 0, "data": null, "error": "bağlantı kurulamadı"}
			if fn == "leaderboard":
				return {"ok": true, "data": rows, "error": ""}
			return {"ok": true, "data": {"rows": rows if board == "dolu" else [], "me": {"rank": 1234, "trophies": 99999} if board == "dolu" else null, "secs": 500000}, "error": ""}
		if fail != "":
			return {"ok": false, "data": null, "error": fail}
		var d := {"id": "oda1", "code": "WMWMW", "host": host, "mode": args.get("p_mode", "online"), "status": "waiting", "games": [],
			"players": [{"id": "ben", "name": "WWWWWWWWWWWWWW", "look": 0}, {"id": "x", "name": "Bulut", "look": 1}]}
		if solo:
			d.players.resize(1)
		if fn == "create_room":
			d.host = "ben"
			d.mode = args.p_mode
		if fn == "join_room":
			d.mode = "friends"
		if fn == "start_room":
			d.status = "playing"
			d.games = args.p_games
		return {"ok": true, "data": d, "error": ""}


## Liderlik: iki sekme, uzun adlar, boş hafta, eski sunucu.
func _board(m, tag: String) -> void:
	var fake := FakeOnline.new()
	fake.url = "x"
	fake.anon_key = "x"
	fake._uid = "p3"
	root.add_child(fake)
	var was := Online.inst
	Online.inst = fake
	for k in ["dolu", "bos", "eski", "hata"]:
		fake.board = k
		m._open_leaderboard()
		await create_timer(0.3).timeout
		var dim: Control = m._ui.get_child(m._ui.get_child_count() - 1)
		var vs := root.get_visible_rect()
		for tab in 2:
			if tab == 1:
				var all: Button = dim.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("title") and b.get_meta("title").text == "TÜM ZAMANLAR")[0]
				all.pressed.emit()
				await _frames(5)
			var where := "%s liderlik %s %d" % [tag, k, tab]
			var panel: Rect2 = dim.get_child(0).get_global_rect()
			check(vs.encloses(panel), where + ": ekrana sığmıyor %s" % panel)
			for l in dim.find_children("*", "Label", true, false):
				var lr: Rect2 = l.get_global_rect()
				check(lr.position.x >= panel.position.x and lr.end.x <= panel.end.x, where + ": yazı taşıyor: " + l.text)
			var rows: Array = dim.find_children("*", "ScrollContainer", true, false)
			check(rows.size() == (1 if k == "dolu" or (tab == 1 and k != "hata") else 0), where + ": liste yanlış")
			if not rows.is_empty():
				check(rows[0].get_child(0).get_child_count() == 20, where + ": 20 satır yok")
		dim.free()
	Online.inst = was
	fake.free()


func _lobby_fits(l, k: String, tag: String, vs: Vector2) -> void:
	var r: Rect2 = l._card.get_global_rect()
	check(Rect2(Vector2.ZERO, vs).encloses(r), "%s lobi %s ekrana sığmıyor %s" % [tag, k, r])
	check(l._list.get_child_count() == 4, "lobi 4 kart göstermeli")
	for c in l._list.get_children():
		for lb in c.find_children("*", "Label", true, false):
			check(c.get_global_rect().encloses(lb.get_global_rect()), "%s lobi kartından yazı taşıyor: %s" % [tag, lb.text])


func _lobby(tag: String) -> void:
	var fake := FakeOnline.new()
	root.add_child(fake)
	fake._uid = "ben"
	Online.inst = fake
	var vs := root.get_visible_rect().size
	for k in ["online", "yalniz", "create", "join", "hata", "sahipsiz"]:
		fake.fail = "oda bulunamadı" if k == "hata" else ""
		fake.host = "yok" if k == "sahipsiz" else "ben"
		fake.solo = k == "yalniz"
		fake.log.clear()
		var l = load("res://scripts/lobby.gd").new()
		l.kind = k if k in ["create", "join"] else "online"
		var got := []
		l.start_match.connect(func(r): got.append(r))
		root.add_child(l)
		await _frames(6)
		if Net.inst:
			Net.inst.joined = true
		if k != "hata":
			l._update_status()
		_lobby_fits(l, k, tag, vs)
		check(l._retry_btn.visible == (k == "hata") and l._bots_btn.visible == (k == "hata"), k + ": hata düğmeleri")
		check(l._code_box.visible == (k in ["create", "join"]), k + ": oda kodu görünürlüğü")
		if k == "online":
			l._ready_t = l.AUTO_START_WAIT - 0.01
			await create_timer(0.1).timeout
			await _frames(4)
			check(got.size() == 1 and Net.decode(got[0].games).games.size() == 3, "online: süre dolunca bir kez başlamalı")
			check(got.size() == 1 and Net.decode(got[0].games).bots == 0, "online: istenmeden bot eklenmemeli")
		if k == "yalniz":
			l._ready_t = 999.0
			l._elapsed = 999.0
			await _frames(6)
			check(got.is_empty() and l._start_btn.disabled, "tek başına online maç başlamamalı")
			l._seek_t = l.SEEK_EVERY
			await _frames(6)
			check(fake.log.count("quick_match") >= 2, "yalnız bekleyen başka oda aramalı")
		if k == "create":
			l._set_bots(5)
			check((l._mode_btn.get_meta("title") as Label).text == "Rastgele 3 oyun", "lobide seçilen oyun yazmalı")
			check(l.bots == 2, "odaya en çok dörde tamamlayan bot eklenir")
			_lobby_fits(l, "botlu", tag, vs)
			l.pick = "mizrak"
			l._show_mode()
			l._update_status()
			check(l._start_btn.disabled, "iki kişilik oyun dört kişiyle başlamamalı")
			l._open_games()
			await _frames(3)
			var dim: Control = l._overlay.get_child(l._overlay.get_child_count() - 1)
			check(Rect2(Vector2.ZERO, vs).encloses(dim.get_child(0).get_global_rect()), tag + " lobi oyun seçimi ekrana sığmıyor")
			for cd in dim.find_children("*", "GridContainer", true, false)[0].get_children():
				for lb in cd.find_children("*", "Label", true, false):
					check(cd.get_global_rect().encloses(lb.get_global_rect()), "%s lobi oyun kartından yazı taşıyor: %s" % [tag, lb.text])
			dim.free()
			l._set_bots(0)
			l._host_start()
			await _frames(6)
			check(got.size() == 1 and Net.decode(got[0].games).games == ["mizrak"], "arkadaş odası seçilen oyunla başlamalı")
		if k == "sahipsiz":
			l._elapsed = l.HOST_PATIENCE - 0.01
			await create_timer(0.1).timeout
			await _frames(6)
			check(fake.log.has("leave_room") and fake.log.has("create_room") and l._is_host(), "sahibi gitmiş odada beklememeli")
		l.free()
		Net.close()
		await _frames(2)
	Online.inst = null
	fake.free()


## İsim yalnız onaylayınca kaydedilir; yasak karakterler silinir.
func _profile_name(dim: Control, tag: String) -> void:
	var old := Profile.player_name
	var e: LineEdit = dim.find_children("*", "LineEdit", true, false)[0]
	e.text = "Yün<>Can"
	e.text_changed.emit(e.text)
	check(e.text == "YünCan", tag + ": yasak karakter kaldı: " + e.text)
	check(Profile.player_name == old, tag + ": isim onaysız kaydedildi")


## Her karakter, her şapkayla ve minder, önizleme penceresinin içinde mi?
func _preview(shop, tag: String) -> void:
	var cam: Camera3D = shop._vp.find_children("*", "Camera3D", true, false)[0]
	var size := Vector2(shop._vp.size)
	var bad := 0
	var lim := Rect2(Vector2.ZERO, size).grow(-8.0)
	for i in Plush.LOOKS.size():
		for hat in [""] + Shop.of_slot("hat").map(func(x): return x.id):
			var n := Node3D.new()
			var d: Dictionary = Plush.LOOKS[i].duplicate()
			d["outfit"] = {"hat": hat} if hat != "" else {}
			shop._vp.add_child(n)
			Plush.build_body(n, d)
			Plush.build_display_limbs(n, d)
			n.scale = Vector3.ONE * 0.9
			n.position.y = 0.03
			bad += _outside(n, cam, lim)
			n.free()
	check(bad == 0, "%s: önizlemede %d parça kadraj dışında" % [tag, bad])
	for ped in shop._vp.get_children().filter(func(c): return c is Node3D and c.position.y < -1.0):
		check(_outside(ped, cam, lim) == 0, tag + ": minder kadraj dışında")


func _outside(n: Node3D, cam: Camera3D, lim: Rect2) -> int:
	var bad := 0
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = mi.mesh.get_aabb()
		for k in 8:
			if not lim.has_point(cam.unproject_position(mi.global_transform * b.get_endpoint(k))):
				bad += 1
				break
	return bad
