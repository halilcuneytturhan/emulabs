class_name NetMatch
extends RefCounted
## Ortak oynanan maç. Herkes kendi karakterini kendi telefonunda oynatır ve konumunu yollar;
## odadaki bir telefon ("baş") botları, topu, puanı ve bitişi yönetir, diğerleri onun dediğini gösterir.
## Her telefonda 0. yer o telefonun sahibidir; "seat" ise herkeste aynı olan sıra numarasıdır.

signal got(from: int, ev: String, d: Dictionary)

const RATE := 0.1            ## konum gönderme aralığı (sn), doğrudan bağlıyken
const RATE_SERVER := 0.17    ## sunucudan geçerken: mesaj sınırı için daha seyrek
const READY_WAIT := 20.0     ## en çok bu kadar beklenir, sonra oyun başlar

var roster: Array = []       ## [{id, look, bot}] herkeste aynı sıra
var me := 0
var boss := 0
var round_i := 0
var seed := 0
var room_id := ""           ## her odada başka rastgelelik (avcı hep aynı kişi olmasın)
var teams := false           ## takımlı oyun: çift sıralar mavi, tekler kırmızı
var order: Array = []        ## yerel sıra -> roster sırası
var send := Callable()       ## (ev, veri)
var seen := {}               ## roster sırası -> son duyulan an
var left := {}               ## roster sırası -> ayrıldı
var points: Array = []       ## roster sırasına göre parti puanı
var broken := false          ## bizim bağlantımız koptu
var gens := {}               ## ortak sıra -> kaçıncı doğuş (eski konum haberi yeni karakteri oynatmasın)
var linked := func() -> bool: return true   ## kendi bağlantımız ayakta mı
var direct := func() -> bool: return true   ## veri sunucudan geçmeden mi gidiyor
var _t := 0.0


func is_boss() -> bool:
	return me == boss


func start_round(i: int, p_teams: bool) -> void:
	round_i = i
	teams = p_teams
	seed = hash("%s/%d/%s" % [room_id, i, ",".join(roster.map(func(p): return str(p.id)))])
	gens.clear()
	order = [me]
	for same in [true, false]:
		for r in roster.size():
			if r != me and (r % 2 == me % 2) == same and teams:
				order.append(r)
	if not teams:
		for r in roster.size():
			if r != me:
				order.append(r)
	for r in roster.size():
		seen[r] = Net.now()


func team(r: int) -> int:
	return r % 2


## Takımlı oyunda herkes kendini solda görür: kırmızı takımın sahası 180 derece döner.
func flipped() -> bool:
	return teams and me % 2 == 1


func turn(v: Vector3) -> Vector3:
	return Vector3(-v.x, v.y, -v.z) if flipped() else v


## Yerel sıra <-> ortak sıra. Kadro dışındakiler (avcı, oyuncak peluşlar) herkeste aynı sıradadır.
func seat(i: int) -> int:
	return order[i] if i < order.size() else i


func local(r: int) -> int:
	return order.find(r) if r < order.size() else r


func is_bot(r: int) -> bool:
	return r >= roster.size() or roster[r].bot


## Bu karakteri bu telefon mu oynatıyor?
func mine(i: int) -> bool:
	var r := seat(i)
	return r == me or (is_boss() and is_bot(r))


func looks() -> Array:
	return order.map(func(r): return roster[r].look)


func say(ev: String, d := {}) -> void:
	d["#"] = round_i
	if send.is_valid():
		send.call(ev, d)


func feed(id: String, ev: String, d: Dictionary) -> void:
	for r in roster.size():
		if str(roster[r].id) == id:
			seen[r] = Net.now()
			if ev == "bye":
				left[r] = true
			elif int(d.get("#", -1)) == round_i:
				got.emit(r, ev, d)
			return


func silent(r: int) -> float:
	return INF if left.has(r) else Net.now() - float(seen.get(r, 0.0))


func humans() -> int:
	return roster.filter(func(p): return not p.bot).size()


## Bir oyunun sonucunu parti puanına çevirir: 1. 3, 2. 2, 3. 1 puan (takımda kazanan 3, kaybeden 1).
func add_points(scores: Array) -> void:
	while points.size() < roster.size():
		points.append(0)
	for r in mini(scores.size(), roster.size()):
		var rank := 1
		for o in scores.size():
			if float(scores[o]) > float(scores[r]) and not (teams and team(o) == team(r)):
				rank += 1
		points[r] += (3 if rank == 1 else 1) if teams else maxi(0, 4 - rank)


## Parti sıralaması: roster sıraları, en çok puanlı başta.
func standing() -> Array:
	var out := range(roster.size())
	out.sort_custom(func(a, b):
		var pa := _score_of(a)
		var pb := _score_of(b)
		return pa > pb if pa != pb else (a == me or (b != me and a < b)))   # eşitlikte herkes kendini önde görür
	return out


