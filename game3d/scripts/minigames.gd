class_name MiniGames
extends RefCounted
## Mini oyun listesi. "ready" olanlar oynanabilir; parti modu bunlardan
## rastgele 3 tanesini seçer.

const LIST := [
	{"id": "mizrak", "name": "Mızrak Savaşı", "sub": "Fırlat, 2 vuruşta patlat", "icon": "spear", "color": Color("ff7a6b"), "ready": true},
	{"id": "karolar", "name": "Sökülen Karolar", "sub": "3 basışta düşen karolar", "icon": "star", "color": Color("ffc94d"), "ready": true},
	{"id": "sis", "name": "Dönen Şiş", "sub": "Dönen şişten zıpla", "icon": "jump", "color": Color("7ad9a0"), "ready": true},
	{"id": "ralli", "name": "Makara Rallisi", "sub": "Makara araba, 3 tur", "icon": "bolt", "color": Color("7ab8ff"), "ready": true},
	{"id": "minder", "name": "Minder Kralı", "sub": "Minderde kal, puan topla", "icon": "trophy", "color": Color("c58cff"), "ready": true},
	{"id": "dugme", "name": "Düğme Avı", "sub": "25 altın düğme topla", "icon": "coin", "color": Color("ffa25c"), "ready": true},
	{"id": "futbol", "name": "Yumak Futbolu", "sub": "2'ye 2 yumakla maç", "icon": "coin", "color": Color("5fcf8a"), "ready": true},
	{"id": "parkur", "name": "Yün Parkuru", "sub": "Engelleri aş, ilk bitir", "icon": "jump", "color": Color("ff9ec4"), "ready": true},
	{"id": "ponpon", "name": "Ponpon Savaşı", "sub": "Ponpon tabancası, 4 kişi", "icon": "swords", "color": Color("ff6b6b"), "ready": true},
	{"id": "makasci", "name": "Makasçı Kim?", "sub": "Gizli makasçıyı bul", "icon": "swords", "color": Color("8a6bd6"), "ready": true},
	{"id": "kule", "name": "Yumak Kulesi", "sub": "Kakao yükseliyor, tırman", "icon": "house", "color": Color("d98a5c"), "ready": true},
	{"id": "kalkan", "name": "Kalkan Kapmaca", "sub": "Kalkanı kap, 30 sn tut", "icon": "star", "color": Color("4fb3d9"), "ready": true},
]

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
