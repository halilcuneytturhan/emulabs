extends Node
## ONLINE LOBİ: hızlı eşleşme ya da arkadaşlarla oda (kodla katıl).
## Oda durumu 1,5 sn'de bir sorgulanır. Oyunu ve botları oda sahibi seçer (canlı kanaldan herkese
## görünür), başlatınca herkes aynı maça girer (net_match.gd).

signal start_match(room: Dictionary)
signal play_bots
signal back

const HUD := preload("res://scripts/hud.gd")
const MAX_PLAYERS := 4
const MENU := preload("res://scripts/menu.gd")
const AUTO_START_WAIT := 20.0   ## online: rakip gelince bu kadar sonra kendiliğinden başlar
const FULL_WAIT := 5.0          ## oda dolunca bu kadar
const HOST_PATIENCE := 15.0     ## oda sahibinden bu kadar ses çıkmazsa yeni oda açılır
const SEEK_EVERY := 6.0         ## online'da yalnız bekleyen, başka bekleyen var mı diye bakar
const LONELY_AFTER := 12.0      ## bu kadar rakip çıkmazsa botlarla oynama düğmesi görünür

var kind := "online"            ## online | create | join | host_again | guest_again
var old_host := ""              ## guest_again: yeni odayı açacak kişi
var join_code := ""
var room: Dictionary = {}
var pick := ""                  ## seçilen oyun; boşsa rastgele 3 oyun
var bots := 0                   ## eklenen bot sayısı

var _cl: CanvasLayer
var _overlay: Control  ## şikayet/engelle penceresi için
var _card: PanelContainer
var _title: Label
var _status: Label
var _detail: Label     ## hata ayrıntısı (küçük, gri)
var _code_box: VBoxContainer
var _code_row: HBoxContainer
var _list: HBoxContainer
var _start_btn: Button
var _mode_btn: Button
var _ready_t := 0.0    ## en az iki kişi olalı geçen süre
var _seek_t := 0.0
var _lonely := 0.0
var _say_t := 0.0
var _retry_btn: Button
var _bots_btn: Button
var _timer: Timer
var _elapsed := 0.0
var _connect_t := 0.0
var _connecting := false
var _fails := 0
var _polling := false
var _starting := false
var _left := false
var _started := false
var _shown := ""       ## ekrandaki oyuncu listesi (değişmediyse yeniden çizilmez)


func _ready() -> void:
	_cl = CanvasLayer.new()
	add_child(_cl)
	_cl.add_child(UI.background())
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", UI.card(40))
	_card.set_anchors_preset(Control.PRESET_CENTER)
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_card.grow_vertical = Control.GROW_DIRECTION_BOTH
	_cl.add_child(_card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.custom_minimum_size = Vector2(900, 0)
	_card.add_child(v)
	_title = UI.label("ONLINE", 46, UI.NAVY, false)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_title)

	# Oda kodu: büyük harf kutuları + kopyala
	_code_box = VBoxContainer.new()
	_code_box.add_theme_constant_override("separation", 6)
	_code_box.visible = false
	v.add_child(_code_box)
	var ch := UI.label("Bu kodu arkadaşlarına gönder", 22, UI.NAVY.lerp(UI.KNIT, 0.35), false)
	ch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_box.add_child(ch)
	_code_row = HBoxContainer.new()
	_code_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_code_row.add_theme_constant_override("separation", 10)
	_code_box.add_child(_code_row)

	_list = HBoxContainer.new()
	_list.alignment = BoxContainer.ALIGNMENT_CENTER
	_list.add_theme_constant_override("separation", 14)
	v.add_child(_list)
	_status = UI.label("Bağlanıyor...", 26, UI.NAVY, false)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_status)
	_detail = UI.label("", 16, UI.NAVY.lerp(UI.KNIT, 0.45), false)
	_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.visible = false
	v.add_child(_detail)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	v.add_child(row)
	_mode_btn = UI.button("Rastgele", UI.PAPER, UI.NAVY, "Oyunu seç", "grid", 26)
	_mode_btn.custom_minimum_size.x = 300
	_mode_btn.visible = false
	_mode_btn.pressed.connect(_open_games)
	row.add_child(_mode_btn)
	_start_btn = UI.button("BAŞLAT", UI.GREEN, Color.WHITE, "", "play", 32)
	_start_btn.visible = false
	_start_btn.pressed.connect(_host_start)
	row.add_child(_start_btn)
	_retry_btn = UI.button("TEKRAR DENE", UI.SKY, Color.WHITE, "", "", 30)
	_retry_btn.visible = false
	_retry_btn.pressed.connect(_connect)
	row.add_child(_retry_btn)
	_bots_btn = UI.button("BOTLARLA OYNA", UI.GREEN, Color.WHITE, "", "", 30)
	_bots_btn.visible = false
	_bots_btn.pressed.connect(func():
		_quit_room()
		play_bots.emit())
	row.add_child(_bots_btn)
	var leave := UI.button("ÇIK", Color("e8dfcf"), UI.NAVY, "", "", 30)
	leave.pressed.connect(_leave)
	row.add_child(leave)

	_timer = Timer.new()
	_timer.wait_time = 1.5
	_timer.timeout.connect(_poll)
	add_child(_timer)
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cl.add_child(_overlay)
	_connect()


