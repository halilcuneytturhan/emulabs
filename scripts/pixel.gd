class_name Pixel
extends RefCounted
## Piksel sanatı ikonlar ve emote paketi. Her görsel karakter dizisi olarak
## tanımlanır, çalışırken keskin kenarlı (nearest) dokuya çevrilir.

const PALETTE := {
	"k": Color("2a1a24"), "y": Color("ffd23f"), "o": Color("f0a020"), "w": Color("ffffff"),
	"b": Color("4aa3ff"), "r": Color("e5484d"), "p": Color("ff8fb0"), "d": Color("7a1f2b"),
	"g": Color("5fd068"), "l": Color("a6f0a0"), "c": Color("47c6f0"), "n": Color("9a5a2c"),
	"m": Color("6b3a1e"), "s": Color("b8c0cc"), "v": Color("8a5cf6"),
}

const FACE := [
	".....kkkkkk.....",
	"...kkyyyyyykk...",
	"..kyyyyyyyyyyk..",
	".kyyyyyyyyyyyyk.",
	".kyyyyyyyyyyyyk.",
	"kyyyyyyyyyyyyyyk",
	"kyyyyyyyyyyyyyyk",
	"kyyyyyyyyyyyyyyk",
	"kyyyyyyyyyyyyyyk",
	"kyyyyyyyyyyyyyyk",
	"kyyyyyyyyyyyyyyk",
	".kyyyyyyyyyyyyk.",
	".kyyyyyyyyyyyyk.",
	"..koyyyyyyyyok..",
	"...kkooooookk...",
	".....kkkkkk.....",
]

