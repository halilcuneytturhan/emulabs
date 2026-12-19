extends Node
## ONLINE LOBİ: hızlı eşleşme ya da arkadaşlarla oda (kodla katıl).
## Oda durumu 1,5 sn'de bir sorgulanır; sahibi başlatınca herkes aynı 3 oyunla başlar.

signal start_match(room: Dictionary)
signal play_bots
signal back

const HUD := preload("res://scripts/hud.gd")
const MAX_PLAYERS := 4
const AUTO_START_WAIT := 10.0   ## online modda sahibi bu kadar sonra tek başına da başlatır
const HOST_PATIENCE := 25.0     ## oda sahibi kaybolduysa bu kadar sonra yeni oda açılır

var kind := "online"            ## online | create | join
var join_code := ""
var room: Dictionary = {}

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
	_detail.visible = false
	_status.add_theme_color_override("font_color", UI.NAVY)
	_status.text = "Bağlanıyor..."
	_show_players([])
	var r: Dictionary
	match kind:
		"create":
			_title.text = "ARKADAŞLARLA"
			r = await Online.inst.create_room("friends")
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


## Hata ekranı: anlaşılır mesaj, tekrar dene ve botlarla oyna.
func _fail(err: String) -> void:
	_timer.stop()
	room = {}
	_code_box.visible = false
	_start_btn.visible = false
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
	room = d
	var is_friends: bool = room.get("mode", "") == "friends"
	if is_friends and not _code_box.visible:
		_show_code(str(room.get("code", "")))
	_code_box.visible = is_friends
	_show_players(room.get("players", []))
	if room.get("status", "") == "playing":
		_begin()
		return
	_start_btn.visible = _is_host() and is_friends
	_update_status()


func _update_status() -> void:
	var n: int = (room.get("players", []) as Array).size()
	if room.get("mode", "") == "friends":
		_status.text = "Arkadaşların katılınca burada görünür. Hazır olunca BAŞLAT!" if _is_host() else "Oda sahibi başlatınca oyun başlar..."
	elif _is_host():
		_status.text = Tr.t("Rakipler aranıyor (%d/%d) · Oyun %d sn sonra başlıyor") % [n, MAX_PLAYERS, maxi(0, ceili(AUTO_START_WAIT - _elapsed))]
	else:
		_status.text = "Oda bulundu! Oyun birazdan başlıyor..."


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


func _show_players(players: Array) -> void:
	var key := JSON.stringify([players, room.get("host", "")])
	if key == _shown:
		return
	_shown = key
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for i in MAX_PLAYERS:
		_list.add_child(_slot(players[i] if i < players.size() else null))


## Oyuncu kartı: yüz + isim + SEN / SAHİP; boşsa bot yeri.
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
		add.call("Bot oynar", 17, UI.NAVY.lerp(UI.KNIT, 0.5))
		return panel
	var look: Dictionary = Plush.LOOKS[clampi(int(p.get("look", 0)), 0, Plush.LOOKS.size() - 1)]
	var av = HUD.Avatar.new(look, UI.SKY if mine else UI.RED, false)
	av.custom_minimum_size = Vector2(84, 84)
	v.add_child(av)
	var pid := str(p.get("id", ""))
	var raw := str(p.get("name", "?"))
	var nm: Label = add.call(Online.display_name(pid, raw), 24, UI.NAVY)
	var tag := "SEN" if mine else ("SAHİP" if pid == room.get("host", "") else "HAZIR")
	add.call(tag, 17, UI.SKY if mine else (UI.ORANGE if tag == "SAHİP" else UI.GREEN.darkened(0.15)))
	if not mine:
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
	if room.get("mode", "") != "online":
		return
	_update_status()
	if _starting:
		return
	if _is_host():
		if (room.get("players", []) as Array).size() >= MAX_PLAYERS or _elapsed >= AUTO_START_WAIT:
			_host_start()
	elif _elapsed >= HOST_PATIENCE:
		_rehost()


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
	if _starting or _started or room.is_empty() or not _is_host():
		return
	_starting = true
	_start_btn.disabled = true
	var games := MiniGames.party_pick(3)
	var r: Dictionary = await Online.inst.call_rpc("start_room", {"p_room": room.id, "p_games": games})
	_starting = false
	_start_btn.disabled = false
	if _left:
		return
	if r.ok and r.data is Dictionary:
		_set_room(r.data)
		return
	_elapsed = 0.0   # hemen üst üste deneme; sayaç yeniden saysın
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
