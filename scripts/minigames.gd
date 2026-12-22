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
	{"id": "kalkan", "name": "Kalkan Kapmaca", "sub": "Kalkanı kap, 20 sn tut", "icon": "shield", "color": Color("2f8fd0"), "ready": true},
	{"id": "boling", "name": "Yumak Boling", "sub": "Yuvarla, lobutları devir", "icon": "pins", "color": Color("e5647e"), "ready": true},
	{"id": "ip", "name": "İp Atlama", "sub": "İp yere inerken zıpla", "icon": "rope", "color": Color("2fb3a6"), "ready": true},
	{"id": "pasta", "name": "Pasta Yığma", "sub": "Blokları yığ, kule yap", "icon": "stack", "color": Color("d98a3d"), "ready": true},
	{"id": "saklambac", "name": "Saklambaç", "sub": "Eşyaya dönüş, avcıdan kaç", "icon": "hide", "color": Color("6f9e3a"), "ready": true},
	{"id": "yumaksavasi", "name": "Yumak Savaşı", "sub": "2'ye 2 yumak atışı", "icon": "wool", "color": Color("a85fd6"), "ready": true},
	{"id": "hafiza", "name": "Hafıza Düğmeleri", "sub": "Sırayı hatırla, bas", "icon": "memory", "color": Color("3b82c4"), "ready": true},
	{"id": "sicakyumak", "name": "Sıcak Yumak", "sub": "Ateşli yumağı başkasına ver", "icon": "fire", "color": Color("e8553a"), "ready": true},
	{"id": "sisormani", "name": "Şiş Ormanı", "sub": "Dört boşluk, hızlı şişler", "icon": "flag", "color": Color("2f9e6a"), "ready": true},
	{"id": "kopru", "name": "Dar Köprüler", "sub": "Dar köprüden düşme", "icon": "flag", "color": Color("4a7fd6"), "ready": true},
	{"id": "renk", "name": "Renk Kapma", "sub": "Söylenen renge koş", "icon": "palette", "color": Color("d14fa0"), "ready": true},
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
	"kule": ["PARKUR", "Alttan sıcak kakao yükseliyor! Yumak kulesine tırman, tepedeki tacı kap.", "Dönen şişlerin üstünden zıpla!", ["Tacı al", "İlk 2'de ol", "Yarıya çık"]],
	"kalkan": ["KAPMACA", "Kalkanı kap ve elinde tut! Diğerleri sana değerse kalkanı alır.", "ATIL ile ileri fırla, hız pedlerini kullan!", ["20 sn tut", "10 sn tut", "Kalkanı bir kez al"]],
	"boling": ["SKOR", "Nişan çubuğu gidip gelir: dokunup kilitle, sonra gücü seçip yuvarla. Herkes 3 atış yapar; strike +3 bonus.", "Orta güç genelde yeter, çok sert atınca top oluğa kayar!", ["Maçı kazan", "15 puan yap", "1 lobut devir"]],
	"ip": ["RİTİM", "İki direk arasında boncuklu ip dönüyor ve her turda hızlanıyor. İp yere inerken zıpla, takılan elenir.", "Zıplamak için ipin yere inmesine yakın bas!", ["Son kalan ol", "15 sn dayan", "5 atlayış yap"]],
	"pasta": ["DENGE", "Sallanan yün bloğu kulenin tam üstüne bırak. Bloklar gerçek fizikle düşer; kayarsa kule sallanır. Kat sayısı eşitse en düzgün dizen kazanır.", "Blok kulenin ortasına gelince BIRAK'a bas!", ["En yüksek kule", "6 kat yap", "3 kat yap"]],
	"saklambac": ["GİZEM", "Biriniz avcı olur ve gözleri kapalı sayar. Diğerleri eşyaya dönüşüp saklanır ve birbirinin yerini görür.", "Avcı yaklaşırken kıpırdama!", ["Kaç ya da herkesi bul", "30 sn kaç ya da 2 kişi bul", "Saklan ya da 1 kişi bul"]],
	"yumaksavasi": ["TAKIM", "2'ye 2 yumak savaşı! Yumaklar yay çizerek uçar, siperlere çarpar. 3 isabet alan patlar.", "Siperin arkasına saklanıp aralıkla at!", ["Takımla kazan", "2 isabet yap", "1 isabet yap"]],
	"sicakyumak": ["HAYATTA KAL", "Ateşli bir yün yumağı elden ele geçer. Fitili biterken yumak kimdeyse patlar. Birine değerek yumağı ver!", "Yumak sendeyken en yakın rakibe koş!", ["Son kalan ol", "İlk 2'de ol", "3 kez yumağı ver"]],
	"renk": ["HAYATTA KAL", "Bir renk söylenir. Süre bitince o renkte olmayan karolar düşer. Her turda süre kısalır.", "Rengi duyunca hemen en yakın karoya koş!", ["Son kalan ol", "İlk 2'de ol", "4 tur geç"]],
	"sisormani": ["PARKUR", "Dönen şişlerle dolu dört boşluklu zor parkur. Şişlerin ritmini yakala, boşluklarda zıpla!", "Şiş yanından geçerken değil, arkasından koş!", ["1. bitir", "İlk 2'de bitir", "Parkuru bitir"]],
	"kopru": ["PARKUR", "Boşluğun üstünde kenarsız dar köprüler. Kayan bloklar ve sallanan yumaklar seni aşağı iter.", "Blok geçtikten hemen sonra koş!", ["1. bitir", "İlk 2'de bitir", "Parkuru bitir"]],
	"hafiza": ["HAFIZA", "Düğmeler sırayla yanıyor. Sonra sıra sende: aynı sırayla üstlerine bas. Her turda dizi uzar.", "Düğmeleri renk ve şekliyle aklında tut!", ["Son kalan ol", "5 tur geç", "3 tur geç"]],
}
## Oyun başında ekranda duran "nasıl kazanılır" yazısı: yalnız kazanma koşulu.
const GOALS := {
	"mizrak": "Rakibine mızrakla 2 kez isabet ettiren turu alır. 2 tur alan maçı kazanır.",
	"karolar": "Karolar 3 basışta düşer. Aşağı düşme, ayakta kalan son kişi ol.",
	"sis": "Dönen şişlerin üstünden zıpla. Minderden düşmeyen son kişi kazanır.",
	"ralli": "3 turu ilk bitiren kazanır.",
	"minder": "Kupanın altındaki sarı halkada tek başına dur: her saniye 1 puan. 30 puana ilk ulaşan kazanır.",
	"dugme": "Yerdeki altın düğmeleri topla. 25 düğmeye ilk ulaşan kazanır.",
	"futbol": "Yumağı rakip kaleye sok. Süre bitince çok gol atan takım kazanır.",
	"parkur": "Engelleri geç, bitiş kemerine ilk sen ulaş.",
	"ponpon": "Rakipleri ponponla patlat. 8 patlatmaya ilk ulaşan kazanır.",
	"makasci": "Aranızda gizli bir makasçı var. Seni sökmeden önce onu bul ve SUÇLA.",
	"kule": "Kuleye tırman, tepedeki tacı ilk kapan kazanır. Kakaoya düşen elenir.",
	"kalkan": "Kalkanı kap ve kaç. Toplam 20 saniye elinde tutan kazanır.",
	"boling": "Lobutları devir. 3 atışın sonunda en çok puanı olan kazanır.",
	"ip": "İp yere inince zıpla. İpe takılmayan son kişi kazanır.",
	"pasta": "Blokları üst üste bırak. Süre bitince en yüksek kule kazanır.",
	"saklambac": "Saklanan süre bitene kadar yakalanmazsa, avcı herkesi bulursa kazanır.",
	"yumaksavasi": "Yumak atıp rakip takımı patlat. 3 isabet alan elenir.",
	"sicakyumak": "Ateşli yumak sende patlamasın: birine değerek ver. Son kalan kazanır.",
	"renk": "Söylenen renkteki karoya koş, diğerleri düşer. Ayakta kalan son kişi kazanır.",
	"sisormani": "Şişlerin arasından geç, bitiş kemerine ilk sen ulaş.",
	"kopru": "Dar köprülerden düşmeden geç, bitiş kemerine ilk sen ulaş.",
	"hafiza": "Yanan düğmelerin sırasını aklında tut, aynı sırayla bas. Yanlış basan elenir, son kalan kazanır.",
}
const MEDAL_REWARD := [60, 40, 25]   ## o oyunda madalya rekoru kırılınca
const MEDAL_REPEAT := [12, 8, 5]     ## tekrar alınca (günlük sınıra sayılır)


static func preview(id: String) -> Texture2D:
	var path := "res://assets/previews/%s.jpg" % id
	return load(path) if ResourceLoader.exists(path) else null


const TEAM_MODES := ["futbol", "yumaksavasi"]
const DUEL_MODES := ["mizrak", "minder", "dugme"]
## Ortak (online) maça henüz bağlanmamış oyunlar: yalnız botlarla ve tek telefonda.
const OFFLINE_MODES := []


static func exists(id: String) -> bool:
	return LIST.any(func(g): return g.id == id)


## Bu kadar kişiyle oynanabilir mi? Mızraklı düellolar tam 2, takımlı oyunlar 2 ya da 4 kişilik.
static func fits(id: String, people: int) -> bool:
	if people == 2:
		return true
	return not DUEL_MODES.has(id) and (people == 4 or not TEAM_MODES.has(id))


static func info(id: String) -> Dictionary:
	for g in LIST:
		if g.id == id:
			return g
	return LIST[0]


static func party_pick(n := 3, people := 2, online := false) -> Array:
	var ids: Array = []
	for g in LIST:
		if g.ready and fits(g.id, people) and not (online and OFFLINE_MODES.has(g.id)):
			ids.append(g.id)
	ids.shuffle()
	return ids.slice(0, n)