func _connect() -> void:
	if _connecting:
		return
	_connecting = true
	_connect_t = 0.0
	_fails = 0
	room = {}
	_retry_btn.visible = false
	_bots_btn.visible = false
	_start_btn.visible = false
	_mode_btn.visible = false
	_detail.visible = false
	_status.add_theme_color_override("font_color", UI.NAVY)
	_status.text = "Bağlanıyor..."
	_show_players([])
	var r: Dictionary
	match kind:
		"create":
			_title.text = "ARKADAŞLARLA"
			r = await Online.inst.create_room("friends")
		"host_again":
			_title.text = "ARKADAŞLARLA"
			r = await Online.inst.create_room("friends")
			if r.ok and r.data is Dictionary:
				Net.hand_over(str(r.data.get("code", "")))   # eski odadakiler buraya geçsin
		"guest_again":
			_title.text = "ARKADAŞLARLA"
			r = await _follow_host()
		"join":
			_title.text = "ODAYA KATIL"
			r = await Online.inst.join_room(join_code)
		_:
			_title.text = "ONLINE"
			_status.text = "Rakipler aranıyor..."
			r = await Online.inst.quick_match()
	_connecting = false
	if _left:
		return
	if not r.ok or not (r.data is Dictionary):
		_fail(str(r.error))
		return
	_set_room(r.data)
	_timer.start()


## Aynı kişilerle tekrar: oda sahibinin yeni odasının kodu eski kanaldan gelir.
func _follow_host() -> Dictionary:
	_status.text = "Oda sahibi yeni odayı açıyor..."
	var t := 0.0
	while not _left and t < 60.0:
		if Net.inst == null or (Net.inst.joined and not Net.inst.online(old_host)):
			break
		if Net.inst.next_code != "":
			return await Online.inst.join_room(Net.inst.next_code)
		await get_tree().create_timer(0.5).timeout
		t += 0.5
	kind = "create"   # tekrar deneyince kendi odasını açar
	return {"ok": false, "data": null, "error": "oda sahibi ayrıldı"}


