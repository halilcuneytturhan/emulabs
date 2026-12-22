class_name Iap
extends Node
## App Store satın alma: EmuLabs Plus (haftalık / aylık / yıllık, reklamsız) ve elmas paketleri.
## Fiyatlar App Store'dan okunur, kodda fiyat yoktur. Eklenti: hrk4649/godot_ios_plugin_iap (StoreKit 2).
## Satın alınan önce kaydedilir, sonra Apple'a "teslim edildi" denir; arada uygulama kapanırsa
## işlem bir sonraki açılışta yeniden gelir ve Profile.txns sayesinde iki kez verilmez.

signal changed                     ## ürünler, üyelik ya da elmas değişti
signal notice(text: String)        ## oyuncuya gösterilecek kısa yazı
signal bought(what: String)        ## ödeme bitti: ortada "Başarıyla satın alındı" kartı çıkar

const PLUS := ["emulabs_plus_weekly", "emulabs_plus_monthly", "emulabs_plus_yearly"]
const GEMS := {
	"emulabs_gems_500": 500,
	"emulabs_gems_1200": 1200,
	"emulabs_gems_3000": 3000,
	"emulabs_gems_7000": 7000,
}
const MANAGE_URL := "https://apps.apple.com/account/subscriptions"

static var inst: Iap

var prices := {}                   ## ürün kimliği -> "₺49,99"
var amounts := {}                  ## ürün kimliği -> 49.99 (indirim hesabı için)
var busy := false
var _sk: Object
var _restoring := false
var _has_plus := false             ## Apple'ın son cevabı: abonelik var mı
var _buying_plus := false          ## ödeme penceresi bir üyelik için açık
var _plus_paid := false            ## üyelik az önce bu ekrandan alındı


static func boot(host: Node) -> void:
	if inst:
		return
	inst = Iap.new()
	inst.name = "Iap"
	inst.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(inst)
	inst.start_free()
	if Engine.has_singleton("IOSInAppPurchase"):
		inst.connect_store(Engine.get_singleton("IOSInAppPurchase"))


## Bu cihazda satın alma var mı?
static func available() -> bool:
	return inst != null and inst._sk != null


## Kartta yazan fiyat: App Store'dan gelen; gelmediyse "...", satış olmayan cihazda "App Store".
static func price(id: String) -> String:
	return inst.prices.get(id, "...") if available() else "App Store"


## Yıllık üyelik, 12 kez aylık almaktan yüzde kaç ucuz? Fiyat bilinmiyorsa 0.
static func yearly_saving() -> int:
	return _pct(1.0 - _amount(PLUS[2]) / (12.0 * _amount(PLUS[1]))) if _amount(PLUS[1]) > 0.0 and _amount(PLUS[2]) > 0.0 else 0


## Paket, en küçük pakete göre aynı paraya yüzde kaç fazla elmas verir?
static func gem_bonus(id: String) -> int:
	var small: String = GEMS.keys()[0]
	if _amount(id) <= 0.0 or _amount(small) <= 0.0:
		return 0
	return _pct((GEMS[id] / _amount(id)) / (GEMS[small] / _amount(small)) - 1.0)


static func _amount(id: String) -> float:
	return inst.amounts.get(id, 0.0) if inst else 0.0


static func _pct(x: float) -> int:
	return maxi(0, roundi(x * 100.0))


## Eksik elması kapatan en küçük paket; hiçbiri yetmezse en büyüğü. Satış yoksa boş.
static func pack_for(need: int) -> String:
	var best := ""
	for id in GEMS:
		if available() and inst.prices.has(id):
			best = id
			if GEMS[id] >= need:
				break
	return best


## Üyelik şu an teklif edilebilir mi?
static func can_offer_plus() -> bool:
	return available() and not Profile.member and inst.prices.has(PLUS[1])


## Deneme build'i mi? Codemagic'te ADMOB_TEST=1 ise ads_config.cfg içinde Google'ın test kimliği vardır;
## yayın build'i bu kimlikle derlenmez, yani App Store sürümünde hep false.
static func test_build(path := "res://ads_config.cfg") -> bool:
	var cfg := ConfigFile.new()
	return cfg.load(path) == OK and String(cfg.get_value("ads", "rewarded", "")).begins_with("ca-app-pub-3940256099942544/")


static var testing := test_build()


## Deneme build'inde abonelik yok sayılıyor mu? (TestFlight aboneliği iptal edilemiyor; ücretsiz hali denemek için)
static func ignoring() -> bool:
	return testing and Profile.sub_off


## Deneme build'i her açılışta Plus'sız başlar; "abone ol" ya da "geri yükle" üyeliği açar.
func start_free() -> void:
	if testing:
		Profile.sub_off = true
		Profile.set_member(false)