## Emote paketi: isim -> {face: yüz üstüne bindirme (boşluk = değiştirme) veya art: tam görsel}
const EMOTES := {
	"plus": {"label": "Plus", "plus": true, "art": [
		"................",
		".......kk.......",
		"......kyyk......",
		".kk...kyyk...kk.",
		"kyyk.kyyyyk.kyyk",
		"kyyykkyyyykkyyyk",
		"kyyyyyyyyyyyyyyk",
		"kyyyyyyyyyyyyyyk",
		"kyyryyybbyyyryyk",
		"kyyryyybbyyyryyk",
		"kyyyyyyyyyyyyyyk",
		"kooooooooooooook",
		"kooooooooooooook",
		".kkkkkkkkkkkkkk.",
		"................",
		"................",
	]},
	"haha": {"label": "Haha", "face": {
		4: "    k      k    ",
		5: "   k k    k k   ",
		6: "  b          b  ",
		7: "  b          b  ",
		8: "    kkkkkkkk    ",
		9: "    kddddddk    ",
		10: "     kdppdk     ",
		11: "      kkkk      ",
	}},
	"kizgin": {"label": "Kızgın", "tint": "r", "face": {
		4: "   k        k   ",
		5: "    kk    kk    ",
		6: "    kk    kk    ",
		7: "    kk    kk    ",
		10: "     kkkkkk     ",
		11: "    k      k    ",
	}},
	"agla": {"label": "Ağla", "face": {
		5: "    kk    kk    ",
		6: "    kk    kk    ",
		7: "    b      b    ",
		8: "    b      b    ",
		9: "   b  kkkk  b   ",
		10: "     k    k     ",
	}},
	"havali": {"label": "Havalı", "face": {
		5: "  kkkkkkkkkkkk  ",
		6: "   kkwk  kkwk   ",
		7: "    kk    kk    ",
		9: "           k    ",
		10: "      kkkkk     ",
	}},
	"kalp": {"label": "Kalp", "art": [
		"................",
		"..kkk......kkk..",
		".krrrk....krrrk.",
		"krwwrrk..krrrrrk",
		"krwrrrrkkrrrrrrk",
		"krrrrrrrrrrrrrrk",
		"krrrrrrrrrrrrrrk",
		".krrrrrrrrrrrrk.",
		"..krrrrrrrrrrk..",
		"...krrrrrrrrk...",
		"....krrrrrrk....",
		".....krrrrk.....",
		"......krrk......",
		".......kk.......",
		"................",
		"................",
	]},
	"gg": {"label": "GG", "art": [
		"................",
		"................",
		".kkkkkkkkkkkkkk.",
		".kggggggggggggk.",
		".kggwwwgggwwwgk.",
		".kgwgggggwggggk.",
		".kgwgwwggwgwwgk.",
		".kgwggwggwggwgk.",
		".kggwwwgggwwwgk.",
		".kggggggggggggk.",
		".kkkkkkkkkkkkkk.",
		"...kgk..........",
		"...kk...........",
		"................",
		"................",
		"................",
	]},
	"alev": {"label": "Alev", "plus": true, "art": [
		"........k.......",
		".......krk......",
		"......krrk......",
		".....krrrk..k...",
		"..k..krrrrkkrk..",
		".krk.krrorrkrrk.",
		".krrkrrooorrrrk.",
		"krrrrrrooyorrrrk",
		"krrroorooyyorrrk",
		"krroooyoyyyoorrk",
		"krrooyyyyyyyorrk",
		"krroyyyywyyyoork",
		".krooyywwwyyork.",
		".kroooywwwyoork.",
		"..kkrooyyyorkk..",
		"....kkkkkkkk....",
	]},
	"kupa": {"label": "Kupa", "plus": true, "art": [
		"................",
		"..kkkkkkkkkkkk..",
		".kkyywyyyyyookk.",
		"k.kyywyyyyyook.k",
		"k.kyywyyyyyook.k",
		"k.kyywyyyyyook.k",
		".kkyywyyyyyookk.",
		"..kkyywyyyokk...",
		"....kyyyyook....",
		".....kyyook.....",
		"......kyok......",
		"......kyok......",
		"....kkyyookk....",
		"...knnnnnnnnk...",
		"...kkkkkkkkkk...",
		"................",
	]},
	"yildizgoz": {"label": "Yıldız Göz", "plus": true, "face": {
		4: "    r      r    ",
		5: "  rrrrr  rrrrr  ",
		6: "   rrr    rrr   ",
		7: "   r r    r r   ",
		9: "    kkkkkkkk    ",
		10: "    kddppddk    ",
		11: "     kkkkkk     ",
	}},
	"uyku": {"label": "Uyku", "plus": true, "face": {
		0: "           bbbb ",
		1: "             b  ",
		2: "            b   ",
		3: "           bbbb ",
		6: "   kkk    kkk   ",
		9: "       kk       ",
		10: "       kk       ",
	}},
	"saskin": {"label": "Şaşkın", "plus": true, "face": {
		4: "   www    www   ",
		5: "   wkw    wkw   ",
		6: "   wkw    wkw   ",
		7: "   www    www   ",
		9: "      kkkk      ",
		10: "      kddk      ",
		11: "      kddk      ",
		12: "      kkkk      ",
	}},
}