## Hata ekranı: anlaşılır mesaj, tekrar dene ve botlarla oyna.
func _fail(err: String) -> void:
	_timer.stop()
	room = {}
	_code_box.visible = false
	_start_btn.visible = false
	_mode_btn.visible = false
	_retry_btn.visible = true
	_bots_btn.visible = true
	_status.add_theme_color_override("font_color", UI.RED)
	if err in ["bağlantı kurulamadı", "bağlantı hatası", ""]:
		_status.text = "İnternet bağlantısı kurulamadı. Bağlantını kontrol et."
	elif Tr.TEXTS.has(err):
		_status.text = Tr.t("Olmadı: %s") % Tr.t(err)
	else:
		# Sunucunun İngilizce teknik mesajı: küçük yazıyla göster
		_status.text = "Sunucuya bağlanılamadı. Biraz sonra tekrar dene."
		_detail.text = err.left(120)
		_detail.visible = true


func _is_host() -> bool:
	return room.get("host", "") == Online.uid()


func _set_room(d: Dictionary) -> void:
	if room.get("host", "") != d.get("host", ""):
		_elapsed = 0.0
	if room.get("id", "") != d.get("id", ""):
		_open_channel(str(d.get("id", "")))
	room = d
	bots = clampi(bots, 0, MAX_PLAYERS - (room.get("players", []) as Array).size())
	var is_friends: bool = room.get("mode", "") == "friends"
	if is_friends and not _code_box.visible:
		_show_code(str(room.get("code", "")))
	_code_box.visible = is_friends
	_show_players(room.get("players", []))
	if room.get("status", "") == "playing":
		_begin()
		return
	_start_btn.visible = _is_host()
	_mode_btn.visible = true
	_show_mode()
	_update_status()


func _people() -> int:
	return (room.get("players", []) as Array).size() + bots


# --- Canlı kanal: seçilen oyun ve bot sayısı herkese görünür

func _open_channel(id: String) -> void:
	Net.open(id).got.connect(_heard)


func _heard(from: String, ev: String, d: Dictionary) -> void:
	if _started or from != room.get("host", ""):
		return
	if ev == "lobby" and not _is_host():
		var g := str(d.get("g", ""))
		pick = g if MiniGames.exists(g) else ""
		bots = clampi(int(d.get("b", 0)), 0, MAX_PLAYERS - (room.get("players", []) as Array).size())
		_show_players(room.get("players", []))
		_show_mode()
		_update_status()
	elif ev == "start":
		_poll()


func _tell() -> void:
	_say_t = 2.0
	if Net.inst and _is_host():
		Net.inst.say("lobby", {"g": pick, "b": bots})


func _set_bots(n: int) -> void:
	bots = clampi(n, 0, MAX_PLAYERS - (room.get("players", []) as Array).size())
	Sfx.play("click")
	_show_players(room.get("players", []))
	_update_status()
	_tell()


func _show_mode() -> void:
	var l: Label = _mode_btn.get_meta("title")
	l.text = "Rastgele 3 oyun" if pick == "" else MiniGames.info(pick).name
	_mode_btn.disabled = not _is_host()


## Başlamaya engel varsa nedeni; yoksa boş.
func _problem() -> String:
	if _people() < 2:
		return "Arkadaşın katılınca burada görünür. İstersen bot ekle."
	if pick != "" and not MiniGames.fits(pick, _people()):
		return "Bu oyun tam 2 kişilik" if MiniGames.DUEL_MODES.has(pick) else "Bu oyun 2 ya da 4 kişilik"
	if Net.inst == null or not Net.inst.joined:
		return "Canlı bağlantı kuruluyor..."
	return ""


func _update_status() -> void:
	var n: int = (room.get("players", []) as Array).size()
	var online: bool = room.get("mode", "") == "online"
	var bad := _problem()
	_start_btn.disabled = _starting or bad != ""
	_bots_btn.visible = online and n == 1 and bots == 0 and _lonely > LONELY_AFTER
	if online and _people() < 2:
		_status.text = "Rakip aranıyor..."
	elif not _is_host():
		_status.text = "Oda sahibi oyunu seçiyor, birazdan başlıyor..." if online else "Oda sahibi başlatınca oyun başlar..."
	elif bad != "":
		_status.text = bad
	elif online:
		_status.text = Tr.t("Rakip bulundu! Oyun %d sn sonra başlıyor") % maxi(0, ceili(_start_wait() - _ready_t))
	else:
		_status.text = "Herkes hazırsa BAŞLAT!"


