extends Node
## ONLINE LOBİ: hızlı eşleşme ya da arkadaşlarla oda (kodla katıl).
## Oda durumu 1,5 sn'de bir sorgulanır; sahibi başlatınca herkes aynı 3 oyunla başlar.

signal start_match(room: Dictionary)
signal back

const MAX_PLAYERS := 4
const AUTO_START_WAIT := 10.0   ## online modda sahibi bu kadar sonra tek başına da başlatır

var kind := "online"            ## online | create | join
var join_code := ""
var room: Dictionary = {}

var _cl: CanvasLayer
var _overlay: Control  ## şikayet/engelle penceresi için
var _title: Label
var _status: Label
var _code_box: PanelContainer
var _code_label: Label
var _list: VBoxContainer
var _start_btn: Button
var _timer: Timer
var _elapsed := 0.0
var _fails := 0
var _busy := false
var _left := false
var _started := false


func _ready() -> void:
	_cl = CanvasLayer.new()
	add_child(_cl)
	_cl.add_child(UI.background())
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.add_theme_constant_override("separation", 16)
	v.custom_minimum_size = Vector2(620, 0)
	_cl.add_child(v)
	_title = UI.label("ONLINE", 64, UI.GOLD)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_title)
	_code_box = PanelContainer.new()
	_code_box.add_theme_stylebox_override("panel", UI.box(Color("fffaf0"), 26, 6, Color("e2d6c0")))
	_code_label = UI.label("", 56, UI.NAVY, false)
	_code_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_box.add_child(_code_label)
	_code_box.visible = false
	v.add_child(_code_box)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	v.add_child(_list)
	_status = UI.label("Bağlanıyor...", 28, UI.NAVY, false)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_status)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	v.add_child(row)
	_start_btn = UI.button("BAŞLAT", UI.GREEN, Color.WHITE, "", "", 36)
	_start_btn.visible = false
	_start_btn.pressed.connect(_host_start)
	row.add_child(_start_btn)
	var leave := UI.button("ÇIK", Color("e8dfcf"), UI.NAVY, "", "", 36)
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
	var r: Dictionary
	match kind:
		"create":
			_title.text = "ODA KUR"
			r = await Online.inst.create_room("friends")
		"join":
			_title.text = "ODAYA KATIL"
			r = await Online.inst.join_room(join_code)
		_:
			_title.text = "ONLINE"
			_status.text = "Rakipler aranıyor..."
			r = await Online.inst.quick_match()
	if _left:
		return
	if not r.ok:
		_status.text = Tr.t("Olmadı: %s") % Tr.t(r.error)
		_status.add_theme_color_override("font_color", UI.RED)
		return
	_set_room(r.data)
	_timer.start()


func _is_host() -> bool:
	return room.get("host", "") == Online.uid()


func _set_room(d: Dictionary) -> void:
	room = d
	var is_friends: bool = room.get("mode", "") == "friends"
	_code_box.visible = is_friends
	_code_label.text = Tr.t("KOD: %s") % str(room.get("code", ""))
	for c in _list.get_children():
		c.queue_free()
	var players: Array = room.get("players", [])
	for i in MAX_PLAYERS:
		_list.add_child(_slot(players[i] if i < players.size() else null))
	if room.get("status", "") == "playing":
		_begin()
		return
	if _is_host():
		_start_btn.visible = true
		if is_friends:
			_status.text = "Arkadaşların kodu girince burada görünür. Hazır olunca BAŞLAT!"
		else:
			_status.text = Tr.t("Rakipler bekleniyor... (%d/%d)") % [players.size(), MAX_PLAYERS]
	else:
		_start_btn.visible = false
		_status.text = "Oda sahibi başlatınca oyun başlar..."


func _slot(p) -> Control:
	var panel := PanelContainer.new()
	var st := UI.box(Color("fffaf0") if p != null else Color("efe6d6"), 22, 4, Color("e2d6c0"))
	st.content_margin_left = 20
	st.content_margin_right = 20
	st.content_margin_top = 8
	st.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", st)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	panel.add_child(h)
	if p == null:
		var l := UI.label("Boş yer (bot oynar)", 26, UI.NAVY.lerp(UI.KNIT, 0.5), false)
		h.add_child(l)
		return panel
	var look: Dictionary = Plush.LOOKS[clampi(int(p.get("look", 0)), 0, Plush.LOOKS.size() - 1)]
	var dot := ColorRect.new()
	dot.color = look.color
	dot.custom_minimum_size = Vector2(36, 36)
	h.add_child(dot)
	var pid := str(p.get("id", ""))
	var nm := UI.label(Online.display_name(pid, str(p.get("name", "?"))), 30, UI.NAVY, false)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(nm)
	h.add_child(Online.player_menu_button(_overlay, pid, str(p.get("name", "?")),
		func(): nm.text = Online.display_name(pid, str(p.get("name", "?")))))
	var tag := ""
	if p.get("id", "") == Online.uid():
		tag = "SEN"
	elif p.get("id", "") == room.get("host", ""):
		tag = "SAHİP"
	if tag != "":
		h.add_child(UI.label(tag, 20, UI.ORANGE, false))
	return panel


func _process(delta: float) -> void:
	if room.is_empty() or _started:
		return
	_elapsed += delta
	if room.get("mode", "") == "online" and _is_host() and not _busy:
		var n: int = (room.get("players", []) as Array).size()
		if n >= MAX_PLAYERS or _elapsed >= AUTO_START_WAIT:
			_host_start()


func _poll() -> void:
	if _busy or _left or _started or room.is_empty():
		return
	_busy = true
	var r: Dictionary = await Online.inst.call_rpc("room_state", {"p_room": room.id})
	_busy = false
	if _left or _started:
		return
	if r.ok and r.data is Dictionary:
		_fails = 0
		_set_room(r.data)
	else:
		_fails += 1
		if _fails >= 4:
			_status.text = "Bağlantı koptu"
			_timer.stop()


func _host_start() -> void:
	if _busy or _started or not _is_host():
		return
	_busy = true
	_start_btn.disabled = true
	var games := MiniGames.party_pick(3)
	var r: Dictionary = await Online.inst.call_rpc("start_room", {"p_room": room.id, "p_games": games})
	_busy = false
	_start_btn.disabled = false
	if r.ok and r.data is Dictionary:
		_set_room(r.data)
	else:
		_status.text = Tr.t("Başlatılamadı: %s") % Tr.t(r.error)


func _begin() -> void:
	if _started:
		return
	_started = true
	_timer.stop()
	start_match.emit(room)


func _leave() -> void:
	_left = true
	_timer.stop()
	if not room.is_empty() and not _started:
		Online.inst.call_rpc("leave_room", {"p_room": room.id})
	back.emit()
