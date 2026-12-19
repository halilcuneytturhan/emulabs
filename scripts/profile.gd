class_name Profile
extends RefCounted
## Oyuncu verisi ve ayarlar: elmas, emote paketi, istatistik, ses/titreşim,
## seçili karakter. Cihazda (user://) saklanır. Online açıkken yalnızca oyuncu adı,
## karakter ve kupa sunucuya gider (bkz. Online.sync_profile).

const PATH := "user://profile.cfg"
const EMOTE_PACK_PRICE := 200

static var diamonds := 265
static var emote_pack := false
static var player_name := "Emuci"
static var look_index := 0
static var sound := true      ## ses efektleri
static var music := true      ## menü müziği
static var vibrate := true
static var played := 0
static var wins := 0
static var outfit := {}          ## slot -> ürün id
static var owned: Array = []       ## alınan ürünler
static var owned_looks: Array = [] ## satın alınan karakter adları
static var stick_sens := 1.0     ## 0.6 .. 1.6
static var stick_size := 1.0     ## 0.8 .. 1.3
static var stick_dead := 0.12    ## ölü bölge
static var stick_float := false  ## dokunduğun yerde beliren joystick
static var trophies := 0
static var clan := {}             ## {name, tag, icon, color, code}
static var medals := {}           ## oyun id -> en iyi madalya (0 altın, 1 gümüş, 2 bronz)
static var blocked: Array = []    ## engellenen oyuncu kimlikleri (adları gösterilmez)
static var bot_level := 1         ## bot zorluğu: 0 kolay, 1 orta, 2 zor
static var play_level := 1        ## o anki oyunda geçerli zorluk (online odalarda hep orta)
static var lang := ""             ## "" = cihaz dili, yoksa "tr" / "en" / "es"
static var plus := false          ## EmuLabs Plus üyesi mi (App Store'dan doğrulanır, bkz. Iap)
static var txns: Array = []       ## teslim edilen elmas satın alma işlemleri
static var ad_parties := 0        ## biten parti sayısı (ilk partide geçiş reklamı yok)
static var free_day := ""         ## mağazadaki bedava elmasın son günü
static var free_used := 0
static var _loaded := false



static func load_data() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	diamonds = cfg.get_value("p", "diamonds", diamonds)
	emote_pack = cfg.get_value("p", "emote_pack", emote_pack)
	player_name = cfg.get_value("p", "player_name", player_name)
	look_index = cfg.get_value("p", "look_index", look_index)
	sound = cfg.get_value("p", "sound", sound)
	music = cfg.get_value("p", "music", sound)   # eski kayıt: sesi kapatan müziği de kapatmıştı
	vibrate = cfg.get_value("p", "vibrate", vibrate)
	played = cfg.get_value("p", "played", played)
	wins = cfg.get_value("p", "wins", wins)
	outfit = cfg.get_value("p", "outfit", outfit)
	trophies = cfg.get_value("p", "trophies", trophies)
	clan = cfg.get_value("p", "clan", clan)
	stick_sens = cfg.get_value("p", "stick_sens", stick_sens)
	stick_size = cfg.get_value("p", "stick_size", stick_size)
	stick_dead = cfg.get_value("p", "stick_dead", stick_dead)
	stick_float = cfg.get_value("p", "stick_float", stick_float)
	owned = cfg.get_value("p", "owned", owned)
	owned_looks = cfg.get_value("p", "owned_looks", owned_looks)
	medals = cfg.get_value("p", "medals", medals)
	blocked = cfg.get_value("p", "blocked", blocked)
	plus = cfg.get_value("p", "plus", plus)
	txns = cfg.get_value("p", "txns", txns)
	ad_parties = cfg.get_value("p", "ad_parties", ad_parties)
	free_day = cfg.get_value("p", "free_day", free_day)
	free_used = cfg.get_value("p", "free_used", free_used)
	lang = cfg.get_value("p", "lang", lang)
	bot_level = clampi(int(cfg.get_value("p", "bot_level", bot_level)), 0, 2)


