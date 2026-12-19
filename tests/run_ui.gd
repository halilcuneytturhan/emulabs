extends SceneTree
## Yerleşim testi (pencere açmaz): ikon-yazı hizası, mağaza kartları ve önizleme kadrajı.
## godot --headless --path . --script res://tests/run_ui.gd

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
		for ic in icons:
			for l in h.get_children():
				if (l is Label or l is VBoxContainer) and l.visible:
					var d := absf(ic.get_global_rect().get_center().y - l.get_global_rect().get_center().y)
					check(d <= 1.6, "%s: ikon-yazı hizası %.1f px kayık (%s)" % [where, d, ic.get("icon")])


func _run() -> void:
	await process_frame
	for res in [Vector2i(1560, 720), Vector2i(1280, 720), Vector2i(1280, 960)]:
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
			await _hud(tag)
			m._open_shop("hat")
			await _frames(4)
			_rows(m, "mağaza " + tag)
			var shop = m.find_children("*", "HBoxContainer", true, false).filter(func(n): return n.has_method("_set_tab"))[0]
			for t in ["look", "hat", "glasses", "necklace", "watch", "shoes"]:
				shop._set_tab(t)
				await _frames(3)
				for card in shop._grid.get_children():
					var v: Control = card.get_child(0)
					var price: Control = v.get_child(v.get_child_count() - 1)
					var gap: float = card.get_global_rect().end.y - price.get_global_rect().end.y
					check(gap >= 12.0, "%s %s: fiyat kartın altına değiyor (%.0f px)" % [tag, t, gap])
					check(v.get_child(0).get_global_rect().position.y >= card.get_global_rect().position.y + 6.0, "%s %s: yazı kartın üstüne taşıyor" % [tag, t])
			_preview(shop, tag)
			m.free()
	for it in Shop.ITEMS:
		var C = load("res://scripts/shop_ui.gd")._ItemIcon
		var area := Vector2(176, 92)
		var sz: Vector2 = C.bounds(it).size * C.card_scale(it, area)
		check(sz.x <= area.x and sz.y <= area.y, "ikon kart alanından taşıyor: " + it.name)
		check(maxf(sz.x, sz.y) >= 80.0, "ikon küçük kalıyor: %s %s" % [it.name, sz])
	print("YERLEŞİM: ", checks, " kontrol, ", fails, " hata")
	quit(1 if fails > 0 else 0)


## Her pencere ekrana sığmalı, içindeki yazılar kartından taşmamalı.
func _modals(m, tag: String) -> void:
	var vs: Vector2 = m.get_viewport().get_visible_rect().size
	for fn in ["_open_rank", "_open_profile", "_open_picker", "_open_clan", "_open_modes", "_open_settings", "_open_shop"]:
		m.call(fn)
		await create_timer(0.3).timeout
		var dim: Control = m._ui.get_child(m._ui.get_child_count() - 1)
		var r: Rect2 = dim.get_child(0).get_global_rect()
		check(Rect2(Vector2.ZERO, vs).encloses(r), "%s %s: pencere ekrana sığmıyor %s / %s" % [tag, fn, r, vs])
		_rows(dim, fn + " " + tag)
		if fn == "_open_picker":
			var cards: Array = dim.find_children("*", "GridContainer", true, false)[0].get_children()
			check(cards.size() == MiniGames.LIST.size(), tag + ": oyun kartı eksik")
			for c in cards:
				for l in c.find_children("*", "Label", true, false):
					check(c.get_global_rect().encloses(l.get_global_rect()), "%s: oyun kartından yazı taşıyor: %s" % [tag, l.text])
			for g in MiniGames.LIST:
				check(m.GAME_KINDS.filter(func(k): return g.id in k[2]).size() == 1, "oyun tek bir türde değil: " + g.id)
		if fn == "_open_profile":
			_profile_name(dim, tag)
		dim.free()


## Oyun içi kartlar ortadaki skor tablosuna ve birbirine binmemeli.
func _hud(tag: String) -> void:
	for i in Plush.LOOKS.size():
		var h = load("res://scripts/hud.gd").new()
		root.add_child(h)
		h.setup(Plush.LOOKS[i], Plush.LOOKS[(i + 1) % Plush.LOOKS.size()], "x")
		h.set_hearts_visible(i % 2 == 0)
		await _frames(2)
		var chips: Array = h.find_children("*", "PanelContainer", true, false).filter(func(p): return p.has_meta("hearts"))
		var a: Rect2 = chips[0].get_global_rect()
		var b: Rect2 = chips[1].get_global_rect()
		var board: Rect2 = h._score_p.get_parent().get_parent().get_global_rect()
		check(a.end.x < board.position.x and b.position.x > board.end.x, tag + ": oyuncu kartı skor tablosuna biniyor")
		check(a.size.y >= 66.0 and a.end.y < 180.0, "%s: oyuncu kartı boyu %s" % [tag, a])
		h.free()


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
