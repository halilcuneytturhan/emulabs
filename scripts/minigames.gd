class_name MiniGames
extends RefCounted
## Mini oyun listesi. "ready" olanlar oynanabilir; parti modu bunlardan
## rastgele 3 tanesini seçer.

const LIST := [
	{"id": "mizrak", "name": "Mızrak Savaşı", "sub": "Fırlat, 2 vuruşta patlat", "icon": "spear", "color": Color("ee7e32"), "ready": true},
	{"id": "karolar", "name": "Sökülen Karolar", "sub": "3 basışta düşen karolar", "icon": "grid", "color": Color("f7b733"), "ready": true},
	{"id": "sis", "name": "Dönen Şiş", "sub": "Dönen şişten zıpla", "icon": "jump", "color": Color("34c474"), "ready": true},
	{"id": "ralli", "name": "Makara Rallisi", "sub": "Makara araba, 3 tur", "icon": "bolt", "color": Color("3a9be0"), "ready": true},
	{"id": "minder", "name": "Minder Kralı", "sub": "Minderde kal, puan topla", "icon": "trophy", "color": Color("8b6cf0"), "ready": true},
	{"id": "dugme", "name": "Düğme Avı", "sub": "25 altın düğme topla", "icon": "star", "color": Color("f2a33a"), "ready": true},
	{"id": "futbol", "name": "Yumak Futbolu", "sub": "2'ye 2 yumakla maç", "icon": "ball", "color": Color("2fb36a"), "ready": true},
	{"id": "parkur", "name": "Yün Parkuru", "sub": "Engelleri aş, ilk bitir", "icon": "flag", "color": Color("f27bb0"), "ready": true},
	{"id": "ponpon", "name": "Ponpon Savaşı", "sub": "Ponpon tabancası, 4 kişi", "icon": "target", "color": Color("ef5a5a"), "ready": true},
	{"id": "makasci", "name": "Makasçı Kim?", "sub": "Gizli makasçıyı bul", "icon": "scissors", "color": Color("5a4f8c"), "ready": true},
	{"id": "kule", "name": "Yumak Kulesi", "sub": "Kakao yükseliyor, tırman", "icon": "tower", "color": Color("c9773e"), "ready": true},
	{"id": "kalkan", "name": "Kalkan Kapmaca", "sub": "Kalkanı kap, 30 sn tut", "icon": "shield", "color": Color("2f8fd0"), "ready": true},
]

## Tanıtım ekranı bilgileri: tür, nasıl oynanır, ipucu, madalya koşulları.
const INTRO := {
	"mizrak": ["DÖVÜŞ", "Mızrağını rakibe fırlat! İki isabet alan yün gibi patlar. 3 turdan 2'sini alan kazanır.", "SALDIR'a basılı tut, nişan alıp bırak!", ["Maçı kazan", "1 tur al", "Bir isabet yap"]],
	"karolar": ["HAYATTA KAL", "Karolar her basışta renk değiştirir ve 3. basışta düşer. Ayakta en son kalan kazanır.", "Aynı karoda bekleme, sürekli hareket et!", ["Son kalan ol", "İlk 2'de ol", "30 sn dayan"]],
	"sis": ["HAYATTA KAL", "Dev örgü şişleri dönüyor ve gittikçe hızlanıyor. Zıpla, minderden düşme!", "Şiş yaklaşınca ZIPLA'ya bas!", ["Son kalan ol", "İlk 2'de ol", "20 sn dayan"]],
	"ralli": ["YARIŞ", "Makara arabanla pistte 3 tur at. Gaz otomatik, sen sadece direksiyonu çevir.", "Düzlüklerde TURBO kullan!", ["1. bitir", "2. bitir", "Yarışı bitir"]],
	"minder": ["PUAN", "Parlayan minderde tek başına durdukça puan topla. Minder 20 saniyede bir yer değiştirir.", "Rakibi mızrakla minderden it!", ["30 puan topla", "15 puan topla", "5 puan topla"]],
	"dugme": ["PUAN", "Arenaya saçılan altın düğmeleri topla. Vurulan oyuncu düğmelerinin yarısını düşürür.", "Öndekine saldır, düğmelerini kap!", ["25 düğme topla", "15 düğme topla", "5 düğme topla"]],
	"futbol": ["TAKIM", "2'ye 2 dev yün yumağıyla maç. Yumağı rakip kaleye sok!", "Yumağa yaklaş ve ŞUT'a bas!", ["Maçı kazan", "Berabere bitir", "1 gol at"]],
	"parkur": ["PARKUR", "Dönen şişlerin, kayan blokların ve sallanan yumakların arasından bitiş kemerine koş!", "Düşersen son kontrol noktasından devam edersin.", ["1. bitir", "İlk 2'de bitir", "Parkuru bitir"]],
	"ponpon": ["DÖVÜŞ", "Ponpon tabancanla herkes herkese karşı! 2 isabet alan patlar ve yeniden doğar.", "Siperlerin arkasına saklan!", ["8 patlatma yap", "4 patlatma yap", "1 patlatma yap"]],
	"makasci": ["GİZEM", "Aranızda gizli bir makasçı var! İp izlerini takip et, şüpheliyi bul ve SUÇLA.", "Yalnız kalma, makasçı seni de sökebilir!", ["İlk tahminde bul", "Makasçıyı bul", "Hayatta kal"]],
	"kule": ["PARKUR", "Alttan sıcak kakao yükseliyor! Yumak kulesine tırman, tepedeki tacı kap.", "Dönen şişlerin üstünden zıpla!", ["Tacı al", "Son 2'de kal", "Yarıya çık"]],
	"kalkan": ["KAPMACA", "Kalkanı kap ve elinde tut! Diğerleri sana değerse kalkanı alır.", "ATIL ile ileri fırla, hız pedlerini kullan!", ["30 sn tut", "15 sn tut", "Kalkanı bir kez al"]],
}
const MEDAL_REWARD := [60, 40, 25]


static func preview(id: String) -> Texture2D:
	var path := "res://assets/previews/%s.jpg" % id
	return load(path) if ResourceLoader.exists(path) else null


const DUEL_MODES := ["mizrak", "minder", "dugme"]


static func info(id: String) -> Dictionary:
	for g in LIST:
		if g.id == id:
			return g
	return LIST[0]


static func party_pick(n := 3) -> Array:
	var ids: Array = []
	for g in LIST:
		if g.ready:
			ids.append(g.id)
	ids.shuffle()
	return ids.slice(0, n)
