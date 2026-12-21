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
const PASS_SECS := 1800.0    ## reklamla açılan Plus süresi (günde 1 kez)
const TRIAL_SECS := 86400.0  ## reklamla denenen parçanın süresi
const DAILY_EARN_CAP := 190 ## günlük görevlerin 60'ıyla toplam 250; oynayarak günde kazanılabilecek tekrar elması (ilk madalyalar hariç)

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
static var quest_day := ""        ## günlük görevlerin günü (bkz. Quests)
static var quest_n := {}          ## görev -> bugün kaç kez yapıldı
static var quest_seen: Array = []  ## bugün oynanan oyunlar
static var quest_got: Array = []   ## bugün ödülü alınan görevler
static var best_trophies := 0      ## en yüksek kupa: lig ödülü, sonra kupa düşse de alınabilir
static var week_no := 0            ## week_cups'ın haftası
static var week_cups := 0          ## bu hafta kazanılan kupa (Game Center haftalık tablosu)
static var league_got: Array = []  ## ödülü alınan ligler (Rank.TIERS sırası)
static var lang := ""             ## "" = cihaz dili, yoksa "tr" / "en" / "es"
static var plus := false          ## Plus ayrıcalıkları açık mı (üyelik ya da reklamla 30 dakika)
static var member := false        ## EmuLabs Plus abonesi mi (App Store'dan doğrulanır, bkz. Iap)
static var sub_off := false       ## deneme build'inde abonelik yok sayılıyor (bkz. Iap.ignoring; yayında etkisiz)
static var pass_until := 0.0      ## reklamla açılan 30 dakikalık Plus'ın bitişi (unix sn)
static var pass_day := ""         ## 30 dakikalık Plus'ın alındığı son gün
static var pass_over := false      ## 30 dakikalık Plus az önce bitti, ana sayfada devam teklifi çıkacak (kaydedilmez)
static var upsell_day := ""       ## geçiş reklamından sonraki Plus teklifinin son günü
static var review_at := 0.0       ## App Store puanının son sorulduğu an (unix sn)
static var notify := false        ## canlar dolunca bildirim (oyuncu istedi ve izin verdi)
static var trials := {}           ## reklamla 24 saat açılan parça -> bitiş (unix sn)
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
	quest_day = str(cfg.get_value("p", "quest_day", quest_day))
	quest_n = cfg.get_value("p", "quest_n", quest_n)
	quest_seen = cfg.get_value("p", "quest_seen", quest_seen)
	quest_got = cfg.get_value("p", "quest_got", quest_got)
	best_trophies = maxi(trophies, int(cfg.get_value("p", "best_trophies", 0)))
	league_got = cfg.get_value("p", "league_got", league_got)
	week_no = int(cfg.get_value("p", "week_no", week_no))
	week_cups = int(cfg.get_value("p", "week_cups", week_cups))
	stick_sens = cfg.get_value("p", "stick_sens", stick_sens)
	stick_size = cfg.get_value("p", "stick_size", stick_size)
	stick_dead = cfg.get_value("p", "stick_dead", stick_dead)
	stick_float = cfg.get_value("p", "stick_float", stick_float)
	owned = cfg.get_value("p", "owned", owned)
	owned_looks = cfg.get_value("p", "owned_looks", owned_looks)
	medals = cfg.get_value("p", "medals", medals)
	blocked = cfg.get_value("p", "blocked", blocked)
	member = cfg.get_value("p", "member", cfg.get_value("p", "plus", member))
	sub_off = cfg.get_value("p", "sub_off", sub_off)
	pass_until = float(cfg.get_value("p", "pass_until", pass_until))
	pass_day = str(cfg.get_value("p", "pass_day", pass_day))
	upsell_day = str(cfg.get_value("p", "upsell_day", upsell_day))
	review_at = float(cfg.get_value("p", "review_at", review_at))
	notify = cfg.get_value("p", "notify", notify)
	trials = cfg.get_value("p", "trials", trials)
	plus = member or pass_left() > 0.0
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
	cfg.set_value("p", "quest_day", quest_day)
	cfg.set_value("p", "quest_n", quest_n)
	cfg.set_value("p", "quest_seen", quest_seen)
	cfg.set_value("p", "quest_got", quest_got)
	cfg.set_value("p", "best_trophies", best_trophies)
	cfg.set_value("p", "league_got", league_got)
	cfg.set_value("p", "week_no", week_no)
	cfg.set_value("p", "week_cups", week_cups)
	cfg.set_value("p", "stick_sens", stick_sens)
	cfg.set_value("p", "stick_size", stick_size)
	cfg.set_value("p", "stick_dead", stick_dead)
	cfg.set_value("p", "stick_float", stick_float)
	cfg.set_value("p", "owned", owned)
	cfg.set_value("p", "owned_looks", owned_looks)
	cfg.set_value("p", "medals", medals)
	cfg.set_value("p", "blocked", blocked)
	cfg.set_value("p", "lang", lang)
	cfg.set_value("p", "member", member)
	cfg.set_value("p", "sub_off", sub_off)
	cfg.set_value("p", "pass_until", pass_until)
	cfg.set_value("p", "pass_day", pass_day)
	cfg.set_value("p", "upsell_day", upsell_day)
	cfg.set_value("p", "review_at", review_at)
	cfg.set_value("p", "notify", notify)
	cfg.set_value("p", "trials", trials)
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


## App Store üyelik durumu değişti.
static func set_member(on: bool) -> void:
	member = on
	set_plus(on or pass_left() > 0.0)


## 30 dakikalık Plus'tan kalan saniye.
static func pass_left(now := Time.get_unix_time_from_system()) -> float:
	var left := pass_until - now
	return left if left > 0.0 and left <= PASS_SECS else 0.0   # saat geri alınırsa uzamaz


