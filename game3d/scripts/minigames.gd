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