func _start_wait() -> float:
	return FULL_WAIT if _people() >= MAX_PLAYERS else AUTO_START_WAIT


## Oyun seçme penceresi: ilk kart rastgele 3 oyun. Kişi sayısına uymayan oyunlar soluk görünür.
func _open_games() -> void:
	if not _is_host() or _starting:
		return
	var v := UI.modal(_overlay, "Oyun Seç", UI.SKY)
	var dim: Control = v.get_meta("dim")
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 12
	var ins := UI.safe_insets(get_viewport())
	sc.custom_minimum_size = Vector2(1060, minf(get_viewport().get_visible_rect().size.y - 2.0 * maxf(ins.y, ins.w) - 190.0, 620.0))
	v.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	sc.add_child(grid)
	for g in [{"id": "", "name": "Rastgele 3 oyun", "color": Color("8b6cf0")}] + MiniGames.LIST:
		if MiniGames.OFFLINE_MODES.has(g.id):
			continue
		grid.add_child(_pick_card(g, dim))


func _pick_card(g: Dictionary, dim: Control) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(200, 180)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	var on: bool = g.id == pick
	var st := UI.box(Color("fffdf8"), 22, 5, UI.GREEN if on else Color("e2d6c0"))
	if on:
		st.set_border_width_all(4)
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(k, st)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var photo := MENU._Photo.new()
	photo.tex = MiniGames.preview(g.id)
	photo.back = g.color
	photo.set_anchors_preset(Control.PRESET_TOP_WIDE)
	photo.offset_left = 4
	photo.offset_right = -4
	photo.offset_top = 4
	photo.offset_bottom = 116
	b.add_child(photo)
	if g.id == "":
		var ic := Icons.View.new("dice", 64, Color.WHITE)
		ic.position = Vector2(68, 28)
		b.add_child(ic)
	var fits: bool = g.id == "" or MiniGames.fits(g.id, maxi(2, _people()))
	var l := UI.label(g.name, UI.fit_size(Tr.t(g.name), 20, 184), UI.NAVY, false)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.offset_top = 118
	l.offset_bottom = -8 if fits else -32
	b.add_child(l)
	if not fits:
		photo.modulate = Color(1, 1, 1, 0.45)
		var why := UI.label("2 kişilik" if MiniGames.DUEL_MODES.has(g.id) else "2 ya da 4 kişilik", 14, UI.RED, false)
		why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		why.set_anchors_preset(Control.PRESET_FULL_RECT)
		why.offset_top = 148
		why.offset_bottom = -4
		b.add_child(why)
	b.pressed.connect(func():
		Sfx.play("click")
		pick = g.id
		_show_mode()
		_update_status()
		_tell()
		dim.queue_free())
	return b


func _show_code(code: String) -> void:
	for c in _code_row.get_children():
		c.queue_free()
	for ch in code:
		var p := PanelContainer.new()
		var st := UI.box(Color("f6efe2"), 16, 4, Color("e2d6c0"))
		st.content_margin_left = 6
		st.content_margin_right = 6
		st.content_margin_top = 0
		st.content_margin_bottom = 4
		st.shadow_size = 0
		p.add_theme_stylebox_override("panel", st)
		p.custom_minimum_size = Vector2(64, 76)
		var l := UI.label(ch, 46, UI.NAVY, false)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		p.add_child(l)
		_code_row.add_child(p)
	var copy := UI.button("KOPYALA", UI.SKY, Color.WHITE, "", "", 24)
	copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	copy.pressed.connect(func():
		DisplayServer.clipboard_set(code)
		UI.toast(_overlay, "Kod kopyalandı"))
	_code_row.add_child(copy)
	var inv := UI.button("DAVET ET", UI.GREEN, Color.WHITE, "", "", 24)
	inv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inv.pressed.connect(func(): Native.invite(code))
	_code_row.add_child(inv)


