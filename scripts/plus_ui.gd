class_name PlusUI
extends RefCounted
## EmuLabs Plus penceresi: ne verdiği, üç süre seçeneği, App Store'un istediği
## açıklama (süre, fiyat, yenileme) ve geri yükleme / koşullar bağlantıları.

const PLANS := [
	["emulabs_plus_weekly", "Haftalık", "/ hafta"],
	["emulabs_plus_monthly", "Aylık", "/ ay"],
	["emulabs_plus_yearly", "Yıllık", "/ yıl"],
]


static func open(parent: Control, title := "EmuLabs Plus") -> void:
	var v := UI.modal(parent, title, UI.ORANGE)
	v.add_theme_constant_override("separation", 12)
	var dim: Control = v.get_meta("dim")
	var perks := GridContainer.new()
	perks.columns = 2
	perks.add_theme_constant_override("h_separation", 30)
	perks.add_theme_constant_override("v_separation", 8)
	v.add_child(perks)
	for s in ["Oyun aralarında reklam çıkmaz.", "Can hediyesi reklam izlemeden gelir.",
			Tr.t("Her gün %d elmas hediye.") % Profile.PLUS_DAILY, Tr.t("%d yerine %d can.") % [Profile.HEARTS_FREE, Profile.HEARTS_PLUS],
			"Adın altın yazılır, okun altın olur.", "Üyelere özel karakterler ve parçalar."]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		h.add_child(Icons.View.new("check", 28, UI.GREEN))
		h.add_child(UI.label(s, 20, UI.NAVY, false))
		perks.add_child(h)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	var sel := [PLANS[1][0]]
	var cards := []
	for p in PLANS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(250, 148)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var c := VBoxContainer.new()
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.offset_bottom = -6
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_theme_constant_override("separation", 0)
		b.add_child(c)
		var price := UI.label("", 32, UI.NAVY, false)
		for l in [UI.label(p[1], 22, UI.ORANGE.darkened(0.15), false), price, UI.label(p[2], 18, UI.NAVY.lerp(UI.KNIT, 0.35), false)]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			c.add_child(l)
		var save := UI.label("", 17, UI.GREEN.darkened(0.25), false)
		save.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		save.visible = false
		c.add_child(save)
		row.add_child(b)
		cards.append([p[0], b, price, save])
	var buy := UI.button("ABONE OL", UI.GREEN, Color.WHITE, "", "star", 30)
	buy.custom_minimum_size = Vector2(0, 74)
	v.add_child(buy)
	var legal := UI.label("Abonelik, dönem bitmeden en az 24 saat önce iptal edilmezse aynı fiyatla kendiliğinden yenilenir. Ödeme Apple hesabından alınır. İptal: iPhone Ayarlar > Apple Hesabı > Abonelikler.", 16, UI.NAVY.lerp(UI.KNIT, 0.3), false)
	legal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	legal.custom_minimum_size = Vector2(780, 0)
	v.add_child(legal)
	var links := HBoxContainer.new()
	links.alignment = BoxContainer.ALIGNMENT_CENTER
	links.add_theme_constant_override("separation", 10)
	v.add_child(links)
	for lk in [["Geri yükle", func(): Iap.inst.restore()],
			["Aboneliği yönet", func(): OS.shell_open(Iap.MANAGE_URL)],
			["Kullanım Koşulları", func(): OS.shell_open(Online.page("terms"))],
			["Gizlilik Politikası", func(): OS.shell_open(Online.page("privacy"))]]:
		var lb := UI.button(lk[0], Color("e8dfcf"), UI.NAVY, "", "", 17)
		lb.pressed.connect(lk[1])
		links.add_child(lb)
	var draw := func():
		for c in cards:
			var on: bool = c[0] == sel[0]
			var st := UI.box(Color("fff3df") if on else Color("fffdf8"), 22, 0)
			st.set_border_width_all(4 if on else 2)
			st.border_color = UI.ORANGE if on else Color("e2d6c0")
			for k in ["normal", "hover", "pressed", "focus", "disabled"]:
				c[1].add_theme_stylebox_override(k, st)
			c[2].text = Iap.price(c[0])
			c[3].visible = c[0] == Iap.PLUS[2] and Iap.yearly_saving() > 0
			if c[3].visible:
				c[3].text = Tr.t("Aylığa göre %%%d ucuz") % Iap.yearly_saving()
		buy.disabled = Profile.member or Iap.inst.busy or not Iap.inst.prices.has(sel[0])
		(buy.get_meta("title") as Label).text = "ÜYELİĞİN ETKİN" if Profile.member else ("BEKLE..." if Iap.inst.busy else "ABONE OL")
	for c in cards:
		c[1].pressed.connect(func():
			sel[0] = c[0]
			Sfx.play("click")
			draw.call())
	buy.pressed.connect(func(): Iap.inst.buy(sel[0]))
	Iap.inst.changed.connect(draw)
	dim.tree_exiting.connect(func(): Iap.inst.changed.disconnect(draw))
	Iap.inst.refresh()
	draw.call()
