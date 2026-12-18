class_name Profile
extends RefCounted
## Oyuncu verisi ve ayarlar: elmas, emote paketi, istatistik, ses/titreşim,
## seçili karakter. Yalnızca cihazda (user://) saklanır, hiçbir yere gönderilmez.

const PATH := "user://profile.cfg"
const EMOTE_PACK_PRICE := 200

static var diamonds := 265
static var emote_pack := false
static var player_name := "Emuci"
static var look_index := 0
static var sound := true
static var vibrate := true
static var played := 0
static var wins := 0
static var outfit := {}          ## slot -> ürün id
static var owned: Array = []       ## alınan ürünler
static var owned_looks: Array = [] ## satın alınan karakter adları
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
	vibrate = cfg.get_value("p", "vibrate", vibrate)
	played = cfg.get_value("p", "played", played)
	wins = cfg.get_value("p", "wins", wins)
	outfit = cfg.get_value("p", "outfit", outfit)
	owned = cfg.get_value("p", "owned", owned)
	owned_looks = cfg.get_value("p", "owned_looks", owned_looks)


static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("p", "diamonds", diamonds)
	cfg.set_value("p", "emote_pack", emote_pack)
	cfg.set_value("p", "player_name", player_name)
	cfg.set_value("p", "look_index", look_index)
	cfg.set_value("p", "sound", sound)
	cfg.set_value("p", "vibrate", vibrate)
	cfg.set_value("p", "played", played)
	cfg.set_value("p", "wins", wins)
	cfg.set_value("p", "outfit", outfit)
	cfg.set_value("p", "owned", owned)
	cfg.set_value("p", "owned_looks", owned_looks)
	cfg.save(PATH)


static func add_diamonds(n: int) -> void:
	diamonds += n
	save()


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