static func pass_free(day := Time.get_date_string_from_system()) -> bool:
	return not plus and pass_day != day


## Reklam izlendi: 30 dakika Plus. Günlük 50 elmas buna dahil değildir (yalnız abonelere).
static func start_pass(now := Time.get_unix_time_from_system(), day := Time.get_date_string_from_system()) -> bool:
	if not pass_free(day):
		return false
	pass_day = day
	pass_until = now + PASS_SECS
	set_plus(true)
	return true


## Reklamla denenen parçadan kalan saniye. key: ürün kimliği ya da "look:<ad>".
static func trial_left(key: String, now := Time.get_unix_time_from_system()) -> float:
	var left: float = float(trials.get(key, 0.0)) - now
	return left if left > 0.0 and left <= TRIAL_SECS else 0.0


static func start_trial(key: String, now := Time.get_unix_time_from_system()) -> bool:
	if not key in Shop.TRY or trial_left(key, now) > 0.0:
		return false
	trials[key] = now + TRIAL_SECS
	save()
	return true


## Süresi dolan Plus ve denemeleri kapatır, üstünden çıkarır. Bir şey değiştiyse true.
static func tick_passes(now := Time.get_unix_time_from_system()) -> bool:
	var changed := false
	for key in trials.keys():
		if trial_left(key, now) <= 0.0:
			trials.erase(key)
			changed = true
	if not member and pass_until > 0.0 and pass_left(now) <= 0.0:   # oyun kapalıyken bittiyse de
		pass_until = 0.0
		pass_over = true
		set_plus(false)
		changed = true
	if changed:
		_drop_locked()
		save()
	return changed


## Artık oyuncunun olmayan parçaları çıkarır, karakteri değiştirir.
static func _drop_locked() -> void:
	for slot in outfit.keys():
		if not owns(outfit[slot]):
			outfit.erase(slot)
	if not look_unlocked(look_index):
		look_index = 0


## Cihazdaki her şeyi siler. Kalanlar: abonelik durumu ve teslim edilmiş işlemler (Apple'a bağlı), dil ve günlük haklar.
static func wipe() -> void:
	diamonds = 265
	emote_pack = false
	player_name = "Emuci"
	look_index = 0
	played = 0
	wins = 0
	outfit = {}
	owned = []
	owned_looks = []
	trials = {}
	trophies = 0
	best_trophies = 0
	league_got = []
	week_cups = 0
	clan = {}
	medals = {}
	blocked = []
	sound = true
	music = true
	vibrate = true
	stick_sens = 1.0
	stick_size = 1.0
	stick_dead = 0.12
	stick_float = false
	bot_level = 1
	ad_parties = 0
	notify = false
	hearts = mini(hearts, heart_cap())
	save()


## Plus açıldı ya da bitti. Bitince Plus'a özel parçalar çıkarılır.
static func set_plus(on: bool) -> void:
	plus = on
	if on:
		hearts = maxi(hearts, HEARTS_PLUS)   # hoş geldin: canlar dolu başlar
	else:
		hearts = mini(hearts, HEARTS_FREE)
		_drop_locked()
	save()


## Plus üyesinin günlük elması; bugün verildiyse ya da üye değilse 0.
static func claim_plus(day := Time.get_date_string_from_system()) -> int:
	if not member or plus_day == day:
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


## Bütün canların dolmasına kalan saniye (doluysa 0).
static func hearts_full_in(now := Time.get_unix_time_from_system()) -> float:
	var next := tick_hearts(now)
	return next + HEART_SECS * maxi(0, heart_cap() - hearts - 1) if next > 0.0 else 0.0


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
	return owned.has(id) or (plus and Shop.item(id).get("plus", false)) or trial_left(id) > 0.0


static func buy_item(id: String) -> bool:
	var it := Shop.item(id)
	if it.is_empty() or it.get("plus", false) or it.has("league") or owned.has(id) or diamonds < int(it.price):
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
	return not l.get("locked", false) or owned_looks.has(l.name) or (plus and l.get("plus", false)) or trial_left("look:" + l.name) > 0.0


static func buy_look(i: int) -> bool:
	var l: Dictionary = Plush.LOOKS[i]
	if not l.get("locked", false) or l.get("plus", false) or owned_looks.has(l.name) or diamonds < Shop.LOOK_PRICE:
		return false
	diamonds -= Shop.LOOK_PRICE
	owned_looks.append(Plush.LOOKS[i].name)
	save()
	return true


## Parti sonucu: sıraya göre kupa. Değişimi döndürür.
static func add_party_place(place: int, now := Time.get_unix_time_from_system()) -> int:
	var g: int = Rank.GAIN[clampi(place - 1, 0, 2)]
	var before := trophies
	trophies = maxi(0, trophies + g)
	best_trophies = maxi(best_trophies, trophies)
	if week_no != week_of(now):
		week_no = week_of(now)
		week_cups = 0
	week_cups += maxi(0, trophies - before)
	save()
	Native.gc_scores()
	return trophies - before


## Hafta numarası; pazartesi 00:00 UTC'de değişir (sunucudaki _week ile aynı an).
static func week_of(unix: float) -> int:
	return int((unix + 3.0 * 86400.0) / 604800.0)


## Lig ödülü alınabilir mi? Her lig bir kez.
static func league_ready(i: int) -> bool:
	return i > 0 and best_trophies >= int(Rank.TIERS[i].min) and not league_got.has(i)


static func claim_league(i: int) -> bool:
	if not league_ready(i):
		return false
	league_got.append(i)
	var t: Dictionary = Rank.TIERS[i]
	if t.has("item") and not owned.has(t.item):
		owned.append(t.item)
	diamonds += int(t.get("gems", 0))
	save()
	return true
