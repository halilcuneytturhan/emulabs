class_name Ads
extends Node
## Google AdMob: ödüllü + geçiş reklamı. Yalnız iOS'ta ve ads_config.cfg varsa çalışır
## (dosyayı Codemagic yazar, repoda yok). Plus üyesine reklam gösterilmez.
##   Ads.boot(host)              açılıştan sonra bir kez: izin pencereleri (GDPR, ATT) + hazırlık
##   Ads.between(then)           araya geçiş reklamı koyar, bitince then çağrılır
##   Ads.reward(then)            ödüllü reklam; then(kazandı: bool)
##   Ads.reward_ready()          ödül düğmesi gösterilsin mi

const GAP_SECS := 180.0          ## iki tam ekran reklam arası en az süre
const SINGLES_PER_AD := 3        ## tek oyunlarda kaç oyunda bir
const FREE_GEMS := 20            ## reklam izleyince verilen elmas (günde 8 = 160; en küçük paket 500)
const FREE_PER_DAY := 8
const SHOW_TIMEOUT := 4.0        ## reklam bu sürede açılmazsa oyun beklemez

static var inst: Ads
static var _singles := 0
static var _last_full := -INF

var _reward_id := ""
var _inter_id := ""
var _ready_to_load := false
var _rewarded: RewardedAd
var _inter: InterstitialAd
var _loading := {}
var _fails := {"reward": 0, "inter": 0}
var _busy := false


static func boot(host: Node) -> void:
	if inst or OS.get_name() != "iOS" or not Engine.has_singleton("PoingGodotAdMob"):
		return
	var cfg := ConfigFile.new()
	if cfg.load("res://ads_config.cfg") != OK:
		return
	inst = Ads.new()
	inst.name = "Ads"
	inst.process_mode = Node.PROCESS_MODE_ALWAYS
	inst._reward_id = String(cfg.get_value("ads", "rewarded", ""))
	inst._inter_id = String(cfg.get_value("ads", "interstitial", ""))
	host.add_child(inst)
	inst._consent()


# --- Kurallar (reklam eklentisi olmadan da test edilir) ---------------------

static func now() -> float:
	return Time.get_ticks_msec() / 1000.0


## Geçiş reklamı şu an gösterilebilir mi?
static func may_interrupt() -> bool:
	return not Profile.plus and now() - _last_full >= GAP_SECS


## Parti bitti: ilk partide reklam yok.
static func party_done() -> bool:
	Profile.ad_parties += 1
	Profile.save()
	return Profile.ad_parties > 1 and may_interrupt()


static func single_started() -> void:
	_singles += 1


## Tek oyundan çıkış: her SINGLES_PER_AD oyunda bir.
static func single_done() -> bool:
	if _singles < SINGLES_PER_AD or not may_interrupt():
		return false
	_singles = 0
	return true


const OFFER_EVERY := 5     ## ana sayfaya kaç oyun dönüşünde bir "reklam izle, elmas kazan" teklifi
static var _since_offer := 0


static func game_left() -> void:
	_since_offer += 1


## Teklif penceresi şimdi çıksın mı? Az önce tam ekran reklam görene çıkmaz; hakkı bitene de.
static func offer_due() -> bool:
	if _since_offer < OFFER_EVERY or Profile.plus or free_left() <= 0 or not reward_ready() or now() - _last_full < 60.0:
		return false
	_since_offer = 0
	return true


static func _today() -> String:
	return Time.get_date_string_from_system()


static func free_left() -> int:
	return FREE_PER_DAY if Profile.free_day != _today() else maxi(0, FREE_PER_DAY - Profile.free_used)


## Mağazadaki bedava elmas. Hakkı bittiyse false.
static func take_free() -> bool:
	if free_left() <= 0:
		return false
	if Profile.free_day != _today():
		Profile.free_day = _today()
		Profile.free_used = 0
	Profile.free_used += 1
	Profile.add_diamonds(FREE_GEMS)
	return true


const HEARTS_PER_DAY := 5   ## can için günde kaç reklam izlenebilir
const HEARTS_PER_AD := 2    ## bir reklamın verdiği can


static func hearts_left() -> int:
	return HEARTS_PER_DAY if Profile.heart_day != _today() else maxi(0, HEARTS_PER_DAY - Profile.heart_used)


## Şimdi reklam izlense kaç can gelir (sınırı aşmaz: 4/5 iken 1).
static func heart_gain() -> int:
	return clampi(Profile.heart_cap() - Profile.hearts, 0, HEARTS_PER_AD)


## Reklam karşılığı can. Verilen sayıyı döndürür; hakkı bittiyse ya da can doluysa 0.
static func take_hearts() -> int:
	Profile.tick_hearts()
	var n := heart_gain()
	if hearts_left() <= 0 or n <= 0:
		return 0
	if Profile.heart_day != _today():
		Profile.heart_day = _today()
		Profile.heart_used = 0
	Profile.heart_used += 1
	Profile.hearts += n
	Profile.save()
	return n


# --- Gösterim ---------------------------------------------------------------

static func reward_ready() -> bool:
	return Profile.plus or (inst != null and inst._rewarded != null and not inst._busy)


## Plus üyesi ödülü reklamsız alır.
static func reward(then: Callable) -> void:
	if Profile.plus:
		then.call(true)
	elif not reward_ready():
		then.call(false)
	else:
		inst._show_reward(then)


