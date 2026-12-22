class_name Sfx
extends RefCounted
## Kodla sentezlenen kısa ses efektleri (dış dosya/lisans gerekmez) ve
## dokunsal titreşim. Ayarlardan kapatılabilir.

const RATE := 22050
static var _cache := {}
static var _players: Array[AudioStreamPlayer] = []
static var _next := 0
static var _music: AudioStreamPlayer
static var _music_on := false
static var _fade: Tween   ## tek geçiş: yarım kalan kısma/açma birbirini bozmasın


static func init(host: Node) -> void:
	_players.clear()
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		host.add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.process_mode = Node.PROCESS_MODE_ALWAYS
	_music.volume_db = -14.0
	host.add_child(_music)


## Fon müziği (tool/make_music.py ile üretilen döngüler): menüde "menu", çark/tanıtımda "hazir", oyunda "oyun".
## Müzik ayarı kapalıysa susar.
static var _track := "menu"
static var _streams := {}


static func music(on: bool, track := "menu") -> void:
	_music_on = on
	if not is_instance_valid(_music):
		return
	if _fade:
		_fade.kill()
		_fade = null
	if not on or not Profile.music:
		if _music.playing:
			_fade = _music.create_tween()
			_fade.tween_property(_music, "volume_db", -40.0, 0.5)
			_fade.tween_callback(_music.stop)
		return
	var vol := -14.0 if track == "menu" else -15.0
	if _music.playing and track == _track and is_equal_approx(_music.volume_db, vol):
		return
	if track != _track or _music.stream == null:
		_track = track
		if not _streams.has(track):
			var st = load("res://assets/audio/%s_loop.ogg" % track)
			if st is AudioStreamOggVorbis:
				st.loop = true
			_streams[track] = st
		_music.stop()
		_music.stream = _streams[track]
	if not _music.playing:
		_music.volume_db = -40.0
		_music.play()
	_fade = _music.create_tween()
	_fade.tween_property(_music, "volume_db", vol, 0.8)


## Ses ayarı değişince müziği ona uydur.
static func refresh_music() -> void:
	music(_music_on, _track)


static func play(name: String, volume_db := -6.0, pitch := 1.0) -> void:
	if not Profile.sound or _players.is_empty():
		return
	if not _cache.has(name):
		_cache[name] = _make(name)
	var p := _players[_next]
	if not is_instance_valid(p):
		return
	_next = (_next + 1) % _players.size()
	p.stream = _cache[name]
	p.volume_db = volume_db
	p.pitch_scale = pitch * randf_range(0.97, 1.03)
	p.play()


static func buzz(ms := 30) -> void:
	if Profile.vibrate:
		Input.vibrate_handheld(ms)


static func _make(name: String) -> AudioStreamWAV:
	var s := PackedFloat32Array()
	match name:
		"click":
			s = _tone(1100.0, 0.05, 0.0, 30.0)
		"pop":
			s = _mix(_noise(0.16, 18.0, 0.7), _tone(140.0, 0.18, -300.0, 14.0))
		"hit":
			s = _mix(_noise(0.08, 30.0, 0.5), _tone(220.0, 0.1, -600.0, 20.0))
		"throw":
			s = _noise(0.22, 8.0, 0.35, true)
		"beep":
			s = _tone(880.0, 0.12, 0.0, 12.0)
		"go":
			s = _tone(1320.0, 0.3, 0.0, 6.0)
		"coin":
			s = _tone(988.0, 0.07, 0.0, 10.0)
			s.append_array(_tone(1319.0, 0.18, 0.0, 9.0))
		"win":
			for f in [523.25, 659.25, 783.99, 1046.5]:
				s.append_array(_tone(f, 0.13, 0.0, 6.0))
			s.append_array(_tone(1046.5, 0.35, 0.0, 4.0))
		"lose":
			for f in [392.0, 349.23, 311.13]:
				s.append_array(_tone(f, 0.16, 0.0, 6.0))
			s.append_array(_tone(261.63, 0.4, -40.0, 4.0))
		"jingle":   # açılış: yumuşak çan arpeji
			for fr in [523.25, 659.25, 783.99]:
				s.append_array(_tone(fr, 0.11, 0.0, 9.0))
			var tail := _tone(1046.5, 0.7, 0.0, 3.5)
			var tail2 := _tone(1318.5, 0.7, 0.0, 4.5)
			for i in tail.size():
				tail[i] = tail[i] * 0.8 + tail2[i] * 0.3
			s.append_array(tail)
		"whoosh":
			s = _noise(0.3, 5.0, 0.3, true)
		"land":   # yumuşak peluş sesi
			s = _mix(_noise(0.09, 34.0, 0.35), _tone(95.0, 0.1, -200.0, 26.0))
		"hop":    # zıplama: kısa, yukarı kayan ses
			s = _tone(420.0, 0.09, 2600.0, 22.0)
		_:
			s = _tone(660.0, 0.08, 0.0, 20.0)
	var data := PackedByteArray()
	data.resize(s.size() * 2)
	for i in s.size():
		data.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


## Yumuşak "yuvarlak" ton (sinüs + biraz 2. harmonik), üstel sönüm.
static func _tone(freq: float, dur: float, slide: float, decay: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := maxf(40.0, freq + slide * t)
		ph += TAU * f / RATE
		var env := exp(-t * decay) * minf(1.0, t * 400.0)
		out[i] = (sin(ph) * 0.8 + sin(ph * 2.0) * 0.15) * env * 0.6
	return out


static func _noise(dur: float, decay: float, amp: float, swell := false) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var env := (sin(PI * t / dur) if swell else exp(-t * decay)) * minf(1.0, t * 300.0)
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.25)   # yumuşatılmış gürültü
		out[i] = lp * env * amp
	return out


static func _mix(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var n := maxi(a.size(), b.size())
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = (a[i] if i < a.size() else 0.0) + (b[i] if i < b.size() else 0.0)
	return out