static func save() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("p", "diamonds", diamonds)
	cfg.set_value("p", "emote_pack", emote_pack)
	cfg.set_value("p", "player_name", player_name)
	cfg.set_value("p", "look_index", look_index)
	cfg.set_value("p", "sound", sound)
	cfg.set_value("p", "music", music)
	cfg.set_value("p", "vibrate", vibrate)
	cfg.set_value("p", "played", played)
	cfg.set_value("p", "wins", wins)
	cfg.set_value("p", "outfit", outfit)
	cfg.set_value("p", "trophies", trophies)
	cfg.set_value("p", "clan", clan)
	cfg.set_value("p", "stick_sens", stick_sens)
	cfg.set_value("p", "stick_size", stick_size)
	cfg.set_value("p", "stick_dead", stick_dead)
	cfg.set_value("p", "stick_float", stick_float)
	cfg.set_value("p", "owned", owned)
	cfg.set_value("p", "owned_looks", owned_looks)
	cfg.set_value("p", "medals", medals)
	cfg.set_value("p", "blocked", blocked)
	cfg.set_value("p", "lang", lang)
	cfg.set_value("p", "plus", plus)
	cfg.set_value("p", "txns", txns)
	cfg.set_value("p", "ad_parties", ad_parties)
	cfg.set_value("p", "free_day", free_day)
	cfg.set_value("p", "free_used", free_used)
	cfg.set_value("p", "bot_level", bot_level)
	return cfg.save(PATH) == OK


## Botun o anki zorluğa göre kullanacağı değer.
static func bot(easy: float, mid: float, hard: float) -> float:
	return [easy, mid, hard][play_level]


static func add_diamonds(n: int) -> void:
	diamonds += n
	save()


## Madalyayı kaydeder (daha iyisi varsa korunur). Yeni rekorsa true.
static func record_medal(game_id: String, tier: int) -> bool:
	if tier < 0 or game_id == "":
		return false
	var best: int = medals.get(game_id, 3)
	if tier < best:
		medals[game_id] = tier
		save()
		return true
	return false


static func best_medal(game_id: String) -> int:
	return medals.get(game_id, -1)


static func record_game(won: bool) -> void:
	played += 1
	if won:
		wins += 1
	save()


## Piksel emote paketini oyun içi elmasla al. Başarılıysa true.
static func buy_emote_pack() -> bool:
	if emote_pack or diamonds < EMOTE_PACK_PRICE:
		return false
	diamonds -= EMOTE_PACK_PRICE
	emote_pack = true
	save()
	return true


static func owns(id: String) -> bool:
	return owned.has(id)


static func buy_item(id: String) -> bool:
	var it := Shop.item(id)
	if it.is_empty() or owned.has(id) or diamonds < int(it.price):
		return false
	diamonds -= int(it.price)
	owned.append(id)
	outfit[it.slot] = id
	save()
	return true


## Kuşan / çıkar (aynı ürün kuşanılıysa çıkarır).
static func toggle_equip(id: String) -> void:
	var it := Shop.item(id)
	if it.is_empty() or not owned.has(id):
		return
	if outfit.get(it.slot, "") == id:
		outfit.erase(it.slot)
	else:
		outfit[it.slot] = id
	save()


static func look_unlocked(i: int) -> bool:
	var l: Dictionary = Plush.LOOKS[i]
	return not l.get("locked", false) or owned_looks.has(l.name)


static func buy_look(i: int) -> bool:
	if look_unlocked(i) or diamonds < Shop.LOOK_PRICE:
		return false
	diamonds -= Shop.LOOK_PRICE
	owned_looks.append(Plush.LOOKS[i].name)
	save()
	return true


## Parti sonucu: sıraya göre kupa. Değişimi döndürür.
static func add_party_place(place: int) -> int:
	var g: int = Rank.GAIN[clampi(place - 1, 0, 2)]
	var before := trophies
	trophies = maxi(0, trophies + g)
	save()
	return trophies - before
