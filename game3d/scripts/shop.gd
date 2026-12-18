class_name Shop
extends RefCounted
## Mağaza kataloğu: kendi moda evlerimiz ve ürünleri. Hepsi oyun içi
## elmasla alınır. Markalar EMU'ya özgüdür; gerçek markalarla ilgisi yoktur.

const BRANDS := {
	"yumak": {"name": "MAISON YUMAK", "city": "Paris", "color": Color("2b2a4c"), "accent": Color("e9c46a")},
	"gomitolo": {"name": "CASA GOMITOLO", "city": "Milano", "color": Color("1f5c4a"), "accent": Color("f2c6a0")},
	"makara": {"name": "MAKARA", "city": "Genève", "color": Color("0f3a5f"), "accent": Color("d9b45a")},
	"ilmek": {"name": "ILMEK ATELIER", "city": "İstanbul", "color": Color("7a2a3a"), "accent": Color("f0d9a8")},
	"dikis": {"name": "DİKİŞ ROMA", "city": "Roma", "color": Color("3d3d3d"), "accent": Color("ff8fb1")},
}

const SLOTS := ["hat", "glasses", "necklace", "watch", "shoes"]
const SLOT_NAMES := {"hat": "Şapka", "glasses": "Gözlük", "necklace": "Kolye", "watch": "Saat", "shoes": "Ayakkabı"}

## c1: ana renk, c2: ikinci renk
const ITEMS := [
	{"id": "fotr", "slot": "hat", "brand": "yumak", "name": "Gece Fötr", "price": 300, "c1": Color("2b2a4c"), "c2": Color("e9c46a")},
	{"id": "kasket", "slot": "hat", "brand": "yumak", "name": "Ekose Kasket", "price": 250, "c1": Color("c9a27a"), "c2": Color("7a4b2a")},
	{"id": "ponbere", "slot": "hat", "brand": "gomitolo", "name": "Altın Ponpon Bere", "price": 200, "c1": Color("f27bb0"), "c2": Color("ffcf4a")},
	{"id": "riviera", "slot": "glasses", "brand": "gomitolo", "name": "Riviera Güneş", "price": 300, "c1": Color("e0b04a"), "c2": Color("2a2a38")},
	{"id": "kalp", "slot": "glasses", "brand": "dikis", "name": "Kalp Gözlük", "price": 250, "c1": Color("ff5c93"), "c2": Color("ff9ec0")},
	{"id": "kalin", "slot": "glasses", "brand": "yumak", "name": "Kalın Çerçeve", "price": 200, "c1": Color("1d1d24"), "c2": Color("9fd8ff")},
	{"id": "zincir", "slot": "necklace", "brand": "ilmek", "name": "Altın Zincir", "price": 400, "c1": Color("ffc93c"), "c2": Color("ffc93c")},
	{"id": "inci", "slot": "necklace", "brand": "ilmek", "name": "İnci Dizisi", "price": 350, "c1": Color("fbf6ee"), "c2": Color("e7d7f0")},
	{"id": "madalyon", "slot": "necklace", "brand": "ilmek", "name": "Düğme Madalyon", "price": 300, "c1": Color("e9c46a"), "c2": Color("7a2a3a")},
	{"id": "kronograf", "slot": "watch", "brand": "makara", "name": "Altın Kronograf", "price": 900, "c1": Color("ffc93c"), "c2": Color("fbf6ee")},
	{"id": "gecemavi", "slot": "watch", "brand": "makara", "name": "Gece Mavisi", "price": 700, "c1": Color("c9ced6"), "c2": Color("123a6e")},
	{"id": "gulaltin", "slot": "watch", "brand": "makara", "name": "Gül Altın", "price": 600, "c1": Color("e8a98f"), "c2": Color("fbf6ee")},
	{"id": "altinspor", "slot": "shoes", "brand": "dikis", "name": "Altın Dikiş Spor", "price": 450, "c1": Color("fbfbf7"), "c2": Color("e9b93a")},
	{"id": "loafer", "slot": "shoes", "brand": "yumak", "name": "Lacivert Loafer", "price": 350, "c1": Color("23264a"), "c2": Color("e9c46a")},
	{"id": "platform", "slot": "shoes", "brand": "dikis", "name": "Pembe Platform", "price": 300, "c1": Color("ff9ec0"), "c2": Color("fbfbf7")},
]

const LOOK_PRICE := 500

## Nadirlik: fiyata göre (kart çerçevesi ve rozeti)
static func rarity(price: int) -> Dictionary:
	if price >= 600:
		return {"name": "EFSANE", "color": Color("f7b733")}
	if price >= 350:
		return {"name": "EPİK", "color": Color("9b6cf0")}
	return {"name": "NADİR", "color": Color("3a9be0")}


static func item(id: String) -> Dictionary:
	for it in ITEMS:
		if it.id == id:
			return it
	return {}


static func of_slot(slot: String) -> Array:
	var out: Array = []
	for it in ITEMS:
		if it.slot == slot:
			out.append(it)
	return out
