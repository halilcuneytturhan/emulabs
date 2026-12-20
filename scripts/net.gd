class_name Net
extends Node
## Odanın canlı kanalı (Supabase Realtime, Broadcast). Sunucuya yeni tablo ya da işlev istemez.
##   Net.open(oda_kimliği)   kanala bağlanır (aynı oda açıksa dokunmaz), kopunca kendisi yeniden dener
##   Net.inst.say("ad", {})  odadaki diğer herkese gönderir
##   Net.inst.got            başka bir oyuncudan gelen mesaj
## Ücretsiz Supabase planı: saniyede 100, ayda 2 milyon mesaj. Bu yüzden konumlar saniyede 10 kez gider.

signal got(from: String, ev: String, d: Dictionary)

const HEARTBEAT := 20.0
const RETRY := 1.5
const HELLO_EVERY := 2.0
const GONE_AFTER := 9.0      ## bu kadar ses çıkmayan oyuncu gitmiş sayılır

static var inst: Net
static var _old: Net         ## biten odanın kanalı: yeni odanın kodunu bir süre daha duyurur

var room := ""
var joined := false
var people := {}             ## oyuncu kimliği -> {outfit, seen}
var lobby := {}              ## oda sahibinin seçimi: {game, bots}
var next_code := ""          ## sahibi yeni oda açtıysa kodu (aynı kişilerle tekrar)
var _announce := 0.0         ## bu kadar sn daha yeni odanın kodunu söyle, sonra kapan
var _ws: WebSocketPeer
var _ref := 0
var _beat := 0.0
var _wait := 0.0
var _hello := 0.0


static func open(room_id: String) -> Net:
	if inst and inst.room == room_id:
		return inst
	if inst:
		inst._end()
	inst = Net.new()
	inst.name = "Net"
	inst.room = room_id
	inst.process_mode = Node.PROCESS_MODE_ALWAYS
	Online.inst.add_child(inst)
	return inst


static func close() -> void:
	for n in [inst, _old]:
		if is_instance_valid(n):
			n._end()
	inst = null
	_old = null


func _end() -> void:
	say("bye")
	if _ws:
		_ws.poll()
		_ws.close()
	queue_free()


## Aynı kişilerle yeni oda: eski kanal açık kalıp yeni kodu duyurur, herkes oraya geçer.
static func hand_over(code: String) -> void:
	if inst == null:
		return
	if is_instance_valid(_old):
		_old._end()
	_old = inst
	_old.next_code = code
	_old._announce = 90.0
	_old._hello = 0.0
	inst = null


static func now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _process(delta: float) -> void:
	if _announce > 0.0:
		_announce -= delta
		if _announce <= 0.0:
			_end()
			return
	if _ws == null:
		_wait -= delta
		if _wait <= 0.0:
			_connect()
		return
	_ws.poll()
	match _ws.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			if _ref == 0:
				_push("phx_join", {"config": {"broadcast": {"ack": false, "self": false}, "presence": {"key": ""},
					"private": false}, "access_token": Online.inst._token})
			while _ws.get_available_packet_count() > 0:
				_read(_ws.get_packet().get_string_from_utf8())
			_beat -= delta
			if _beat <= 0.0:
				_beat = HEARTBEAT
				_raw("phoenix", "heartbeat", {})
			_hello -= delta
			if joined and _hello <= 0.0:
				_hello = HELLO_EVERY
				if _announce > 0.0:
					say("next", {"code": next_code})
				else:
					say("hi", {"o": Profile.outfit})
		WebSocketPeer.STATE_CLOSED:
			_drop()


func _connect() -> void:
	_wait = RETRY
	if Online.inst.url == "":
		return
	_ws = WebSocketPeer.new()
	_ws.inbound_buffer_size = 1 << 18
	_ws.outbound_buffer_size = 1 << 18
	_ref = 0
	_beat = HEARTBEAT
	var u: String = Online.inst.url.replace("https://", "wss://").replace("http://", "ws://")
	if _ws.connect_to_url("%s/realtime/v1/websocket?apikey=%s&vsn=1.0.0" % [u, Online.inst.anon_key]) != OK:
		_drop()


func _drop() -> void:
	joined = false
	_ws = null
	_wait = RETRY


func _raw(topic: String, event: String, payload: Dictionary) -> void:
	_ref += 1
	var m := {"topic": topic, "event": event, "payload": payload, "ref": str(_ref)}
	if topic != "phoenix":
		m["join_ref"] = "1"
	_ws.send_text(JSON.stringify(m))


func _push(event: String, payload: Dictionary) -> void:
	_raw("realtime:oda-" + room, event, payload)


func say(ev: String, d := {}) -> void:
	if joined and _ws and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_push("broadcast", {"type": "broadcast", "event": ev, "payload": {"f": Online.uid(), "d": d}})


func _read(text: String) -> void:
	var m = JSON.parse_string(text)
	if not (m is Dictionary) or not (m.get("payload") is Dictionary):
		return
	var p: Dictionary = m.payload
	match m.get("event", ""):
		"phx_reply":
			if m.get("topic", "") != "phoenix" and str(m.get("ref", "")) == "1":
				if p.get("status", "") == "ok":
					joined = true
					_hello = 0.0
				else:
					_ws.close()
		"phx_error", "phx_close":
			if m.get("topic", "") != "phoenix":
				_ws.close()
		"broadcast":
			var b = p.get("payload")
			if b is Dictionary and b.get("f") is String and b.get("d") is Dictionary:
				_heard(b.f, str(p.get("event", "")), b.d)


func _heard(from: String, ev: String, d: Dictionary) -> void:
	if from == Online.uid():
		return
	if not people.has(from):
		people[from] = {"outfit": {}, "seen": 0.0}
		_hello = 0.0   # yeni gelen bizi de hemen tanısın
	people[from].seen = now()
	match ev:
		"hi":
			if d.get("o") is Dictionary:
				people[from].outfit = d.o
		"bye":
			people.erase(from)
		"lobby":
			lobby = d
		"next":
			next_code = str(d.get("code", ""))
	got.emit(from, ev, d)


## Oyuncu şu an kanalda mı? (kendin her zaman bağlantın varsa)
func online(id: String) -> bool:
	if id == Online.uid():
		return joined
	return people.has(id) and now() - people[id].seen < GONE_AFTER


# --- Maç ayarı, sunucunun oyun listesinde taşınır: "futbol_bb" = futbol + 2 bot.
# Tek oyun seçilince diğer iki yer "tek" olur. Böylece sunucu şeması değişmez.

static func encode(games: Array, bots: int) -> Array:
	var out := games.duplicate()
	while out.size() < 3:
		out.append("tek")
	if bots > 0:
		out[0] = "%s_%s" % [out[0], "b".repeat(bots)]
	return out


static func decode(list: Array) -> Dictionary:
	var games: Array = []
	var bots := 0
	for g in list:
		var parts := str(g).split("_")
		if parts.size() > 1:
			bots = parts[1].length()
		if MiniGames.exists(parts[0]):
			games.append(parts[0])
	return {"games": games, "bots": clampi(bots, 0, 3)}
