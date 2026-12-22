class_name Medals
extends RefCounted
## Madalya: her oyunun üç koşulu (minigames.gd INTRO[id][3]) oyun sonunda
## kontrol edilir. 0 altın, 1 gümüş, 2 bronz, -1 yok. Ödül MEDAL_REWARD'dan.

const NAMES := ["ALTIN", "GÜMÜŞ", "BRONZ"]
const COLORS := [Color(1.0, 0.8, 0.25), Color(0.8, 0.84, 0.9), Color(0.85, 0.55, 0.3)]


static var last_reward := 0   ## kazanılan son oyunun madalya elması (reklamla ikiye katlanabilir; kaybedende 0)


## İlk sağlanan koşulun seviyesi: tier([altın?, gümüş?, bronz?]).
static func tier(conds: Array) -> int:
	for i in conds.size():
		if conds[i]:
			return i
	return -1


## Madalyayı verir: elmas ekler, en iyiyi kaydeder, HUD'a yazı döner.
static func grant(game_id: String, t: int, won := true) -> String:
	last_reward = 0
	if t < 0:
		return "Madalya yok"
	# Bu oyunda yeni rekor: tam ödül, sınırsız. Tekrar: küçük ödül, günlük sınıra sayılır.
	if t == 0:
		Native.gold()
	var rec := Profile.record_medal(game_id, t)
	var reward: int
	if rec:
		reward = MiniGames.MEDAL_REWARD[t]
		Profile.add_diamonds(reward)
	else:
		reward = Profile.earn_diamonds(MiniGames.MEDAL_REPEAT[t])
	last_reward = maxi(0, reward) if won else 0
	if reward <= 0:
		return Tr.t("%s MADALYA  ·  günlük elmas sınırı doldu") % Tr.t(NAMES[t])
	return Tr.t("%s MADALYA  +%d elmas%s") % [Tr.t(NAMES[t]), reward, "  ·  " + Tr.t("YENİ REKOR") if rec else ""]
