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
	"pamuk": {"name": "PAMUK & CO", "city": "New York", "color": Color("1e4d8c"), "accent": Color("ffffff")},
	"kece": {"name": "KEÇE TOKYO", "city": "Tokyo", "color": Color("b23a48"), "accent": Color("ffe3e8")},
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
	{"id": "kremfotr", "kind": "fotr", "slot": "hat", "brand": "yumak", "name": "Krem Fötr", "price": 320, "c1": Color("efe2c8"), "c2": Color("2b2a4c")},
	{"id": "beyzbol", "kind": "beyzbol", "slot": "hat", "brand": "pamuk", "name": "Kolej Kep", "price": 220, "c1": Color("1e4d8c"), "c2": Color("ffffff")},
	{"id": "kirmizikep", "kind": "beyzbol", "slot": "hat", "brand": "pamuk", "name": "Kırmızı Kep", "price": 220, "c1": Color("d63a3a"), "c2": Color("fbf6ee")},
	{"id": "tac", "kind": "tac", "slot": "hat", "brand": "ilmek", "name": "Kadife Taç", "price": 800, "c1": Color("ffc93c"), "c2": Color("8a2be2")},
	{"id": "mintbere", "kind": "ponbere", "slot": "hat", "brand": "kece", "name": "Mint Ponpon", "price": 200, "c1": Color("7fd8be"), "c2": Color("fbf6ee")},
	{"id": "pilot", "kind": "riviera", "slot": "glasses", "brand": "pamuk", "name": "Gece Pilot", "price": 380, "c1": Color("c9ced6"), "c2": Color("2a3a5a")},
	{"id": "retro", "kind": "kalin", "slot": "glasses", "brand": "kece", "name": "Retro Kahve", "price": 220, "c1": Color("6b3e26"), "c2": Color("ffd9a0")},
	{"id": "altinkalp", "kind": "kalp", "slot": "glasses", "brand": "ilmek", "name": "Altın Kalp", "price": 450, "c1": Color("ffc93c"), "c2": Color("ff5c93")},
	{"id": "gerdanlik", "kind": "gerdanlik", "slot": "necklace", "brand": "kece", "name": "Kadife Gerdanlık", "price": 280, "c1": Color("2a1a3a"), "c2": Color("e9c46a")},
	{"id": "gumuszincir", "kind": "zincir", "slot": "necklace", "brand": "pamuk", "name": "Gümüş Zincir", "price": 380, "c1": Color("d5dae2"), "c2": Color("d5dae2")},
	{"id": "pembeinci", "kind": "inci", "slot": "necklace", "brand": "ilmek", "name": "Pembe İnci", "price": 420, "c1": Color("ffd1e3"), "c2": Color("ffd1e3")},
	{"id": "dalgic", "kind": "dalgic", "slot": "watch", "brand": "makara", "name": "Derin Mavi Dalgıç", "price": 850, "c1": Color("c9ced6"), "c2": Color("123a8e")},
	{"id": "yesildalgic", "kind": "dalgic", "slot": "watch", "brand": "makara", "name": "Zümrüt Dalgıç", "price": 880, "c1": Color("c9ced6"), "c2": Color("0f6b3a")},
	{"id": "karealtin", "kind": "kare", "slot": "watch", "brand": "makara", "name": "Kare Altın", "price": 750, "c1": Color("ffc93c"), "c2": Color("fbf6ee")},
	{"id": "karesiyah", "kind": "kare", "slot": "watch", "brand": "kece", "name": "Gece Kare", "price": 500, "c1": Color("2a2a30"), "c2": Color("1a1a1e")},
	{"id": "platin", "kind": "gulaltin", "slot": "watch", "brand": "makara", "name": "Buzlu Platin", "price": 950, "c1": Color("e6ecf2"), "c2": Color("bfe3ff")},
	{"id": "pistcelik", "kind": "krono", "slot": "watch", "brand": "makara", "name": "Pist Kronograf Çelik", "price": 2500, "c1": Color("dfe3e8"), "c2": Color("111114"), "c3": Color("eef0f3"), "bezel": Color("15151a")},
	{"id": "pistturkuaz", "kind": "krono", "slot": "watch", "brand": "makara", "name": "Pist Kronograf Turkuaz", "price": 3200, "c1": Color("f2c75c"), "c2": Color("7fd9d6"), "c3": Color("15151a"), "bezel": Color("15151a"), "strap": Color("1c1c22")},
	{"id": "pirlantagun", "kind": "pirlanta", "slot": "watch", "brand": "makara", "name": "Pırlanta Gün", "price": 4000, "c1": Color("e8ebef"), "c2": Color("101014"), "c3": Color("ffffff")},
	{"id": "okyanus", "kind": "yastik", "slot": "watch", "brand": "makara", "name": "Okyanus Yastık", "price": 3000, "c1": Color("d5d9de"), "c2": Color("1f3f8f"), "c3": Color("2c55b8")},
	{"id": "gulyastik", "kind": "yastik", "gems": true, "slot": "watch", "brand": "makara", "name": "Gül Altın Pırlanta Yastık", "price": 6000, "c1": Color("e7a98a"), "c2": Color("22262c"), "c3": Color("3a4048")},
	{"id": "sampanya", "kind": "gunluk", "slot": "watch", "brand": "pamuk", "name": "Günlük Şampanya", "price": 250, "c1": Color("d5d9de"), "c2": Color("d9bf7a")},
	{"id": "kecebot", "kind": "bot", "slot": "shoes", "brand": "kece", "name": "Keçe Bot", "price": 400, "c1": Color("8a5a3a"), "c2": Color("efe2c8")},
	{"id": "siyahbot", "kind": "bot", "slot": "shoes", "brand": "yumak", "name": "Gece Bot", "price": 500, "c1": Color("23232b"), "c2": Color("e9c46a")},
	{"id": "mintspor", "kind": "altinspor", "slot": "shoes", "brand": "pamuk", "name": "Mint Koşu", "price": 330, "c1": Color("fbfbf7"), "c2": Color("3ccfa0")},
	{"id": "bordoloafer", "kind": "loafer", "slot": "shoes", "brand": "ilmek", "name": "Bordo Loafer", "price": 380, "c1": Color("6e1f2e"), "c2": Color("e9c46a")},
	{"id": "lilaplatform", "kind": "platform", "slot": "shoes", "brand": "kece", "name": "Lila Platform", "price": 300, "c1": Color("c3a6ff"), "c2": Color("fbfbf7")},
	{"id": "kulaklik", "kind": "kulaklik", "slot": "hat", "brand": "pamuk", "name": "Ponpon Kulaklık", "price": 450, "c1": Color("fbf6ee"), "c2": Color("f27bb0")},
	{"id": "siyahkulaklik", "kind": "kulaklik", "slot": "hat", "brand": "kece", "name": "Gece Kulaklık", "price": 520, "c1": Color("23232b"), "c2": Color("3ccfa0")},
	{"id": "gumustac", "kind": "tac", "slot": "hat", "brand": "ilmek", "name": "Gümüş Taç", "price": 1100, "c1": Color("dfe3e8"), "c2": Color("1f3f8f")},
	{"id": "bordofotr", "kind": "fotr", "slot": "hat", "brand": "yumak", "name": "Bordo Fötr", "price": 340, "c1": Color("6e1f2e"), "c2": Color("e9c46a")},
	{"id": "mavikep", "kind": "beyzbol", "slot": "hat", "brand": "pamuk", "name": "Gök Kep", "price": 220, "c1": Color("8ecdf5"), "c2": Color("fbf6ee")},
	{"id": "yildizgozluk", "kind": "yildiz", "slot": "glasses", "brand": "dikis", "name": "Yıldız Gözlük", "price": 380, "c1": Color("ffc93c"), "c2": Color("ff9ec0")},
	{"id": "mavikalp", "kind": "kalp", "slot": "glasses", "brand": "kece", "name": "Buz Kalp", "price": 260, "c1": Color("6fd3ff"), "c2": Color("bfefff")},
	{"id": "aynali", "kind": "riviera", "slot": "glasses", "brand": "gomitolo", "name": "Aynalı Güneş", "price": 420, "c1": Color("ffc93c"), "c2": Color("ff8a3c")},
	{"id": "yesilcerceve", "kind": "kalin", "slot": "glasses", "brand": "pamuk", "name": "Mint Çerçeve", "price": 210, "c1": Color("3ccfa0"), "c2": Color("e6fff6")},
	{"id": "zumrutmadalyon", "kind": "madalyon", "slot": "necklace", "brand": "ilmek", "name": "Zümrüt Madalyon", "price": 650, "c1": Color("ffc93c"), "c2": Color("0f8a4a")},
	{"id": "gulzincir", "kind": "zincir", "slot": "necklace", "brand": "makara", "name": "Gül Altın Zincir", "price": 520, "c1": Color("e8a98f"), "c2": Color("e8a98f")},
	{"id": "siyahinci", "kind": "inci", "slot": "necklace", "brand": "kece", "name": "Siyah İnci", "price": 700, "c1": Color("3a3a48"), "c2": Color("3a3a48")},
	{"id": "pembegerdan", "kind": "gerdanlik", "slot": "necklace", "brand": "dikis", "name": "Pembe Gerdanlık", "price": 260, "c1": Color("ff8fb1"), "c2": Color("fbf6ee")},
	{"id": "kirmizibot", "kind": "bot", "slot": "shoes", "brand": "dikis", "name": "Kiraz Bot", "price": 450, "c1": Color("c0303f"), "c2": Color("fbf6ee")},
	{"id": "siyahspor", "kind": "altinspor", "slot": "shoes", "brand": "kece", "name": "Gece Koşu", "price": 360, "c1": Color("2a2a30"), "c2": Color("ffc93c")},
	{"id": "kremloafer", "kind": "loafer", "slot": "shoes", "brand": "yumak", "name": "Krem Loafer", "price": 380, "c1": Color("efe2c8"), "c2": Color("2b2a4c")},
	{"id": "mintplatform", "kind": "platform", "slot": "shoes", "brand": "pamuk", "name": "Mint Platform", "price": 300, "c1": Color("7fd8be"), "c2": Color("fbf6ee")},
	{"id": "altinplatform", "kind": "platform", "slot": "shoes", "brand": "ilmek", "name": "Altın Platform", "price": 900, "c1": Color("ffc93c"), "c2": Color("2b2a4c")},
]

const LOOK_PRICE := 500

## Nadirlik: fiyata göre (kart çerçevesi ve rozeti)
static func rarity(price: int) -> Dictionary:
	if price >= 5000:
		return {"name": "MİTİK", "color": Color("e0245e")}
	if price >= 2000:
		return {"name": "İKON", "color": Color("ff5c93")}
	if price >= 600:
		return {"name": "EFSANE", "color": Color("f7b733")}
	if price >= 350:
		return {"name": "EPİK", "color": Color("9b6cf0")}
	return {"name": "NADİR", "color": Color("3a9be0")}


## Ürünün çizim şekli (renk varyantları aynı şekli paylaşır).
static func kind(it: Dictionary) -> String:
	return it.get("kind", it.get("id", ""))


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
