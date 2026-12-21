class_name Native
extends RefCounted
## iPhone'un kendi pencereleri: paylaş, puan ver, bildirim (native/emu_native.mm, Codemagic derler).
## Eklenti yoksa (bilgisayar ya da derlenemediyse) hiçbiri görünmez; davet tarayıcıdan WhatsApp'a gider.

const STORE_URL := ""            ## App Store adresi; yayından sonra yazılacak, davet yazısına eklenir
const REVIEW_AFTER := 5          ## en az bu kadar oyun oynayana puan sorulur
const REVIEW_GAP := 60 * 86400.0 ## iki puan sorusu arası (Apple da yılda en çok 3 kez gösterir)

static var fake: Object          ## test: eklentinin yerine geçer
static var _gold := false        ## bu açılışta altın madalya alındı, keyfi yerinde


static func _plugin() -> Object:
	if fake:
		return fake
	return Engine.get_singleton("EmuNative") if Engine.has_singleton("EmuNative") else null


static func available() -> bool:
	return _plugin() != null


## Oda daveti: paylaşma penceresi; yoksa WhatsApp.
static func invite(code: String) -> void:
	var text := Tr.t("EmuLabs'ta benimle oyna! Arkadaşlarla bölümüne bu oda kodunu yaz: %s") % code
	if STORE_URL != "":
		text += "\n" + STORE_URL
	if available():
		_plugin().share(text)
	else:
		OS.shell_open("https://wa.me/?text=" + text.uri_encode())


static func gold() -> void:
	_gold = true


## Altın madalyadan sonra ana sayfada, arada bir.
static func review_due(now := Time.get_unix_time_from_system()) -> bool:
	return _gold and available() and Profile.played >= REVIEW_AFTER and absf(now - Profile.review_at) >= REVIEW_GAP


static func review(now := Time.get_unix_time_from_system()) -> void:
	_gold = false
	Profile.review_at = now
	Profile.save()
	_plugin().review()


## Bildirim izni sorar; then(izin verildi: bool)
static func ask_notify(then: Callable) -> void:
	_plugin().connect("notify_answer", then, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	_plugin().ask_notify()


## Uygulama arka plana geçti: canlar eksikse dolacağı ana tek bildirim kurulur.
static func paused() -> void:
	if not available() or not Profile.notify:
		return
	var secs := Profile.hearts_full_in()
	if secs > 60.0:
		_plugin().notify_in(secs, Tr.t("Canların doldu!"), Tr.t("Peluşlar seni bekliyor, hadi oynayalım."))


static func resumed() -> void:
	if available():
		_plugin().cancel_notify()