func _show_players(players: Array) -> void:
	var key := JSON.stringify([players, room.get("host", ""), bots])
	if key == _shown:
		return
	_shown = key
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var looks := NetMatch.bot_looks(players, bots)
	for i in MAX_PLAYERS:
		var k := i - players.size()
		if k < 0:
			_list.add_child(_slot(players[i]))
		else:
			_list.add_child(_bot_slot(looks[k]) if k < looks.size() else _slot(null))


## Eklenen bot: oda sahibi çarpıyla çıkarabilir.
func _bot_slot(look: Dictionary) -> Control:
	var panel := _slot({"id": "bot", "name": look.name, "look": Plush.LOOKS.find(look)})
	if _is_host():
		var x := UI.icon_button("close", Color("efe6d6"), UI.NAVY, 44)
		x.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		x.offset_left = -50
		x.offset_right = -6
		x.offset_top = 6
		x.offset_bottom = 50
		x.pressed.connect(func(): _set_bots(bots - 1))
		panel.add_child(x)
	return panel


## Oyuncu kartı: yüz + isim + SEN / SAHİP; boşsa oda sahibine BOT EKLE düğmesi.
func _slot(p) -> Control:
	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(204, 196)
	var mine: bool = p != null and p.get("id", "") == Online.uid()
	var st := UI.box(Color("fffdf8") if p != null else Color("efe6d6"), 26, 5, UI.SKY if mine else Color("e2d6c0"))
	st.shadow_size = 4 if p != null else 0
	if mine:
		st.set_border_width_all(3)
		st.border_width_bottom = 5
	panel.add_theme_stylebox_override("panel", st)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 10
	v.offset_right = -10
	v.offset_top = 10
	v.offset_bottom = -12
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(v)
	var add := func(text: String, size: int, col: Color) -> Label:
		var l := UI.label(text, UI.fit_size(Tr.t(text), size, 180), col, false)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		return l
	if p == null:
		v.add_child(Icons.View.new("person", 62, UI.NAVY.lerp(UI.KNIT, 0.7)))
		add.call("Boş yer", 22, UI.NAVY.lerp(UI.KNIT, 0.4))
		if _is_host():
			var plus := UI.button("BOT EKLE", UI.SKY, Color.WHITE, "", "robot", 18)
			plus.custom_minimum_size = Vector2(160, 46)
			plus.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			plus.pressed.connect(func(): _set_bots(bots + 1))
			v.add_child(plus)
		return panel
	var look: Dictionary = Plush.LOOKS[clampi(int(p.get("look", 0)), 0, Plush.LOOKS.size() - 1)]
	var av = HUD.Avatar.new(look, UI.SKY if mine else UI.RED, false)
	av.custom_minimum_size = Vector2(84, 84)
	v.add_child(av)
	var pid := str(p.get("id", ""))
	var raw := str(p.get("name", "?"))
	var nm: Label = add.call(Online.display_name(pid, raw), 24, UI.NAVY)
	var tag := "BOT" if pid == "bot" else "SEN" if mine else ("SAHİP" if pid == room.get("host", "") else "HAZIR")
	add.call(tag, 17, UI.SKY if mine else (UI.ORANGE if tag == "SAHİP" else UI.GREEN.darkened(0.15)))
	if not mine and pid != "bot":
		var flag := Online.player_menu_button(_overlay, pid, raw,
			func(): nm.text = Online.display_name(pid, raw))
		flag.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		flag.offset_left = -50
		flag.offset_right = -6
		flag.offset_top = 6
		flag.offset_bottom = 50
		panel.add_child(flag)
	return panel