func ignore_plus(on: bool) -> void:
	Profile.sub_off = on
	Profile.set_member(_has_plus and not ignoring())   # kaydeder
	Ads.refresh()
	changed.emit()
	refresh()


func connect_store(store: Object) -> void:
	_sk = store
	# Cevaplar arka plan iş parçacığından gelir: ertelenmiş bağlantı şart
	_sk.connect("response", _on_response, CONNECT_DEFERRED)
	_sk.request("setAutoFinish", {"autoFinish": false})
	_sk.request("startUpdateTask", {})
	_sk.request("proceedUnfinishedTransactions", {})
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and _sk:
		refresh()


## Fiyatları (yoksa) ve üyelik durumunu yeniden sorar.
func refresh() -> void:
	if _sk == null:
		return
	if prices.is_empty():
		_sk.request("products", {"productIDs": PLUS + GEMS.keys()})
	_sk.request("transactionCurrentEntitlements", {})


func buy(id: String) -> void:
	if _sk == null or busy or not prices.has(id):
		return
	busy = true
	_buying_plus = id in PLUS
	changed.emit()
	if _sk.request("purchase", {"productID": id}) != 0:
		_fail("Satın alma yapılamadı. Biraz sonra tekrar dene.")


func restore() -> void:
	if _sk == null or busy:
		return
	busy = true
	_restoring = true
	Profile.sub_off = false
	changed.emit()
	_sk.request("appStoreSync", {})


func _fail(text: String) -> void:
	busy = false
	_buying_plus = false
	_restoring = false
	if text != "":
		notice.emit(text)
	changed.emit()


func _on_response(what: String, data: Dictionary) -> void:
	var ok: bool = data.get("result", "") == "success"
	match what:
		"products":
			if ok:
				for p in data.get("products", []):
					prices[String(p.id)] = String(p.displayPrice)
					amounts[String(p.id)] = String(p.get("price", "0")).to_float()
				changed.emit()
		"purchase":
			_on_purchase(String(data.get("result", "")), data)
		"appStoreSync":
			if ok:
				_sk.request("transactionCurrentEntitlements", {})
			else:
				_fail("Geri yükleme yapılamadı.")
		"transactionCurrentEntitlements":
			if ok:
				_on_entitlements(data.get("transactions", []))


func _on_purchase(result: String, data: Dictionary) -> void:
	match result:
		"success":
			_deliver(String(data.get("productID", "")), String(data.get("transactionID", "")), maxi(1, int(data.get("purchasedQuantity", 1))))
			_fail("")
		"revoked":
			_sk.request("finishTransaction", {"transactionID": String(data.get("transactionID", ""))})
			_sk.request("transactionCurrentEntitlements", {})
		"userCancelled":
			_fail("")
		"pending":
			_fail("Satın alma onay bekliyor. Onaylanınca hesabına eklenir.")
		_:
			_fail("Satın alma yapılamadı. Biraz sonra tekrar dene.")


func _deliver(id: String, txn: String, count: int) -> void:
	if not Profile.txns.has(txn):
		if GEMS.has(id):
			Profile.txns.append(txn)
			if Profile.txns.size() > 300:
				Profile.txns.pop_front()
			Profile.diamonds += int(GEMS[id]) * count
			if not Profile.save():
				# Kaydedilemedi: Apple'a "teslim edildi" deme, sonraki açılışta yeniden gelsin
				Profile.txns.erase(txn)
				Profile.diamonds -= int(GEMS[id]) * count
				return
			bought.emit(Tr.t("+%d elmas hesabına eklendi!") % (int(GEMS[id]) * count))
		elif id in PLUS:
			if _buying_plus:   # bilerek satın aldı; arkadan gelen yenileme kart çıkarmaz, yok saymayı bozmaz
				_plus_paid = true
				Profile.sub_off = false
			_sk.request("transactionCurrentEntitlements", {})
	_sk.request("finishTransaction", {"transactionID": txn})


## Geçerli üyelikler (süresi dolanlar listede gelmez; "error" = Apple doğrulamadı).
func _on_entitlements(list: Array) -> void:
	_has_plus = list.any(func(t): return String(t.get("productID", "")) in PLUS and not t.has("error") and not t.has("revocationDate"))
	var on := _has_plus and not ignoring()
	var was := Profile.member
	if on != was:
		Profile.set_member(on)
		Ads.refresh()
	# Yalnız bu ekrandan alınınca söylenir: açılışta gelen yenileme ya da eski abonelik sessizce açılır
	if on and _plus_paid:
		_plus_paid = false
		bought.emit("EmuLabs Plus açıldı, iyi oyunlar!")
	elif _restoring:
		notice.emit("Üyeliğin etkin." if on else "Etkin üyelik bulunamadı.")
	if _restoring:
		_fail("")
	changed.emit()
