class_name Profile
extends RefCounted
## Oyuncu verisi: elmas ve satın alınan emote paketi. user:// altında saklanır.

const PATH := "user://profile.cfg"
const EMOTE_PACK_PRICE := 200

static var diamonds := 265
static var emote_pack := false
static var player_name := "emuci"
static var _loaded := false


static func load_data() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		diamonds = cfg.get_value("p", "diamonds", diamonds)
		emote_pack = cfg.get_value("p", "emote_pack", emote_pack)


static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("p", "diamonds", diamonds)
	cfg.set_value("p", "emote_pack", emote_pack)
	cfg.save(PATH)


static func add_diamonds(n: int) -> void:
	diamonds += n
	save()


## Piksel emote paketini satın al. Başarılıysa true.
static func buy_emote_pack() -> bool:
	if emote_pack or diamonds < EMOTE_PACK_PRICE:
		return false
	diamonds -= EMOTE_PACK_PRICE
	emote_pack = true
	save()
	return true