func _process(delta: float) -> void:
	if _started or _left:
		return
	if _connecting:
		_connect_t += delta
		if _connect_t > 7.0:
			_status.text = "Bağlantı yavaş, biraz daha bekle..."
		return
	if room.is_empty():
		return
	_elapsed += delta
	_say_t -= delta
	if _say_t <= 0.0:
		_tell()
	_update_status()
	if room.get("mode", "") != "online" or _starting:
		return
	var n: int = (room.get("players", []) as Array).size()
	_lonely = _lonely + delta if n == 1 else 0.0
	if not _is_host():
		if Net.inst and Net.inst.online(str(room.get("host", ""))):
			_elapsed = 0.0
		elif _elapsed >= HOST_PATIENCE:
			_rehost()
		return
	if _people() >= 2:
		_ready_t += delta
		if _ready_t >= _start_wait() and Net.inst and Net.inst.joined and _overlay.get_child_count() == 0:
			if _problem() != "":
				pick = ""   # seçilen oyun bu kişi sayısına uymuyor
			_host_start()
		return
	_ready_t = 0.0
	_seek_t += delta
	if _seek_t >= SEEK_EVERY:
		_seek_t = 0.0
		_seek()


## Aynı anda oda açmış iki kişi birbirini bulsun: daha eski bekleyen oda varsa oraya geçilir.
func _seek() -> void:
	_starting = true
	var mine := str(room.id)
	var r: Dictionary = await Online.inst.quick_match()
	_starting = false
	if _left or not r.ok or not (r.data is Dictionary) or str(r.data.get("id", "")) == mine:
		return
	Online.inst.call_rpc("leave_room", {"p_room": mine})
	_set_room(r.data)


## Oda sahibi oyunu kapatmış: sonsuza dek bekleme, kendi odanı aç.
func _rehost() -> void:
	_starting = true
	_elapsed = 0.0
	await Online.inst.call_rpc("leave_room", {"p_room": room.id})
	var r: Dictionary = await Online.inst.create_room("online")
	_starting = false
	if _left:
		return
	if r.ok and r.data is Dictionary:
		_set_room(r.data)
	else:
		_fail(str(r.error))


func _poll() -> void:
	if _polling or _starting or _left or _started or room.is_empty():
		return
	_polling = true
	var asked: String = str(room.id)
	var r: Dictionary = await Online.inst.call_rpc("room_state", {"p_room": asked})
	_polling = false
	if _left or _started or _starting or str(room.get("id", "")) != asked:
		return
	if r.ok and r.data is Dictionary:
		_fails = 0
		_set_room(r.data)
	else:
		_fails += 1
		if _fails >= 4:
			_fail(str(r.error))


func _host_start() -> void:
	if _starting or _started or room.is_empty() or not _is_host() or _problem() != "":
		return
	_starting = true
	_start_btn.disabled = true
	var games := Net.encode([pick] if pick != "" else MiniGames.party_pick(3, _people(), true), bots)
	var r: Dictionary = await Online.inst.call_rpc("start_room", {"p_room": room.id, "p_games": games})
	_starting = false
	_start_btn.disabled = false
	if _left:
		return
	if r.ok and r.data is Dictionary:
		Net.inst.say("start")
		_set_room(r.data)
		return
	_ready_t = 0.0   # hemen üst üste deneme; sayaç yeniden saysın
	_fails += 1
	if _fails >= 3:
		_fail(str(r.error))
	elif room.get("mode", "") == "friends":
		UI.toast(_overlay, Tr.t("Başlatılamadı: %s") % Tr.t(r.error))


func _begin() -> void:
	if _started:
		return
	_started = true
	_timer.stop()
	start_match.emit(room)


func _quit_room() -> void:
	_left = true
	_timer.stop()
	if not room.is_empty() and not _started:
		Online.inst.call_rpc("leave_room", {"p_room": room.id})


func _leave() -> void:
	_quit_room()
	back.emit()
