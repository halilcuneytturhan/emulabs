extends SceneTree
## Ortak maç denemesi: aynı oyunun 2-4 kopyası ("telefon") tek süreçte açılır, aralarındaki haberler
## JSON'a çevrilip gecikmeyle taşınır. Herkes aynı sonucu görmeli, karakterler yerinde durmalı.
## Çalıştırma: godot --headless --fixed-fps 60 --path . --script res://tests/net_tests.gd
##   NET_SEED=3  başka rastgelelik
##   NET_ONLY=futbol,ip   yalnız bu oyunlar     NET_N=2,4   kişi sayıları     NET_DROP=1  biri yarıda ayrılır

const LAG := 5   ## kare (83 ms)

var checks := 0
var failed := 0
var _mail: Array = []   ## {at, from, ev, d}
var _frame := 0
var _games: Array = []
var _nets: Array = []
var _sent := 0
var _gone := {}


func _init() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL: ", what)


func _run() -> void:
	Profile.load_data()
	Profile.play_level = 1
	var main = load("res://scripts/main.gd")
	var only := OS.get_environment("NET_ONLY")
	var sizes: Array = Array((OS.get_environment("NET_N") if OS.get_environment("NET_N") != "" else "2,4").split(",")).map(func(x): return int(x))
	for g in MiniGames.LIST:
		if only != "" and not only.split(",").has(g.id):
			continue
		for n in sizes:
			if MiniGames.fits(g.id, n):
				await _play(main, g.id, n)
	printerr("ORTAK MAÇ: %d kontrol, %d hata" % [checks, failed])
	for i in 200:   # oyunların zamanlayıcıları bitsin, kapanış takılmasın
		await physics_frame
	quit(1 if failed > 0 else 0)


func _make(main, id: String, n: int, me: int, bots: int) -> Node:
	var m := NetMatch.new()
	for i in n:
		var l: Dictionary = (Plush.LOOKS[i] as Dictionary).duplicate()
		l.name = "Oyuncu%d" % i
		m.roster.append({"id": "p%d" % i, "look": l, "bot": i >= n - bots})
	m.me = me
	m.start_round(int(OS.get_environment("NET_SEED")), MiniGames.TEAM_MODES.has(id))
	m.send = func(ev: String, d: Dictionary):
		_sent += 1
		_mail.append({"at": _frame + LAG, "from": me, "ev": ev, "d": JSON.stringify(d)})
	_nets.append(m)
	var g
	if MiniGames.DUEL_MODES.has(id):
		g = main.DUEL.new()
		g.mode = id
		g.enemy_look = m.looks()[1]
	else:
		g = main.GAMES[id].new()
		g.game_id = id
		g.rival_look = m.looks()[1]
	g.player_look = m.looks()[0]
	g.net = m
	g.party = true
	g.autopilot = true
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(vp)
	vp.add_child(g)
	return g


func _bodies(g) -> Array:
	return g._net_bodies() if g is MiniGame else [g.player, g.enemy]


func _over(g) -> bool:
	return not g._net_final.is_empty()


func _play(main, id: String, n: int) -> void:
	var drop := OS.get_environment("NET_DROP") != ""
	_games.clear()
	_nets.clear()
	_mail.clear()
	_gone.clear()
	_sent = 0
	_frame = 0
	var bots := 1 if n == 4 else 0   # dörtlüde biri eklenmiş bot
	for me in n - bots:
		_games.append(_make(main, id, n, me, bots))
	var err := 0.0
	var worst := 0.0
	var samples := 0
	var limit := 60 * 260
	while _frame < limit:
		await physics_frame
		_frame += 1
		var late := []
		for m in _mail.duplicate():
			if m.at <= _frame:
				_mail.erase(m)
				for k in _nets.size():
					if k != m.from and not _gone.has(k):
						_nets[k].feed("p%d" % m.from, m.ev, JSON.parse_string(m.d))
		if drop and _frame == 60 * 12:
			_gone[0] = true
			_games[0].get_parent().queue_free()
			for k in range(1, _nets.size()):
				_nets[k].feed("p0", "bye", {})
		# Herkesin kendi karakteri, başkasının ekranında aynı yerde mi?
		if _frame % 29 == 0:   # gol aralığı 30'un katı olunca hep yeniden doğuş anı ölçülüyordu
			for a in _games.size():
				if _gone.has(a) or not _games[a].has_method("_net_got"):
					continue
				var mine: Array = _bodies(_games[a])
				if mine.is_empty() or not is_instance_valid(mine[0]) or not mine[0].alive:
					continue
				for b in _games.size():
					if b == a or _gone.has(b):
						continue
					var there: Array = _bodies(_games[b])
					var i: int = _nets[b].local(a)
					if is_instance_valid(there[i]) and there[i].alive:
						var p: Vector3 = _nets[b].turn(there[i].center())
						var d: float = p.distance_to(_nets[a].turn(mine[0].center()))
						err += d
						worst = maxf(worst, d)
						samples += 1
		var live := range(_games.size()).filter(func(k): return not _gone.has(k))
		if live.all(func(k): return _over(_games[k])):
			break
	var alive := range(_games.size()).filter(func(k): return not _gone.has(k))
	var finals := alive.map(func(k): return _games[k]._net_final.map(func(x): return float(x)))
	var tag := "%s %dk" % [id, n]
	for k in alive:
		check(_over(_games[k]), "%s: telefon %d bitmedi" % [tag, k])
	if not (drop and n == 2):
		for f in finals:
			check(JSON.stringify(f) == JSON.stringify(finals[0]), "%s: sonuçlar farklı %s" % [tag, finals])
	var mean := err / maxf(1.0, samples)
	check(mean < 1.2, "%s: karakterler kayık %.2f m" % [tag, mean])
	printerr("%-14s %3d sn  sonuç %s  kayma %.2f (en çok %.1f)  mesaj/sn %.0f" % [tag, _frame / 60, finals[0] if finals else [], mean, worst, _sent / (_frame / 60.0)])
	for k in alive:
		_games[k].get_parent().queue_free()
	for i in 3:
		await physics_frame