## Ayrılan oyuncu sona düşer.
func _score_of(r: int) -> int:
	return -1 if left.has(r) else (points[r] if r < points.size() else 0)


## Benim sıram; eşit puanlılar aynı sırayı paylaşır.
func place() -> int:
	return 1 + range(roster.size()).filter(func(r): return _score_of(r) > _score_of(me)).size()


func due(delta: float) -> bool:
	_t -= delta
	if _t > 0.0:
		return false
	_t = RATE if direct.call() else RATE_SERVER
	return true


## Vector3 <-> kısa liste (2 ondalık)
func v_out(v: Vector3) -> Array:
	v = turn(v)
	return [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]


func v_in(a: Variant, at := 0) -> Vector3:
	if not (a is Array) or a.size() < at + 3:
		return Vector3.ZERO
	return turn(Vector3(float(a[at]), float(a[at + 1]), float(a[at + 2])))


## Bu telefonun oynattığı karakterlerin konumu.
func pack(bodies: Array) -> Array:
	var out := []
	for i in bodies.size():
		var f = bodies[i]
		if not mine(i) or not is_instance_valid(f) or not f.alive:
			continue
		var d := turn(f.face_dir)
		out.append([seat(i)] + v_out(f.center()) + v_out(f.velocity()) +
			[snappedf(atan2(d.x, d.z), 0.01), (1 if f.grounded else 0) | (2 if f.stun > 0.0 else 0), gens.get(seat(i), 0)])
	return out


func apply(rows: Variant, bodies: Array) -> void:
	if not (rows is Array):
		return
	for row in rows:
		if not (row is Array) or row.size() < 10:
			continue
		var i := local(int(row[0]))
		if i < 0 or i >= bodies.size() or mine(i) or not is_instance_valid(bodies[i]):
			continue
		if int(row[9]) != int(gens.get(int(row[0]), 0)):
			continue
		var yaw := float(row[7])
		bodies[i].net_feed(v_in(row, 1), v_in(row, 4), turn(Vector3(sin(yaw), 0, cos(yaw))), int(row[8]))


## Oda bilgisinden kadro. Aynı adlar ayrılır, engellenen ad gizlenir; botlar sona eklenir.
static func build(room: Dictionary, bots: int, outfits: Dictionary) -> NetMatch:
	var m := NetMatch.new()
	m.room_id = str(room.get("id", ""))
	var used := {}
	for p in room.get("players", []):
		var id := str(p.get("id", ""))
		var mine_ := id == Online.uid()
		var idx := clampi(int(p.get("look", 0)), 0, Plush.LOOKS.size() - 1)
		var look: Dictionary = Plush.player_look(idx) if mine_ else (Plush.LOOKS[idx] as Dictionary).duplicate()
		if not mine_:
			look["outfit"] = clean_outfit(outfits.get(id, {}))
			look["plus"] = _has_plus(outfits.get(id, {}))
		look.name = _free_name(Online.display_name(id, str(p.get("name", "?"))), used)
		if mine_:
			m.me = m.roster.size()
		if id == str(room.get("host", "")):
			m.boss = m.roster.size()
		m.roster.append({"id": id, "look": look, "bot": false})
	for l in bot_looks(room.get("players", []), bots):
		var look: Dictionary = (l as Dictionary).duplicate()
		look.name = _free_name(l.name, used)
		m.roster.append({"id": "bot%d" % m.roster.size(), "look": look, "bot": true})
	m.order = range(m.roster.size())
	return m


## Eklenen botların peluşları: odadakilerin seçmediği ilk karakterler (herkeste aynı).
static func bot_looks(players: Array, n: int) -> Array:
	var taken := players.map(func(p): return int(p.get("look", 0)))
	var out: Array = []
	for i in Plush.LOOKS.size():
		if out.size() < mini(n, 4 - players.size()) and not taken.has(i):
			out.append(Plush.LOOKS[i])
	return out


static func _free_name(n: String, used: Dictionary) -> String:
	var out := n if n != "" else "Emuci"
	var k := 2
	while used.has(out):
		out = "%s %d" % [n, k]
		k += 1
	used[out] = true
	return out


static func _has_plus(o: Variant) -> bool:
	return o is Dictionary and o.get("plus") is bool and o.plus


## Başka telefondan gelen kıyafet: yalnız mağazada olan ürünler.
static func clean_outfit(o: Variant) -> Dictionary:
	var out := {}
	if o is Dictionary:
		for slot in o:
			var it := Shop.item(str(o[slot]))
			if it.get("plus", false) and not _has_plus(o):
				continue
			if not it.is_empty() and it.get("slot", "") == str(slot):
				out[str(slot)] = str(o[slot])
	return out