const ICONS := {
	"gem": [
		"..kkkkkkkk..",
		".kcwccccbbk.",
		"kcccccccbbbk",
		"kkkkkkkkkkkk",
		".kcccccbbbk.",
		"..kcccbbbk..",
		"...kccbbk...",
		"....kcbk....",
		".....kk.....",
	],
	"bolt": [
		".....kkkk...",
		"....kyyyk...",
		"...kyyyk....",
		"..kyyyk.....",
		".kyyyykkkk..",
		"..kkkyyyyk..",
		"....kyyyk...",
		"...kyyyk....",
		"..kyyk......",
		".kyk........",
		"kk..........",
	],
	"coin": [
		"...kkkkkk...",
		".kkllggggkk.",
		".klgggggggk.",
		"klggkgggkggk",
		"klggkgggkggk",
		"kggggggggggk",
		"kggkgggggkgk",
		"kgggkkkkkggk",
		".kggggggggk.",
		".kkggggggkk.",
		"...kkkkkk...",
	],
	"star": [
		".....kk.....",
		"....kyyk....",
		"....kyyk....",
		"kkkkyyyykkkk",
		"kyyyyyyyyyyk",
		".kyyyyyyyyk.",
		"..kyyyyyyk..",
		"..kyyyyyyk..",
		".kyyykkyyyk.",
		".kyyk..kyyk.",
		"kyk......kyk",
		"kk........kk",
	],
	"chest": [
		".kkkkkkkkkk.",
		"knnnnnnnnnnk",
		"knmnnnnnnmnk",
		"kkkkkyykkkkk",
		"knnnkyyknnnk",
		"knmnnkknnmnk",
		"knnnnnnnnnnk",
		"knmnnnnnnmnk",
		"kkkkkkkkkkkk",
	],
	"house": [
		".....kk.....",
		"....krrk....",
		"...krrrrk...",
		"..krrrrrrk..",
		".krrrrrrrrk.",
		"kkkkkkkkkkkk",
		".kwwwwwwwwk.",
		".kwckwwnnwk.",
		".kwkkwwnnwk.",
		".kwwwwwnnwk.",
		".kkkkkkkkkk.",
	],
	"trophy": [
		".kkkkkkkkkk.",
		"kkyyyyyyyykk",
		"kykyyyyyykyk",
		"kykyyyyyykyk",
		".kkyyyyyykk.",
		"...kyyyyk...",
		"....kyyk....",
		".....kk.....",
		"....kyyk....",
		"...kkkkkk...",
		"...kooook...",
		"...kkkkkk...",
	],
	"alien": [
		".pp........pp.",
		".pp........pp.",
		"..k........k..",
		"..kkkkkkkkkk..",
		".kggggggggggk.",
		"kggggggggggggk",
		"kggkkggggkkggk",
		"kggkwggggkwggk",
		"kggggggggggggk",
		"kgppggkkggppgk",
		"kggggkggkggggk",
		".kggggggggggk.",
		"..kkkkkkkkkk..",
	],
	"jump": [
		".....kk.....",
		"....kwwk....",
		"...kwwwwk...",
		"..kwwwwwwk..",
		".kwwwwwwwwk.",
		"kkkkwwwwkkkk",
		"...kwwwwk...",
		"...kwwwwk...",
		"...kwwwwk...",
		"...kkkkkk...",
		"............",
		"..kkkkkkkk..",
		"..kssssssk..",
		"..kkkkkkkk..",
	],
	"spear": [
		".........kkk",
		"........kssk",
		".......kswsk",
		"......ksssk.",
		".....knkkk..",
		"....knnk....",
		"...knnk.....",
		"..kwnk......",
		".knnk.......",
		"knnk........",
		"kkk.........",
	],
	"swords": [
		"kk........kk",
		"kwk......kwk",
		".kwk....kwk.",
		"..kwk..kwk..",
		"...kwkkwk...",
		"....kwwk....",
		"....kwwk....",
		"...kwkkwk...",
		"..knk..knk..",
		".kyyk..kyyk.",
		"kyyk....kyyk",
		"kk........kk",
	],
}

static var _cache := {}


static func _texture(rows: Array, tint := "") -> ImageTexture:
	var h := rows.size()
	var w := 0
	for r in rows:
		w = max(w, r.length())
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		var row: String = rows[y]
		for x in row.length():
			var ch := row[x]
			if tint != "" and ch == "y":
				ch = tint
			if PALETTE.has(ch):
				img.set_pixel(x, y, PALETTE[ch])
	return ImageTexture.create_from_image(img)


static func icon(name: String) -> ImageTexture:
	if not _cache.has(name):
		_cache[name] = _texture(ICONS[name])
	return _cache[name]


## Yalnız Plus üyelerinin emote'ları.
static func plus_emotes() -> Array:
	return EMOTES.keys().filter(func(e): return EMOTES[e].get("plus", false))


static func has_emote(name: String) -> bool:
	return EMOTES.has(name)


static func emote(name: String) -> ImageTexture:
	var key := "emote_" + name
	if not _cache.has(key):
		var e: Dictionary = EMOTES[name]
		var rows: Array
		if e.has("art"):
			rows = e.art
		else:
			rows = FACE.duplicate()
			var over: Dictionary = e.face
			for y in over:
				var base: String = rows[y]
				var ov: String = over[y]
				var out := ""
				for x in base.length():
					out += ov[x] if x < ov.length() and ov[x] != " " else base[x]
				rows[y] = out
		_cache[key] = _texture(rows, e.get("tint", ""))
	return _cache[key]


## Keskin pikselli TextureRect.
static func rect(tex: Texture2D, px: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
