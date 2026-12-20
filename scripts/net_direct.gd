class_name NetDirect
extends RefCounted
## İki telefon arasında doğrudan bağlantı (WebRTC). Supabase yalnız tanıştırır; maç verisi aradan geçmez.
## Eklenti (addons/webrtc_native) yoksa ya da internet izin vermezse `live()` hep false kalır,
## Net her şeyi eskisi gibi sunucudan yollar.

signal got(ev: String, d: Dictionary)
signal tell(d: Dictionary)          ## karşıya sunucu üzerinden gidecek tanışma haberi

const STUN := ["stun:stun.cloudflare.com:3478", "stun:stun.l.google.com:19302"]
const TRY_SECS := 12.0      ## bu sürede bağlanamazsa yeniden dener
const TRIES := 3
const PING := 0.5
const QUIET := 1.5          ## bu kadar ses çıkmazsa sunucu yoluna dönülür
const MAX_PACKET := 16000

var caller := false         ## teklifi bu telefon mu yapar
var _pc: WebRTCPeerConnection
var _fast: WebRTCDataChannel    ## konumlar: kaybolan yeniden gönderilmez
var _sure: WebRTCDataChannel    ## olaylar: mutlaka ve sırayla ulaşır
var _n := 0                 ## kaçıncı deneme (eski denemenin haberi karışmasın)
var _age := 0.0
var _ping := 0.0
var _heard := -INF
var _remote := false
var _early: Array = []      ## karşının tarifi gelmeden ulaşan adresler
var _out: Array = []        ## toplu yollanacak kendi adreslerimiz
var _out_t := 0.0


static func available() -> bool:
	return ClassDB.class_exists("WebRTCLibPeerConnection")


func start() -> void:
	if caller:
		_open(_n + 1)
		_pc.create_offer()


func _open(n: int) -> void:
	close()
	_n = n
	_age = 0.0
	_remote = false
	_early.clear()
	_out.clear()
	_pc = WebRTCPeerConnection.new()
	if _pc.initialize({"iceServers": [{"urls": STUN}]}) != OK:
		_pc = null
		return
	_pc.session_description_created.connect(func(type: String, sdp: String):
		if _pc:
			_pc.set_local_description(type, sdp)
			tell.emit({"n": _n, "t": type, "s": sdp}))
	_pc.ice_candidate_created.connect(func(m: String, i: int, c: String): _out.append([m, i, c]))
	_fast = _pc.create_data_channel("fast", {"negotiated": true, "id": 1, "maxRetransmits": 0})
	_sure = _pc.create_data_channel("sure", {"negotiated": true, "id": 2})


func close() -> void:
	if _pc:
		_pc.close()
	_pc = null
	_fast = null
	_sure = null
	_heard = -INF


## Karşıdan sunucu yoluyla gelen tanışma haberi.
func hear(d: Dictionary) -> void:
	var n := int(d.get("n", 0))
	var type := str(d.get("t", ""))
	if type == "offer" and not caller and n != _n:
		_open(n)
	if _pc == null or n != _n:
		return
	if type == ("answer" if caller else "offer") and not _remote:
		_remote = _pc.set_remote_description(type, str(d.get("s", ""))) == OK
		for c in _early:
			_add(c)
		_early.clear()
	for c in d.get("c", []) if d.get("c") is Array else []:
		if not (c is Array) or c.size() < 3 or _early.size() > 60:
			continue
		if _remote:
			_add(c)
		else:
			_early.append(c)


func _add(c: Array) -> void:
	_pc.add_ice_candidate(str(c[0]), int(c[1]), str(c[2]))


func live() -> bool:
	return _pc != null and _sure != null and _sure.get_ready_state() == WebRTCDataChannel.STATE_OPEN \
		and _fast.get_ready_state() == WebRTCDataChannel.STATE_OPEN and Net.now() - _heard < QUIET


func send(ev: String, d: Dictionary, sure: bool) -> void:
	(_sure if sure else _fast).put_packet(JSON.stringify([ev, d]).to_utf8_buffer())


func poll(delta: float) -> void:
	if _pc == null:
		return
	_pc.poll()
	_age += delta
	_out_t -= delta
	if not _out.is_empty() and _out_t <= 0.0:
		_out_t = 0.3
		tell.emit({"n": _n, "c": _out.duplicate()})
		_out.clear()
	var open := _sure.get_ready_state() == WebRTCDataChannel.STATE_OPEN \
		and _fast.get_ready_state() == WebRTCDataChannel.STATE_OPEN
	if open:
		_ping -= delta
		if _ping <= 0.0:
			_ping = PING
			_fast.put_packet("[]".to_utf8_buffer())
		for ch in [_sure, _fast]:
			while ch.get_available_packet_count() > 0:
				_read(ch.get_packet())
	if live():
		_age = 0.0
	elif caller and _age > TRY_SECS and _n < TRIES:
		start()


func _read(b: PackedByteArray) -> void:
	_heard = Net.now()
	if b.size() > MAX_PACKET:
		return
	var m = JSON.parse_string(b.get_string_from_utf8())
	if m is Array and m.size() == 2 and m[0] is String and m[1] is Dictionary:
		got.emit(m[0], m[1])
