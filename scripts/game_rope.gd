extends MiniGame
## İP ATLAMA: iki yün direk arasında dönen boncuklu ip. İp yere değdiği anda
## havada olmayan takılır ve savrulur. İp gittikçe hızlanır; son kalan kazanır.

const POST_X := 7.0
const H0 := 1.55           # direklerin ip yüksekliği
const AMP := 1.5           # ipin salınım genliği (alt nokta yerden 0.05)
const SEGMENTS := 28
const HOP_SPEED := 5.4     # zıplama hızı (havada ~1.1 sn)
const LANE_Z := 0.8

var fighters: Array[Fighter] = []
var _out: Array = []
var _theta := 0.0
var _t := 0.0
var _passes := 0
var _beads: Array[MeshInstance3D] = []
var _ai := {}
var _count_label: Label3D


func _init() -> void:
	title = "İp Atlama"
	hint = "İp yere inerken ZIPLA'ya bas! İp her turda hızlanır."
	time_limit = 70.0
	_tie_wins = true


func _build_world() -> void:
	solid(Vector3(0, -0.5, 0), Vector3(18.0, 1.0, 9.0), Plush.wool(Color(0.4, 0.76, 0.42), 4.0, 0.25, 0.4))
	# Atlama şeridi
	Plush.add_mesh(self, Plush.box(Vector3(14.0, 0.02, 2.0)), Plush.wool(Color(1.0, 0.78, 0.35), 6.0), Vector3(0, 0.012, 0))
	for s in [-1.0, 1.0]:
		Plush.add_mesh(self, Plush.box(Vector3(14.0, 0.03, 0.08)), Plush.flat(Color.WHITE, 0.8), Vector3(0, 0.02, s * 1.0))
	Plush.add_mesh(self, Plush.cylinder(70.0, 1.0), Plush.wool(Color(0.36, 0.68, 0.4), 3.0, 0.2, 0.3), Vector3(0, -2.2, 0))
	# Direkler
	for s in [-1.0, 1.0]:
		var x: float = s * (POST_X + 0.3)
		Plush.add_mesh(self, Plush.cylinder(0.45, 2.1), Plush.wool(Color(1.0, 0.62, 0.72), 8.0, 0.4), Vector3(x, 1.05, 0))
		Plush.add_mesh(self, Plush.sphere(0.6), Plush.wool(Color(1.0, 0.85, 0.4), 8.0, 0.4), Vector3(x, 2.15, 0))
		Plush.add_mesh(self, Plush.cylinder(1.0, 0.25), Plush.wool(Color(1.0, 0.62, 0.72), 8.0, 0.4), Vector3(x, 0.12, 0))
		post(Vector3(x, 0, 0), 0.45, 2.6)
	# Şeritten çıkıp ipten kaçılamaz
	fence_rect(POST_X - 0.4, 1.6)
	# Seyirci dekoru
	for i in 5:
		windmill(Vector3(-24 + i * 12.0, -1.5, -22), [Color(1, 0.6, 0.7), Color(0.6, 0.8, 1), Color(1, 0.85, 0.4)][i % 3], 1.3)
	clouds(8, 40.0, 12.0)
	# İp boncukları
	var cols := [Color(1, 0.45, 0.5), Color(1, 0.9, 0.5), Color(0.5, 0.8, 1)]
	for i in SEGMENTS + 1:
		var m := MeshInstance3D.new()
		m.mesh = Lod.of(Plush.sphere(0.17))
		m.material_override = Plush.wool(cols[i % 3], 18.0, 0.3, 0.4)
		add_child(m)
		_beads.append(m)
	_place_rope()
	_count_label = floor_label("", Vector3(0, 4.6, 0), UI.GOLD, 72)


func _amp(x: float) -> float:
	return AMP * cos(PI * x / (2.0 * (POST_X + 0.3)))


func _place_rope() -> void:
	var c := cos(_theta)
	var sn := sin(_theta)
	for i in _beads.size():
		var x := lerpf(-POST_X - 0.3, POST_X + 0.3, float(i) / SEGMENTS)
		var a := _amp(x)
		_beads[i].position = Vector3(x, H0 + a * c, a * sn)


func _start() -> void:
	var looks := other_looks(4)
	var xs := [-4.5, -1.5, 1.5, 4.5]
	if net == null:
		xs.shuffle()
	for i in crowd(4):
		var x: float = xs[seat(i)]
		var f := spawn_fighter(looks[i], Vector3(x, 1.4, (seat(i) - 1.5) * 0.3), Vector3.BACK)
		f.face_dir = Vector3.BACK
		fighters.append(f)
		name_tag(f)
		_ai[f] = {"home": x, "jump_at": _rng.randf_range(0.28, 0.6), "armed": true, "skip": false}
	hud.set_action("")
	_update_score()


func _on_jump() -> void:
	_hop(fighters[0])


func _emote(e: String) -> void:
	fighters[0].show_emote(e)


func _hop(f: Fighter) -> void:
	if f.grounded and not _out.has(f):
		f.torso.linear_velocity.y = HOP_SPEED
		Sfx.play("click", -8.0, 1.4)


