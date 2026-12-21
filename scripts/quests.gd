class_name Quests
extends RefCounted
## GÜNLÜK GÖREVLER: her gün üç görev (kolay, orta, zor). Hepsi botlarla ve internetsiz yapılabilir.
## Ödülü Profile.DAILY_EARN_CAP'e sayılmaz ama o sınır görevlerin payı kadar düşüktür: günlük toplam aynı.

const REWARD := [15, 20, 25]
const ALL := {
	"play": ["3 oyun oyna", 3],
	"diff": ["3 farklı oyun oyna", 3],
	"party": ["1 parti bitir", 1],
	"medal": ["2 madalya kazan", 2],
	"win": ["1 oyun kazan", 1],
	"top2": ["Partide ilk 2'ye gir", 1],
	"gold": ["1 altın madalya kazan", 1],
	"win2": ["2 oyun kazan", 2],
	"game": ["%s oyununda madalya kazan", 1],
}
## Aynı güne birbirini tekrar eden görev düşmesin diye üçlüler elle seçildi.
const DAYS := [
	["play", "medal", "gold"], ["diff", "win", "game"], ["party", "medal", "win2"],
	["play", "top2", "game"], ["diff", "medal", "win2"], ["party", "win", "gold"],
]


static func _no(day: String) -> int:
	return int(Time.get_unix_time_from_datetime_string(day + "T00:00:00") / 86400)


static func game_of(day: String) -> String:
	return MiniGames.LIST[posmod(_no(day) * 7, MiniGames.LIST.size())].id


static func ids(day: String) -> Array:
	return DAYS[posmod(_no(day), DAYS.size())]


## Gün değiştiyse sayaçlar sıfırlanır; dünden alınmamış ödül kaybolmaz, elmasa eklenir.
static func _roll(day: String) -> void:
	if Profile.quest_day == day:
		return
	if Profile.quest_day != "":
		for i in 3:
			if _ready(i, Profile.quest_day):
				Profile.diamonds += REWARD[i]
	Profile.quest_day = day
	Profile.quest_n = {}
	Profile.quest_seen = []
	Profile.quest_got = []
	Profile.save()


static func _ready(i: int, day: String) -> bool:
	var id: String = ids(day)[i]
	return not Profile.quest_got.has(id) and int(Profile.quest_n.get(id, 0)) >= int(ALL[id][1])


## Bugünün görevleri: {text, n, goal, reward, ready, got}
static func today(day := Time.get_date_string_from_system()) -> Array:
	_roll(day)
	var out := []
	for i in 3:
		var id: String = ids(day)[i]
		var text := Tr.t(ALL[id][0])
		if id == "game":
			text = text % Tr.t(MiniGames.info(game_of(day)).name)
		out.append({"text": text, "n": mini(int(Profile.quest_n.get(id, 0)), int(ALL[id][1])), "goal": int(ALL[id][1]),
			"reward": REWARD[i], "ready": _ready(i, day), "got": Profile.quest_got.has(id)})
	return out


## Bir oyun bitti. Bu oyunla görev tamamlandıysa true.
static func on_game(game_id: String, won: bool, medal: int, day := Time.get_date_string_from_system()) -> bool:
	_roll(day)
	var add := ["play"]
	if not Profile.quest_seen.has(game_id):
		Profile.quest_seen.append(game_id)
		add.append("diff")
	if won:
		add.append_array(["win", "win2"])
	if medal >= 0:
		add.append("medal")
		if game_id == game_of(day):
			add.append("game")
	if medal == 0:
		add.append("gold")
	return _count(add, day)


static func on_party(place: int, day := Time.get_date_string_from_system()) -> bool:
	_roll(day)
	return _count(["party", "top2"] if place <= 2 else ["party"], day)


static func _count(add: Array, day: String) -> bool:
	var before := range(3).filter(func(i): return _ready(i, day)).size()
	for id in add:
		Profile.quest_n[id] = int(Profile.quest_n.get(id, 0)) + 1
	Profile.save()
	return range(3).filter(func(i): return _ready(i, day)).size() > before


## Ödülü verir; hazır değilse ya da alındıysa 0.
static func claim(i: int, day := Time.get_date_string_from_system()) -> int:
	_roll(day)
	if not _ready(i, day):
		return 0
	Profile.quest_got.append(ids(day)[i])
	Profile.add_diamonds(REWARD[i])
	return REWARD[i]
