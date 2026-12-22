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
	"tac": {"name": "TAÇ KRONOMETRE", "city": "Biel", "color": Color("0b4a2e"), "accent": Color("e6c46a")},
	"kece": {"name": "KEÇE TOKYO", "city": "Tokyo", "color": Color("b23a48"), "accent": Color("ffe3e8")},
}

const SLOTS := ["hat", "glasses", "necklace", "watch", "shoes"]
const SLOT_NAMES := {"hat": "Şapka", "glasses": "Gözlük", "necklace": "Kolye", "watch": "Saat", "shoes": "Ayakkabı"}

## c1: ana renk, c2: ikinci renk
const ITEMS := [
	{"id": "fotr", "slot": "hat", "brand": "yumak", "name": "Gece Fötr", "price": 300, "c1": Color("2b2a4c"), "c2": Color("e9c46a")},
	{"id": "kasket", "slot": "hat", "brand": "yumak", "name": "Ekose Kasket", "price": 250, "c1": Color("c9a27a"), "c2": Color("7a4b2a")},
	{"id": "ponbere", "slot": "hat", "brand": "gomitolo", "name": "Altın Ponpon Bere", "price": 200, "c1": Color("f27bb0"), "c2": Color("ffcf4a")},
	{"id": "bordofotr", "kind": "fotr", "slot": "hat", "brand": "yumak", "name": "Bordo Fötr", "price": 340, "c1": Color("6e1f2e"), "c2": Color("e9c46a")},
	{"id": "gokkep", "kind": "beyzbol", "slot": "hat", "brand": "pamuk", "name": "Gök Kep", "price": 220, "c1": Color("8ecdf5"), "c2": Color("fbf6ee")},
	{"id": "nanebere", "kind": "ponbere", "slot": "hat", "brand": "kece", "name": "Nane Ponpon", "price": 210, "c1": Color("7fd8be"), "c2": Color("fbf6ee")},
	{"id": "gumustac2", "kind": "tac", "slot": "hat", "brand": "ilmek", "name": "Gümüş Taç", "price": 1100, "c1": Color("dfe3e8"), "c2": Color("1f3f8f")},
	{"id": "plustac", "kind": "tac", "plus": true, "slot": "hat", "brand": "ilmek", "name": "Plus Tacı", "price": 0, "c1": Color("ffc93c"), "c2": Color("ee7e32")},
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
	{"id": "dalgic", "kind": "dalgic", "slot": "watch", "brand": "kece", "name": "Derin Mavi Dalgıç", "price": 850, "c1": Color("c9ced6"), "c2": Color("123a8e")},
	{"id": "yesildalgic", "kind": "dalgic", "slot": "watch", "brand": "kece", "name": "Zümrüt Dalgıç", "price": 880, "c1": Color("c9ced6"), "c2": Color("0f6b3a")},
	{"id": "karealtin", "kind": "kare", "slot": "watch", "brand": "yumak", "name": "Kare Altın", "price": 750, "c1": Color("ffc93c"), "c2": Color("fbf6ee")},
	{"id": "karesiyah", "kind": "kare", "slot": "watch", "brand": "kece", "name": "Gece Kare", "price": 500, "c1": Color("2a2a30"), "c2": Color("1a1a1e")},
	{"id": "platin", "kind": "gulaltin", "slot": "watch", "brand": "makara", "name": "Buzlu Platin", "price": 950, "c1": Color("e6ecf2"), "c2": Color("bfe3ff")},
	{"id": "pistcelik", "kind": "krono", "slot": "watch", "brand": "tac", "name": "Pist Kronograf Çelik", "price": 2500, "c1": Color("dfe3e8"), "c2": Color("111114"), "c3": Color("eef0f3"), "bezel": Color("15151a")},
	{"id": "pistturkuaz", "kind": "krono", "slot": "watch", "brand": "tac", "name": "Pist Kronograf Turkuaz", "price": 3200, "c1": Color("f2c75c"), "c2": Color("7fd9d6"), "c3": Color("15151a"), "bezel": Color("15151a"), "strap": Color("1c1c22")},
	{"id": "pirlantagun", "kind": "pirlanta", "slot": "watch", "brand": "tac", "name": "Pırlanta Gün", "price": 4000, "c1": Color("e8ebef"), "c2": Color("101014"), "c3": Color("ffffff")},
	{"id": "okyanus", "kind": "yastik", "slot": "watch", "brand": "makara", "name": "Okyanus Yastık", "price": 3000, "c1": Color("d5d9de"), "c2": Color("1f3f8f"), "c3": Color("2c55b8")},
	{"id": "gulyastik", "kind": "yastik", "gems": true, "slot": "watch", "brand": "makara", "name": "Gül Altın Pırlanta Yastık", "price": 6000, "c1": Color("e7a98a"), "c2": Color("22262c"), "c3": Color("3a4048")},
	{"id": "sampanya", "kind": "gunluk", "slot": "watch", "brand": "kece", "name": "Günlük Şampanya", "price": 250, "c1": Color("d5d9de"), "c2": Color("d9bf7a")},
	{"id": "kecebot", "kind": "bot", "slot": "shoes", "brand": "kece", "name": "Keçe Bot", "price": 400, "c1": Color("8a5a3a"), "c2": Color("efe2c8")},
	{"id": "siyahbot", "kind": "bot", "slot": "shoes", "brand": "yumak", "name": "Gece Bot", "price": 500, "c1": Color("23232b"), "c2": Color("e9c46a")},
	{"id": "mintspor", "kind": "altinspor", "slot": "shoes", "brand": "pamuk", "name": "Mint Koşu", "price": 330, "c1": Color("fbfbf7"), "c2": Color("3ccfa0")},
	{"id": "bordoloafer", "kind": "loafer", "slot": "shoes", "brand": "ilmek", "name": "Bordo Loafer", "price": 380, "c1": Color("6e1f2e"), "c2": Color("e9c46a")},
	{"id": "lilaplatform", "kind": "platform", "slot": "shoes", "brand": "kece", "name": "Lila Platform", "price": 300, "c1": Color("c3a6ff"), "c2": Color("fbfbf7")},
	{"id": "buzkalp", "kind": "kalp", "slot": "glasses", "brand": "kece", "name": "Buz Kalp", "price": 260, "c1": Color("6fd3ff"), "c2": Color("bfefff")},
	{"id": "aynali", "kind": "riviera", "slot": "glasses", "brand": "gomitolo", "name": "Aynalı Güneş", "price": 420, "c1": Color("ffc93c"), "c2": Color("ff8a3c")},
	{"id": "mintcerceve", "kind": "kalin", "slot": "glasses", "brand": "pamuk", "name": "Mint Çerçeve", "price": 210, "c1": Color("3ccfa0"), "c2": Color("e6fff6")},
	{"id": "plusgunes", "kind": "riviera", "plus": true, "slot": "glasses", "brand": "ilmek", "name": "Plus Güneş", "price": 0, "c1": Color("ffc93c"), "c2": Color("ee7e32")},
	{"id": "zumrutmadalyon", "kind": "madalyon", "slot": "necklace", "brand": "ilmek", "name": "Zümrüt Madalyon", "price": 650, "c1": Color("ffc93c"), "c2": Color("0f8a4a")},
	{"id": "bakirzincir", "kind": "zincir", "slot": "necklace", "brand": "makara", "name": "Bakır Zincir", "price": 480, "c1": Color("c87533"), "c2": Color("c87533")},
	{"id": "lacivertinci", "kind": "inci", "slot": "necklace", "brand": "kece", "name": "Lacivert İnci", "price": 620, "c1": Color("2b3a6e"), "c2": Color("2b3a6e")},
	{"id": "pembegerdan", "kind": "gerdanlik", "slot": "necklace", "brand": "dikis", "name": "Pembe Gerdanlık", "price": 260, "c1": Color("ff8fb1"), "c2": Color("fbf6ee")},
	{"id": "plusmadalyon", "kind": "madalyon", "plus": true, "slot": "necklace", "brand": "ilmek", "name": "Plus Madalyonu", "price": 0, "c1": Color("ffc93c"), "c2": Color("ee7e32")},
	{"id": "zumrutkrono", "kind": "krono", "slot": "watch", "brand": "tac", "name": "Zümrüt Kronograf", "price": 2800, "c1": Color("dfe3e8"), "c2": Color("0f6b3a")},
	{"id": "gecekare", "kind": "kare", "slot": "watch", "brand": "kece", "name": "Gece Karesi", "price": 520, "c1": Color("2a2a30"), "c2": Color("1a1a1e")},
	{"id": "plussaat", "kind": "kare", "plus": true, "slot": "watch", "brand": "ilmek", "name": "Plus Saati", "price": 0, "c1": Color("ffc93c"), "c2": Color("ee7e32")},
	{"id": "kirazbot", "kind": "bot", "slot": "shoes", "brand": "dikis", "name": "Kiraz Bot", "price": 450, "c1": Color("c0303f"), "c2": Color("fbf6ee")},
	{"id": "gecekosu", "kind": "altinspor", "slot": "shoes", "brand": "kece", "name": "Gece Koşu", "price": 360, "c1": Color("2a2a30"), "c2": Color("ffc93c")},
	{"id": "kremloafer", "kind": "loafer", "slot": "shoes", "brand": "yumak", "name": "Krem Loafer", "price": 380, "c1": Color("efe2c8"), "c2": Color("2b2a4c")},
	{"id": "naneplatform", "kind": "platform", "slot": "shoes", "brand": "pamuk", "name": "Nane Platform", "price": 300, "c1": Color("7fd8be"), "c2": Color("fbf6ee")},
	{"id": "altinplatform", "kind": "platform", "slot": "shoes", "brand": "ilmek", "name": "Altın Platform", "price": 900, "c1": Color("ffc93c"), "c2": Color("2b2a4c")},
	{"id": "pluskosu", "kind": "altinspor", "plus": true, "slot": "shoes", "brand": "ilmek", "name": "Plus Koşu", "price": 0, "c1": Color("ffc93c"), "c2": Color("ee7e32")},
	# Yeni şekiller (2026-12-22): kulaklık, çiçek taç, kar gözlüğü, çiçek kolye, akıllı saat, paten, terlik
	{"id": "kulaklik", "kind": "kulaklik", "slot": "hat", "brand": "pamuk", "name": "Pamuk Kulaklık", "price": 380, "c1": Color("fbfbf7"), "c2": Color("ff8fb1")},
	{"id": "gecekulaklik", "kind": "kulaklik", "slot": "hat", "brand": "kece", "name": "Gece Kulaklık", "price": 420, "c1": Color("2a2a30"), "c2": Color("22e0ff")},
	{"id": "altinkulaklik", "kind": "kulaklik", "slot": "hat", "brand": "makara", "name": "Altın Kulaklık", "price": 1200, "c1": Color("ffc93c"), "c2": Color("2b2a4c")},
	{"id": "papatyatac", "kind": "cicek", "slot": "hat", "brand": "ilmek", "name": "Papatya Taç", "price": 260, "c1": Color("fbfbf7"), "c2": Color("ffc93c")},
	{"id": "gultac", "kind": "cicek", "slot": "hat", "brand": "dikis", "name": "Gül Taç", "price": 300, "c1": Color("ff5f8a"), "c2": Color("ffe3e8")},
	{"id": "lavantatac", "kind": "cicek", "slot": "hat", "brand": "gomitolo", "name": "Lavanta Taç", "price": 300, "c1": Color("a48cf0"), "c2": Color("fbf6ee")},
	{"id": "kayak", "kind": "kayak", "slot": "glasses", "brand": "kece", "name": "Kar Gözlüğü", "price": 340, "c1": Color("2b2a4c"), "c2": Color("ff9a3c")},
	{"id": "buzkayak", "kind": "kayak", "slot": "glasses", "brand": "pamuk", "name": "Buzul Gözlük", "price": 380, "c1": Color("fbfbf7"), "c2": Color("6fd3ff")},
	{"id": "altinkayak", "kind": "kayak", "slot": "glasses", "brand": "yumak", "name": "Altın Kayak", "price": 900, "c1": Color("ffc93c"), "c2": Color("8a5cf6")},
	{"id": "lei", "kind": "lei", "slot": "necklace", "brand": "dikis", "name": "Çiçek Kolye", "price": 240, "c1": Color("ff8fb1"), "c2": Color("ffc93c")},
	{"id": "tropiklei", "kind": "lei", "slot": "necklace", "brand": "gomitolo", "name": "Tropik Çiçek", "price": 280, "c1": Color("ff7a3c"), "c2": Color("3ccfa0")},
	{"id": "beyazlei", "kind": "lei", "slot": "necklace", "brand": "ilmek", "name": "Yasemin Dizisi", "price": 320, "c1": Color("fbfbf7"), "c2": Color("ffd75e")},
	{"id": "akilli", "kind": "akilli", "slot": "watch", "brand": "pamuk", "name": "Akıllı Saat", "price": 450, "c1": Color("2a2a30"), "c2": Color("22e0ff"), "strap": Color("2a2a30")},
	{"id": "pembeakilli", "kind": "akilli", "slot": "watch", "brand": "dikis", "name": "Pembe Akıllı", "price": 450, "c1": Color("f0a58f"), "c2": Color("ff7fb0"), "strap": Color("ffb3cf")},
	{"id": "mintakilli", "kind": "akilli", "slot": "watch", "brand": "kece", "name": "Mint Akıllı", "price": 450, "c1": Color("dfe3e8"), "c2": Color("3ccfa0"), "strap": Color("7fd8be")},
	{"id": "paten", "kind": "paten", "slot": "shoes", "brand": "pamuk", "name": "Pembe Paten", "price": 520, "c1": Color("ff8fb1"), "c2": Color("fbfbf7")},
	{"id": "gecepaten", "kind": "paten", "slot": "shoes", "brand": "kece", "name": "Gece Paten", "price": 560, "c1": Color("2a2a30"), "c2": Color("ffc93c")},
	{"id": "terlik", "kind": "terlik", "slot": "shoes", "brand": "gomitolo", "name": "Havuz Terliği", "price": 180, "c1": Color("3a9be0"), "c2": Color("fbfbf7")},
	{"id": "pembeterlik", "kind": "terlik", "slot": "shoes", "brand": "dikis", "name": "Pembe Terlik", "price": 180, "c1": Color("ff8fb1"), "c2": Color("fbf6ee")},
	{"id": "altinterlik", "kind": "terlik", "slot": "shoes", "brand": "ilmek", "name": "Altın Terlik", "price": 700, "c1": Color("ffc93c"), "c2": Color("2b2a4c")},
	# Yalnız Plus üyelerinin: her türden 5 parça daha
	{"id": "plussihir", "kind": "sihir", "plus": true, "slot": "hat", "brand": "dikis", "name": "Sihirbaz Külahı", "price": 0, "c1": Color("5b3fd6"), "c2": Color("ffc93c")},
	{"id": "plussilindir", "kind": "silindir", "plus": true, "slot": "hat", "brand": "yumak", "name": "Kadife Silindir", "price": 0, "c1": Color("2b2740"), "c2": Color("ff4f7a")},
	{"id": "plusboynuz", "kind": "boynuz", "plus": true, "slot": "hat", "brand": "kece", "name": "Boynuzlu Miğfer", "price": 0, "c1": Color("9fb4c9"), "c2": Color("f6ead0")},
	{"id": "plusbuzbere", "kind": "ponbere", "plus": true, "slot": "hat", "brand": "gomitolo", "name": "Buz Ponponlu Bere", "price": 0, "c1": Color("17b6a7"), "c2": Color("e4fbff")},
	{"id": "pluszumrutfotr", "kind": "fotr", "plus": true, "slot": "hat", "brand": "pamuk", "name": "Zümrüt Fötr", "price": 0, "c1": Color("0f8a5f"), "c2": Color("ffd75e")},
	{"id": "plusyildiz", "kind": "yildiz", "plus": true, "slot": "glasses", "brand": "dikis", "name": "Yıldız Gözlük", "price": 0, "c1": Color("ffc93c"), "c2": Color("ff5fa2")},
	{"id": "plusvizor", "kind": "vizor", "plus": true, "slot": "glasses", "brand": "pamuk", "name": "Neon Vizör", "price": 0, "c1": Color("2b2740"), "c2": Color("22e0ff")},
	{"id": "plusmorkalp", "kind": "kalp", "plus": true, "slot": "glasses", "brand": "gomitolo", "name": "Mor Kalp Gözlük", "price": 0, "c1": Color("dfe3ee"), "c2": Color("8a5cf6")},
	{"id": "pluskristal", "kind": "kalin", "plus": true, "slot": "glasses", "brand": "kece", "name": "Kristal Çerçeve", "price": 0, "c1": Color("7fd8ff"), "c2": Color("ffffff")},
	{"id": "plusgunbatimi", "kind": "riviera", "plus": true, "slot": "glasses", "brand": "yumak", "name": "Gün Batımı", "price": 0, "c1": Color("f3a08a"), "c2": Color("7a2f8f")},
	{"id": "pluspapyon", "kind": "papyon", "plus": true, "slot": "necklace", "brand": "yumak", "name": "Kadife Papyon", "price": 0, "c1": Color("d92b4b"), "c2": Color("ffd75e")},
	{"id": "plusatki", "kind": "atki", "plus": true, "slot": "necklace", "brand": "gomitolo", "name": "Çizgili Atkı", "price": 0, "c1": Color("2f7de1"), "c2": Color("ffffff")},
	{"id": "plussiyahinci", "kind": "inci", "plus": true, "slot": "necklace", "brand": "makara", "name": "Siyah İnci", "price": 0, "c1": Color("4a4560"), "c2": Color("4a4560")},
	{"id": "plusgulzincir", "kind": "zincir", "plus": true, "slot": "necklace", "brand": "pamuk", "name": "Gül Altın Zincir", "price": 0, "c1": Color("f0a58f"), "c2": Color("f0a58f")},
	{"id": "plusgecegerdan", "kind": "gerdanlik", "plus": true, "slot": "necklace", "brand": "kece", "name": "Gece Gerdanlık", "price": 0, "c1": Color("1f3a8a"), "c2": Color("d5f6fd")},
	{"id": "plusyaris", "kind": "krono", "plus": true, "slot": "watch", "brand": "tac", "name": "Neon Yarış Saati", "price": 0, "c1": Color("3a3a46"), "c2": Color("17171d"), "c3": Color("9dff3c"), "bezel": Color("9dff3c"), "strap": Color("23232b")},
	{"id": "pluspembetas", "kind": "pirlanta", "plus": true, "slot": "watch", "brand": "makara", "name": "Pembe Pırlanta", "price": 0, "c1": Color("f0a58f"), "c2": Color("ff7fb0"), "c3": Color("ffffff")},
	{"id": "plusmoryastik", "kind": "yastik", "plus": true, "slot": "watch", "brand": "makara", "name": "Mor Pırlanta Yastık", "price": 0, "c1": Color("d5d9de"), "c2": Color("5b2fb0"), "gems": true, "c3": Color("7d4fe0")},
	{"id": "plusturuncudalgic", "kind": "dalgic", "plus": true, "slot": "watch", "brand": "kece", "name": "Turuncu Dalgıç", "price": 0, "c1": Color("c9ced6"), "c2": Color("f0702a")},
	{"id": "plusyesilgun", "kind": "gunluk", "plus": true, "slot": "watch", "brand": "pamuk", "name": "Altın Yeşil Gün", "price": 0, "c1": Color("ffc93c"), "c2": Color("12805a")},
	{"id": "pluskanat", "kind": "kanat", "plus": true, "slot": "shoes", "brand": "dikis", "name": "Kanatlı Spor", "price": 0, "c1": Color("fbfbf7"), "c2": Color("4aa3ff")},
	{"id": "plusneonkosu", "kind": "altinspor", "plus": true, "slot": "shoes", "brand": "pamuk", "name": "Neon Koşu", "price": 0, "c1": Color("2b2740"), "c2": Color("9dff3c")},
	{"id": "plusmorbot", "kind": "bot", "plus": true, "slot": "shoes", "brand": "kece", "name": "Mor Kürklü Bot", "price": 0, "c1": Color("6a3fc0"), "c2": Color("ffe3f1")},
	{"id": "plusaltinloafer", "kind": "loafer", "plus": true, "slot": "shoes", "brand": "yumak", "name": "Altın Loafer", "price": 0, "c1": Color("e2ab2c"), "c2": Color("ffffff")},
	{"id": "plussekerplatform", "kind": "platform", "plus": true, "slot": "shoes", "brand": "gomitolo", "name": "Şeker Platform", "price": 0, "c1": Color("7fe0e8"), "c2": Color("ff8fc0")},
	{"id": "ligmadalyon", "kind": "madalyon", "league": 3, "slot": "necklace", "brand": "tac", "name": "Elmas Madalyon", "price": 0, "c1": Color("d5f6fd"), "c2": Color("2a9fc0")},
	{"id": "ligtac", "kind": "tac", "league": 4, "slot": "hat", "brand": "tac", "name": "Efsane Tacı", "price": 0, "c1": Color("c58bff"), "c2": Color("2b2a4c")},
]

## Reklam izleyerek 24 saat denenebilenler ("look:" karakter adıdır).
const TRY := ["kasket", "kirmizikep", "kalp", "pilot", "madalyon", "pembeinci", "karesiyah", "gulaltin", "mintspor", "kecebot", "look:Lokum", "look:Lavanta"]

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


## Plus üyesine özel parçanın etiketi (elmasla satılmaz).
const LEAGUE_TAG := {"name": "LİG ÖDÜLÜ", "color": Color("8b4fd6")}   ## satılmaz, Kupa Yolu verir
const PLUS_TAG := {"name": "PLUS'A ÖZEL", "color": Color("ee7e32")}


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