func _camera_target() -> Vector3:
	return Vector3(0, 1.4, 0)


func _camera_offset() -> Vector3:
	return Vector3(0, 4.2, 11.5)


func _alive() -> Array:
	var a: Array = []
	for f in fighters:
		if not _out.has(f):
			a.append(f)
	return a


func _update_score() -> void:
	var left := _alive().size()
	hud.set_stats("KALAN", "%d/%d" % [left, fighters.size()], "İP HIZI", "%.1f" % (1.0 / _period() * 2.0))


func _period() -> float:
	return clampf(2.1 - _t * 0.022, 1.15, 2.1)


func _tick(delta: float) -> void:
	spin_decor(delta)
	if phase != Phase.PLAY:
		for f in fighters:
			f.move_input = Vector3.ZERO
		_place_rope()
		return
	_t += delta
	var omega := TAU / _period() * _catch_up
	var prev := fposmod(_theta, TAU)
	_theta += omega * delta
	var cur := fposmod(_theta, TAU)
	_place_rope()
	# Hareket: oyuncu serbest, botlar yerinde kalır
	for f in fighters:
		if _out.has(f):
			continue
		if f.puppet:
			continue
		if f == fighters[0] and not autopilot:
			f.move_input = player_move()
		else:
			f.move_input = Vector3(clampf((_home_x(f) - f.center().x) * 0.8, -0.6, 0.6), 0, 0)
		# Şeritte tut (z)
		f.torso.apply_central_force(Vector3(0, 0, -f.center().z * 160.0))
		if f.center().x > POST_X - 0.6 or f.center().x < -POST_X + 0.6:
			f.torso.apply_central_force(Vector3(-signf(f.center().x) * 200.0, 0, 0))
	# Botlar: ip yere inmeden hemen önce zıplar
	var ttb := fposmod(PI - cur, TAU) / omega
	for f in fighters:
		if _out.has(f) or f.puppet or (f == fighters[0] and not autopilot):
			continue
		var st: Dictionary = _ai[f]
		if st.armed and ttb < st.jump_at and ttb > 0.1:
			st.armed = false
			if not st.skip:
				_hop(f)
		elif not st.armed and ttb > 0.9:
			# Yeni tur: zamanlama ve hata payı yenilenir
			st.armed = true
			st.jump_at = _rng.randf_range(0.3, 0.62)
			st.skip = _rng.randf() < clampf((_passes - 3) * 0.045, 0.0, 0.55) * Profile.bot(1.7, 1.0, 0.5)
	# İp yere değdi mi? (θ = π geçişi)
	if prev < PI and cur >= PI:
		_passes += 1
		_ground_pass()
	_update_score()


func _home_x(f: Fighter) -> float:
	return _ai[f].home


var _catch_up := 1.0   ## ipin dönüşünü baş telefonla eşitleyen hız katsayısı


func _net_world() -> Variant:
	return [_t, _theta]


func _net_apply(w: Variant) -> void:
	_t = float(w[0])
	_catch_up = 1.0 + clampf((float(w[1]) - _theta) * 0.5, -0.3, 0.3)


## Herkes takıldığını kendi ekranında görür ve baş telefona bildirir.
func _net_event(r: int, ev: String, _d: Dictionary) -> void:
	var f := fighters[clampi(net.local(r), 0, fighters.size() - 1)]
	if ev == "trip" and is_boss() and not _out.has(f):
		_trip(f)


func _ground_pass() -> void:
	Sfx.play("pop", -14.0, 0.7)
	var hit: Array = []
	for f in fighters:
		if _out.has(f) or f.puppet:
			continue
		var feet: float = f.center().y - Fighter.STAND_HEIGHT
		var rope_y := H0 - _amp(f.center().x)
		if feet < rope_y + 0.12 and absf(f.center().z) < 1.3:
			hit.append(f)
	for f in hit:
		_trip(f)
		if net and not is_boss():
			net.say("trip")
	if not hit.is_empty():
		_check_end()


func _trip(f: Fighter) -> void:
	_out.append(f)
	var side := signf(f.center().z) if absf(f.center().z) > 0.05 else 1.0
	f.knock_out(Vector3(0.2, 0.3, side).normalized())
	burst(f.center(), f.look.color, 18, 5.0)
	hud.toast("İpe takıldın!" if f == fighters[0] else Tr.t("%s ipe takıldı!") % f.look.name)
	shake(0.25 if f == fighters[0] else 0.1)
	_update_score()


func _check_end() -> void:
	if _alive().size() <= 1:
		var won := not _out.has(fighters[0])
		end_game(won, "SON ATLAYAN!" if won else "İPE TAKILDIN!")
	elif _out.has(fighters[0]):
		spectate("İPE TAKILDIN!")


func _time_up() -> void:
	end_game(not _out.has(fighters[0]), "SÜRE BİTTİ - AYAKTASIN!" if not _out.has(fighters[0]) else "")


## Madalya koşulları (minigames.gd INTRO).
func _medal_tier(won: bool) -> int:
	var r := survival_rank(fighters, _out)
	return Medals.tier([won and r == 1, elapsed() >= 15.0, _passes >= 5])