## Geçiş reklamı hazırsa gösterir; değilse oyunu hiç bekletmez.
static func between(then: Callable) -> void:
	if inst == null or inst._inter == null or inst._busy or Profile.plus:
		then.call()
	else:
		inst._show_inter(then)


func _show_inter(then: Callable) -> void:
	var ad := _inter
	_inter = null
	_present(ad, func(): ad.show(), func(_shown: bool):
		_load_inter()
		then.call())


func _show_reward(then: Callable) -> void:
	var ad := _rewarded
	_rewarded = null
	var earned := [false]
	var l := OnUserEarnedRewardListener.new()
	l.on_user_earned_reward = func(_item): earned[0] = true
	_present(ad, func(): ad.show(l), func(_shown: bool):
		# Ödül haberi, reklamın kapanma haberinden bir an sonra gelebilir
		await get_tree().create_timer(0.3).timeout
		_load_reward()
		then.call(earned[0]))


## Ortak akış: ses kısılır, reklam kapanınca ya da hiç açılmazsa bir kez done çağrılır.
func _present(ad: Object, show: Callable, done: Callable) -> void:
	_busy = true
	AudioServer.set_bus_mute(0, true)
	var state := {"shown": false, "over": false}
	var finish := func():
		if state.over:
			return
		state.over = true
		AudioServer.set_bus_mute(0, false)
		if state.shown:
			_last_full = now()
		_busy = false
		ad.destroy()
		done.call(state.shown)
	var cb: FullScreenContentCallback = ad.full_screen_content_callback
	cb.on_ad_showed_full_screen_content = func(): state.shown = true
	cb.on_ad_dismissed_full_screen_content = func(): finish.call()
	cb.on_ad_failed_to_show_full_screen_content = func(_e): finish.call()
	show.call()
	await get_tree().create_timer(SHOW_TIMEOUT).timeout
	if not state.shown:
		finish.call()


# --- İzin ve yükleme --------------------------------------------------------

## Google UMP: AB/UK izni ve iOS takip izni (ATT) AdMob panelindeki mesajlarla sorulur.
func _consent() -> void:
	var info := UserMessagingPlatform.consent_information
	info.update(ConsentRequestParameters.new(), func():
		if info.get_is_consent_form_available() and info.get_consent_status() == ConsentInformation.ConsentStatus.REQUIRED:
			UserMessagingPlatform.load_consent_form(
				func(form: ConsentForm): form.show(func(_e): _start()),
				func(_e): _start())
		else:
			_start(),
		func(_e): _start())


## Yalnız izin alınmışsa ya da gerekmiyorsa reklam istenir.
func _start() -> void:
	var st := UserMessagingPlatform.consent_information.get_consent_status()
	if _ready_to_load or not st in [ConsentInformation.ConsentStatus.OBTAINED, ConsentInformation.ConsentStatus.NOT_REQUIRED]:
		return
	_ready_to_load = true
	var rc := RequestConfiguration.new()
	rc.max_ad_content_rating = RequestConfiguration.MAX_AD_CONTENT_RATING_PG   # oyun 9+
	MobileAds.set_request_configuration(rc)
	MobileAds.set_ios_app_pause_on_background(true)
	var l := OnInitializationCompleteListener.new()
	l.on_initialization_complete = func(_s):
		_load_reward()
		_load_inter()
	MobileAds.initialize(l)


## Avrupa'da izni sonradan değiştirme düğmesi gerekli mi?
static func has_privacy_options() -> bool:
	return inst != null and UserMessagingPlatform.consent_information.get_privacy_options_requirement_status() \
		== ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED


static func open_privacy_options() -> void:
	UserMessagingPlatform.show_privacy_options_form(func(_e): inst._start())


func _load_reward() -> void:
	if _rewarded or _loading.get("reward", false) or Profile.plus:
		return
	_loading["reward"] = true
	var cb := RewardedAdLoadCallback.new()
	cb.on_ad_loaded = func(ad: RewardedAd):
		_rewarded = ad
		_loaded("reward")
	cb.on_ad_failed_to_load = func(_e): _retry("reward", _load_reward)
	RewardedAdLoader.new().load(_reward_id, AdRequest.new(), cb)


func _load_inter() -> void:
	if _inter or _loading.get("inter", false) or Profile.plus:
		return
	_loading["inter"] = true
	var cb := InterstitialAdLoadCallback.new()
	cb.on_ad_loaded = func(ad: InterstitialAd):
		_inter = ad
		_loaded("inter")
	cb.on_ad_failed_to_load = func(_e): _retry("inter", _load_inter)
	InterstitialAdLoader.new().load(_inter_id, AdRequest.new(), cb)


func _loaded(kind: String) -> void:
	_loading[kind] = false
	_fails[kind] = 0


## Yüklenemeyince 15, 30, 60 ... en çok 240 sn sonra yeniden dener.
func _retry(kind: String, again: Callable) -> void:
	_fails[kind] += 1
	await get_tree().create_timer(minf(15.0 * pow(2.0, _fails[kind] - 1), 240.0)).timeout
	_loading[kind] = false
	again.call()


## Üyelik biterse reklamlar yeniden hazırlanır.
static func refresh() -> void:
	if inst and inst._ready_to_load and not Profile.plus:
		inst._load_reward()
		inst._load_inter()
