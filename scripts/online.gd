class_name Online
extends Node
## Online servis istemcisi (Supabase: anonim giriş + RPC).
##
## Ayar dosyası (ilk bulunan kullanılır):
##   user://online.cfg   ve   res://online_config.cfg
##   [server]
##   url = "https://PROJE.supabase.co"
##   anon_key = "ey..."
## Ayar yoksa online kapalıdır (enabled == false) ve oyun çevrim dışı çalışır.
## Kurulum adımları: backend/README.md

const SESSION_PATH := "user://online_session.cfg"

static var inst: Online
var url := ""
var anon_key := ""
var _token := ""
var _refresh := ""
var _expires_at := 0
var _uid := ""
var last_error := ""


static func boot(parent: Node) -> void:
	if inst:
		return
	inst = Online.new()
	inst.name = "Online"
	parent.add_child(inst)
	inst._load_config()


static func enabled() -> bool:
	return inst != null and inst.url != "" and inst.anon_key != ""


static func uid() -> String:
	return inst._uid if inst else ""


func _load_config() -> void:
	for p in ["user://online.cfg", "res://online_config.cfg"]:
		var cfg := ConfigFile.new()
		if cfg.load(p) == OK:
			url = String(cfg.get_value("server", "url", "")).rstrip("/")
			anon_key = String(cfg.get_value("server", "anon_key", ""))
			if url != "" and anon_key != "":
				break
	var s := ConfigFile.new()
	if s.load(SESSION_PATH) == OK:
		_refresh = s.get_value("s", "refresh", "")
		_uid = s.get_value("s", "uid", "")


func _save_session() -> void:
	var s := ConfigFile.new()
	s.set_value("s", "refresh", _refresh)
	s.set_value("s", "uid", _uid)
	s.save(SESSION_PATH)


## Ham HTTP isteği. Dönüş: {ok: bool, code: int, data: Variant, error: String}
func _http(method: int, path: String, body = null, auth := true) -> Dictionary:
	var req := HTTPRequest.new()
	req.timeout = 12.0
	add_child(req)
	var headers := PackedStringArray(["apikey: " + anon_key, "Content-Type: application/json"])
	if auth and _token != "":
		headers.append("Authorization: Bearer " + _token)
	elif auth:
		headers.append("Authorization: Bearer " + anon_key)
	var payload := "" if body == null else JSON.stringify(body)
	var err := req.request(url + path, headers, method, payload)
	if err != OK:
		req.queue_free()
		return {"ok": false, "code": 0, "data": null, "error": "bağlantı kurulamadı"}
	var res: Array = await req.request_completed
	req.queue_free()
	var code: int = res[1]
	var text: String = (res[3] as PackedByteArray).get_string_from_utf8()
	var data = JSON.parse_string(text) if text != "" else null
	if res[0] != HTTPRequest.RESULT_SUCCESS or code < 200 or code >= 300:
		var msg := "bağlantı hatası"
		if data is Dictionary:
			msg = str(data.get("message", data.get("msg", data.get("error_description", msg))))
		return {"ok": false, "code": code, "data": data, "error": msg}
	return {"ok": true, "code": code, "data": data, "error": ""}


func _apply_session(d: Dictionary) -> void:
	_token = d.get("access_token", "")
	_refresh = d.get("refresh_token", _refresh)
	_expires_at = int(Time.get_unix_time_from_system()) + int(d.get("expires_in", 3600))
	var u = d.get("user", {})
	if u is Dictionary and u.has("id"):
		_uid = u.id
	_save_session()


## Anonim oturum aç (varsa yenile). true = hazır.
func ensure_session() -> bool:
	if not enabled():
		last_error = "Online ayarlanmamış"
		return false
	var now := int(Time.get_unix_time_from_system())
	if _token != "" and now < _expires_at - 60:
		return true
	if _refresh != "":
		var r := await _http(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=refresh_token",
			{"refresh_token": _refresh}, false)
		if r.ok and r.data is Dictionary:
			_apply_session(r.data)
			return true
	var s := await _http(HTTPClient.METHOD_POST, "/auth/v1/signup", {}, false)
	if s.ok and s.data is Dictionary and s.data.has("access_token"):
		_apply_session(s.data)
		return true
	last_error = s.error
	return false


## RPC çağır. Dönüş: {ok, data, error}
func call_rpc(fn: String, args := {}) -> Dictionary:
	if not await ensure_session():
		return {"ok": false, "data": null, "error": last_error}
	var r := await _http(HTTPClient.METHOD_POST, "/rest/v1/rpc/" + fn, args)
	if not r.ok and r.code == 401:
		# Süresi dolmuş oturum: yenile ve bir kez daha dene
		_token = ""
		if await ensure_session():
			r = await _http(HTTPClient.METHOD_POST, "/rest/v1/rpc/" + fn, args)
	if not r.ok:
		last_error = r.error
	return r


# ---------------------------------------------------------------- Kısayollar

func sync_profile() -> void:
	if enabled():
		await call_rpc("upsert_player", {"p_name": Profile.player_name, "p_look": Profile.look_index,
			"p_trophies": Profile.trophies})


func create_room(mode: String) -> Dictionary:
	await sync_profile()
	return await call_rpc("create_room", {"p_name": Profile.player_name, "p_look": Profile.look_index, "p_mode": mode})


func join_room(code: String) -> Dictionary:
	await sync_profile()
	return await call_rpc("join_room", {"p_code": code, "p_name": Profile.player_name, "p_look": Profile.look_index})


func quick_match() -> Dictionary:
	await sync_profile()
	return await call_rpc("quick_match", {"p_name": Profile.player_name, "p_look": Profile.look_index})
