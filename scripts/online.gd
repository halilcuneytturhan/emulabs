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
const SITE := "https://halilcuneytturhan.github.io/emulabs/"


## Sitedeki sayfa, oyunun dilinde: "privacy", "terms" ya da "support" (kaynakları docs/).
static func page(what: String) -> String:
	var lang := Tr.current()
	return SITE + ("" if lang == "tr" else lang + "/") + what + ".html"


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


# ---------------------------------------------------------------- Moderasyon / veri

## Engellenen oyuncunun adı hiçbir yerde gösterilmez.
static func display_name(id: String, name: String) -> String:
	if id != "" and Profile.blocked.has(id):
		return "Engellendi"
	return name


static func block(id: String) -> void:
	if id != "" and not Profile.blocked.has(id):
		Profile.blocked.append(id)
		Profile.save()


## Oyuncu adının satırına konan "..." düğmesi: şikayet et / engelle.
static func player_menu_button(parent: Control, id: String, name: String, on_change := Callable()) -> Control:
	if id == "" or id == uid() or id == "me":
		return Control.new()
	var b := UI.icon_button("flag", Color("efe6d6"), UI.NAVY, 44)
	b.tooltip_text = "Şikayet et / engelle"
	b.pressed.connect(func(): _open_player_menu(parent, id, name, on_change))
	return b


static func _open_player_menu(parent: Control, id: String, name: String, on_change: Callable) -> void:
	var v := UI.modal(parent, "Oyuncu", UI.RED)
	v.add_child(UI.label(display_name(id, name), 30, UI.NAVY, false))
	var dim: Control = v.get_meta("dim")
	var rep := UI.button("UYGUNSUZ AD - ŞİKAYET ET", UI.RED, Color.WHITE, "", "flag", 26)
	rep.pressed.connect(func():
		rep.disabled = true
		var r: Dictionary = await inst.call_rpc("report_player", {"p_player": id, "p_reason": "uygunsuz ad", "p_name": name})
		block(id)
		UI.toast(parent, "Şikayetin alındı, oyuncu engellendi" if r.ok else Tr.t("Gönderilemedi: %s") % Tr.t(r.error))
		if on_change.is_valid():
			on_change.call()
		dim.queue_free())
	v.add_child(rep)
	var blk := UI.button("ENGELLE", Color("e8dfcf"), UI.NAVY, "Adını bir daha görmezsin", "close", 26)
	blk.pressed.connect(func():
		block(id)
		UI.toast(parent, "Oyuncu engellendi")
		if on_change.is_valid():
			on_change.call()
		dim.queue_free())
	v.add_child(blk)


## Sunucudaki hesabı ve tüm online verileri siler, cihazdaki oturumu unutur.
func delete_my_data() -> Dictionary:
	var r := await call_rpc("delete_my_data")
	if r.ok:
		_token = ""
		_refresh = ""
		_uid = ""
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SESSION_PATH))
	return r
