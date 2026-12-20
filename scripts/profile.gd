class_name Profile
extends RefCounted
## Oyuncu verisi ve ayarlar: elmas, emote paketi, istatistik, ses/titreşim,
## seçili karakter. Cihazda (user://) saklanır. Online açıkken yalnızca oyuncu adı,
## karakter ve kupa sunucuya gider (bkz. Online.sync_profile).

const PATH := "user://profile.cfg"
const EMOTE_PACK_PRICE := 200
const HEARTS_FREE := 5
const HEARTS_PLUS := 8      ## Plus üyesinin can sınırı
const PLUS_DAILY := 50      ## Plus üyesine her gün verilen elmas
const HEART_SECS := 900.0   ## bir canın dolma süresi (15 dk)
const HEARTS_PRICE := 50    ## bütün canları elmasla doldurma
const DAILY_EARN_CAP := 250 ## oynayarak günde kazanılabilecek tekrar elması (ilk madalyalar hariç)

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
static var hearts := HEARTS_FREE   ## can: her oyun, parti ya da oda maçı 1 can harcar
static var hearts_at := 0.0       ## sıradaki canın dolmaya başladığı an (unix sn)
static var _heart_due := false    ## bu oyun için can alındı, madalya gelirse geri verilir
static var earned_today := 0      ## bugün oynayarak kazanılan (sınıra sayılan) elmas
static var earned_day := ""       ## earned_today'in ait olduğu gün (YYYY-MM-DD)
static var lang := ""             ## "" = cihaz dili, yoksa "tr" / "en" / "es"
static var plus := false          ## EmuLabs Plus üyesi mi (App Store'dan doğrulanır, bkz. Iap)
static var txns: Array = []       ## teslim edilen elmas satın alma işlemleri
static var ad_parties := 0        ## biten parti sayısı (ilk partide geçiş reklamı yok)
static var free_day := ""         ## mağazadaki bedava elmasın son günü
static var free_used := 0
static var heart_day := ""        ## reklamla can kazanılan son gün
static var plus_day := ""         ## Plus elmasının alındığı son gün
static var heart_used := 0         ## o gün reklamla kazanılan can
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
	heart_used = cfg.get_value("p", "heart_used", heart_used)
	heart_day = cfg.get_value("p", "heart_day", heart_day)
	plus_day = str(cfg.get_value("p", "plus_day", plus_day))
	lang = cfg.get_value("p", "lang", lang)
	hearts = clampi(int(cfg.get_value("p", "hearts", hearts)), 0, HEARTS_PLUS)
	hearts_at = float(cfg.get_value("p", "hearts_at", hearts_at))
	bot_level = clampi(int(cfg.get_value("p", "bot_level", bot_level)), 0, 2)
	earned_today = int(cfg.get_value("p", "earned_today", earned_today))
	earned_day = str(cfg.get_value("p", "earned_day", earned_day))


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
	cfg.set_value("p", "heart_used", heart_used)
	cfg.set_value("p", "heart_day", heart_day)
	cfg.set_value("p", "plus_day", plus_day)
	cfg.set_value("p", "bot_level", bot_level)
	cfg.set_value("p", "hearts", hearts)
	cfg.set_value("p", "earned_today", earned_today)
	cfg.set_value("p", "earned_day", earned_day)
	cfg.set_value("p", "hearts_at", hearts_at)
	return cfg.save(PATH) == OK


static func heart_cap() -> int:
	return HEARTS_PLUS if plus else HEARTS_FREE


## Üyelik açıldı ya da bitti. Bitince Plus'a özel parçalar çıkarılır.
static func set_plus(on: bool) -> void:
	plus = on
	if on:
		hearts = maxi(hearts, HEARTS_PLUS)   # hoş geldin: canlar dolu başlar
	else:
		hearts = mini(hearts, HEARTS_FREE)
		for slot in outfit.keys():
			if Shop.item(outfit[slot]).get("plus", false):
				outfit.erase(slot)
	save()


## Plus üyesinin günlük elması; bugün verildiyse ya da üye değilse 0.
static func claim_plus(day := Time.get_date_string_from_system()) -> int:
	if not plus or plus_day == day:
		return 0
	plus_day = day
	add_diamonds(PLUS_DAILY)
	return PLUS_DAILY


## Odadakilere yollanan görünüş: kıyafet ve altın ad için Plus işareti.
static func shown_outfit() -> Dictionary:
	var o := outfit.duplicate()
	if plus:
		o["plus"] = true
	return o


## Geçen süreye göre canları doldurur. Sıradaki cana kalan saniyeyi döndürür (doluysa 0).
static func tick_hearts(now := Time.get_unix_time_from_system()) -> float:
	if hearts >= heart_cap():
		return 0.0
	if now < hearts_at:
		hearts_at = now   # cihaz saati geri alınmış
	var gained := int((now - hearts_at) / HEART_SECS)
	if gained > 0:
		hearts = mini(heart_cap(), hearts + gained)
		hearts_at += gained * HEART_SECS
		save()
	return 0.0 if hearts >= heart_cap() else HEART_SECS - (now - hearts_at)


## Oyun başlarken 1 can alır. Can yoksa false.
static func spend_heart(now := Time.get_unix_time_from_system()) -> bool:
	tick_hearts(now)
	_heart_due = false
	if hearts <= 0:
		return false
	if hearts == heart_cap():
		hearts_at = now
	hearts -= 1
	_heart_due = true
	save()
	return true


static func has_heart() -> bool:
	tick_hearts()
	return hearts > 0


## Süren oyun için can harcandı mı (yarıda çıkınca geri gelmez)?
static func heart_at_stake() -> bool:
	return _heart_due


## Oyun bitti: madalya geldiyse can geri verilir. Oyuncuya gösterilecek kısa yazıyı döndürür.
static func settle_heart(keep: bool) -> String:
	if not _heart_due:
		return ""
	_heart_due = false
	if not keep:
		return "1 can gitti"
	hearts = mini(heart_cap(), hearts + 1)
	save()
	return "Canın sende kaldı"


static func refill_hearts() -> bool:
	if hearts >= heart_cap() or diamonds < HEARTS_PRICE:
		return false
	diamonds -= HEARTS_PRICE
	hearts = heart_cap()
	save()
	return true


## Botun o anki zorluğa göre kullanacağı değer.
static func bot(easy: float, mid: float, hard: float) -> float:
	return [easy, mid, hard][play_level]


static func add_diamonds(n: int) -> void:
	diamonds += n
	save()


## Oynayarak kazanılan elmas: günlük sınıra (DAILY_EARN_CAP) sayılır. Verilen miktarı döndürür.
static func earn_diamonds(n: int, day := Time.get_date_string_from_system()) -> int:
	if earned_day != day:
		earned_day = day
		earned_today = 0
	var give := clampi(n, 0, maxi(0, DAILY_EARN_CAP - earned_today))
	earned_today += give
	diamonds += give
	save()
	return give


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
	return owned.has(id) or (plus and Shop.item(id).get("plus", false))


static func buy_item(id: String) -> bool:
	var it := Shop.item(id)
	if it.is_empty() or it.get("plus", false) or owned.has(id) or diamonds < int(it.price):
		return false
	diamonds -= int(it.price)
	owned.append(id)
	outfit[it.slot] = id
	save()
	return true


## Kuşan / çıkar (aynı ürün kuşanılıysa çıkarır).
static func toggle_equip(id: String) -> void:
	var it := Shop.item(id)
	if it.is_empty() or not owns(id):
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
