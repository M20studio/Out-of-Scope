extends Node
## Процедурный синтез и пул воспроизведения звуковых эффектов (Autoload: Sfx).

const MIX_RATE: int = 22050
const POOL_SIZE: int = 8

var _clips: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player_idx: int = 0
var _music_player: AudioStreamPlayer = null
var _music_volume_pct: float = 70.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_create_player_pool()
	_create_music_player()
	_bake_all_clips()


func set_music_volume(percent: float) -> void:
	_music_volume_pct = clampf(percent, 0.0, 100.0)
	if _music_player == null:
		return
	if _music_volume_pct <= 0.5:
		_music_player.volume_db = -80.0
	else:
		_music_player.volume_db = linear_to_db(_music_volume_pct / 100.0) - 4.0


func _create_music_player() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	add_child(_music_player)
	set_music_volume(_music_volume_pct)
	if ResourceLoader.exists("res://assets/audio/theme.mp3"):
		var stream: AudioStream = load("res://assets/audio/theme.mp3") as AudioStream
		if stream != null:
			if stream is AudioStreamMP3:
				(stream as AudioStreamMP3).loop = true
			_music_player.stream = stream
			_music_player.play()


func play(sound_name: String, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	if not _clips.has(sound_name):
		return
	var clip: AudioStreamWAV = _clips[sound_name] as AudioStreamWAV
	if clip == null:
		return
	var player: AudioStreamPlayer = _acquire_player()
	if player == null:
		return
	player.stream = clip
	player.volume_db = volume_db
	player.pitch_scale = maxf(pitch_scale, 0.05)
	player.play()


func play_blabla_gibberish() -> void:
	var idx: int = _rng.randi_range(0, 3)
	var pitch: float = _rng.randf_range(0.85, 1.35)
	play("blabla_" + str(idx), -2.0, pitch)


func _create_player_pool() -> void:
	for i: int in range(POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "SfxPlayer_" + str(i)
		add_child(player)
		_players.append(player)


func _acquire_player() -> AudioStreamPlayer:
	if _players.is_empty():
		return null
	for p: AudioStreamPlayer in _players:
		if not p.playing:
			return p
	var chosen: AudioStreamPlayer = _players[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % _players.size()
	return chosen


func _bake_all_clips() -> void:
	_clips["shot"] = _bake_shot()
	_clips["hit_target"] = _bake_hit_target()
	_clips["hit_civ"] = _bake_hit_civ()
	_clips["miss"] = _bake_miss()
	_clips["tracker_ping"] = _bake_tracker_ping()
	_clips["heartbeat"] = _bake_heartbeat()
	_clips["fly"] = _bake_fly()
	_clips["bee"] = _bake_bee()
	_clips["mosquito"] = _bake_mosquito()
	_clips["ringtone"] = _bake_ringtone()
	_clips["blabla_0"] = _bake_blabla(0)
	_clips["blabla_1"] = _bake_blabla(1)
	_clips["blabla_2"] = _bake_blabla(2)
	_clips["blabla_3"] = _bake_blabla(3)
	_clips["confetti"] = _bake_confetti()
	_clips["blink"] = _bake_blink()
	_clips["smoke"] = _bake_smoke()
	_clips["heart_attack"] = _bake_heart_attack()
	_clips["ui_click"] = _bake_ui_click()
	_clips["crowd_cheer"] = _bake_crowd_cheer()
	_clips["sprinkler"] = _bake_sprinkler()
	_clips["camera_flash"] = _bake_camera_flash()
	_clips["tracker_noise"] = _bake_tracker_noise()
	_clips["helicopter"] = _bake_helicopter()
	_clips["explosion"] = _bake_explosion()


func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var count: int = samples.size()
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	for i: int in range(count):
		var s: float = clampf(samples[i], -1.0, 1.0)
		var pcm: int = int(roundf(s * 32767.0))
		bytes.encode_s16(i * 2, pcm)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	return wav


func _bake_shot() -> AudioStreamWAV:
	var dur: float = 0.44
	var count: int = int(dur * float(MIX_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var crack: float = _rng.randf_range(-1.0, 1.0) * exp(-t * 28.0)
		var tail: float = _rng.randf_range(-1.0, 1.0) * exp(-t * 8.5) * 0.45
		var freq: float = lerpf(210.0, 48.0, clampf(t / 0.18, 0.0, 1.0))
		phase += TAU * freq / float(MIX_RATE)
		var punch: float = sin(phase) * exp(-t * 14.0) * 0.85
		samples[i] = clampf(crack * 0.9 + tail + punch, -1.0, 1.0)
	return _make_wav(samples)


func _bake_hit_target() -> AudioStreamWAV:
	var dur: float = 0.36
	var count: int = int(dur * float(MIX_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var thud: float = sin(TAU * 115.0 * t * exp(-t * 4.0)) * exp(-t * 22.0) * 0.65
		var bell1: float = sin(TAU * 880.0 * t) * exp(-t * 11.0) * 0.45
		var bell2: float = sin(TAU * 1318.5 * maxf(t - 0.04, 0.0)) * exp(-maxf(t - 0.04, 0.0) * 10.0) * 0.45
		var env2: float = 1.0 if t >= 0.04 else 0.0
		samples[i] = thud + bell1 + bell2 * env2
	return _make_wav(samples)


func _bake_hit_civ() -> AudioStreamWAV:
	var dur: float = 0.48
	var count: int = int(dur * float(MIX_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var freq: float = lerpf(360.0, 110.0, clampf(t / dur, 0.0, 1.0))
		phase += TAU * freq / float(MIX_RATE)
		var saw: float = 2.0 * fmod(phase / TAU, 1.0) - 1.0
		var buzzy: float = (saw * 0.45 + sin(phase * 1.414) * 0.35) * exp(-t * 4.5)
		var pop: float = _rng.randf_range(-1.0, 1.0) * exp(-t * 36.0) * 0.4
		samples[i] = clampf(buzzy + pop, -1.0, 1.0)
	return _make_wav(samples)


func _bake_miss() -> AudioStreamWAV:
	var dur: float = 0.22
	var count: int = int(dur * float(MIX_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var freq: float = lerpf(1500.0, 420.0, clampf(t / dur, 0.0, 1.0))
		phase += TAU * freq / float(MIX_RATE)
		var env: float = sin(PI * clampf(t / dur, 0.0, 1.0)) * exp(-t * 9.0)
		var air: float = _rng.randf_range(-1.0, 1.0) * exp(-t * 16.0) * 0.25
		samples[i] = sin(phase) * env * 0.7 + air
	return _make_wav(samples)


func _bake_tracker_ping() -> AudioStreamWAV:
	var dur: float = 0.30
	var count: int = int(dur * float(MIX_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var env1: float = exp(-t * 14.0)
		var tone1: float = sin(TAU * 1320.0 * t) * env1 * 0.55
		var t2: float = maxf(t - 0.09, 0.0)
		var env2: float = exp(-t2 * 13.0) if t >= 0.09 else 0.0
		var tone2: float = sin(TAU * 1760.0 * t2) * env2 * 0.50
		samples[i] = tone1 + tone2
	return _make_wav(samples)


func _bake_heartbeat() -> AudioStreamWAV:
	var dur: float = 0.38
	var count: int = int(dur * float(MIX_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var lub: float = sin(TAU * 58.0 * t) * exp(-t * 22.0) * 0.85
		var t2: float = maxf(t - 0.14, 0.0)
		var dub: float = (sin(TAU * 46.0 * t2) * exp(-t2 * 24.0) * 0.70) if t >= 0.14 else 0.0
		samples[i] = clampf(lub + dub, -1.0, 1.0)
	return _make_wav(samples)


func _bake_fly() -> AudioStreamWAV:
	var dur: float = 0.38
	var count: int = int(dur * float(MIX_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var freq: float = 175.0 + 38.0 * sin(TAU * 19.0 * t)
		phase += TAU * freq / float(MIX_RATE)
		var saw: float = 2.0 * fmod(phase / TAU, 1.0) - 1.0
		var env: float = sin(PI * clampf(t / dur, 0.0, 1.0))
		var am: float = 0.65 + 0.35 * sin(TAU * 28.0 * t)
		samples[i] = (saw * 0.45 + sin(phase * 2.0) * 0.2) * env * am
	return _make_wav(samples)


func _bake_bee() -> AudioStreamWAV:
	var dur: float = 0.44
	var count: int = int(dur * float(MIX_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var freq: float = 118.0 + 18.0 * sin(TAU * 11.0 * t)
		phase += TAU * freq / float(MIX_RATE)
		var saw: float = 2.0 * fmod(phase / TAU, 1.0) - 1.0
		var env: float = sin(PI * clampf(t / dur, 0.0, 1.0))
		samples[i] = (saw * 0.42 + sin(phase * 3.0) * 0.25) * env
	return _make_wav(samples)


func _bake_mosquito() -> AudioStreamWAV:
	var dur: float = 0.40
	var count: int = int(dur * float(MIX_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var freq: float = 690.0 + 55.0 * sin(TAU * 13.0 * t)
		phase += TAU * freq / float(MIX_RATE)
		var env: float = sin(PI * clampf(t / dur, 0.0, 1.0))
		var tone: float = sin(phase) * 0.38 + sin(phase * 2.0) * 0.22
		samples[i] = tone * env
	return _make_wav(samples)


func _bake_ringtone() -> AudioStreamWAV:
	var dur: float = 0.56
	var count: int = int(dur * float(MIX_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var trill: float = 1.0 if fmod(t * 16.0, 1.0) < 0.5 else 0.25
		var burst: float = 1.0 if (t < 0.24 or t > 0.30) else 0.0
		var env: float = sin(PI * clampf(t / dur, 0.0, 1.0)) * trill * burst
		var tone: float = (sin(TAU * 880.0 * t) + sin(TAU * 1174.66 * t)) * 0.32
		samples[i] = tone * env
	return _make_wav(samples)


func _bake_blabla(variant: int) -> AudioStreamWAV:
	var dur: float = 0.14 + float(variant) * 0.015
	var count: int = int(dur * float(MIX_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var base_freq: float = 190.0 + float(variant) * 35.0
	var formant_freq: float = 620.0 + float((variant * 190) % 420)
	var phase: float = 0.0
	var f_phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = clampf(t / dur, 0.0, 1.0)
		var pitch_sweep: float = base_freq * (1.0 + 0.38 * sin(PI * u * 1.4 + float(variant)))
		phase += TAU * pitch_sweep / float(MIX_RATE)
		f_phase += TAU * (formant_freq + 180.0 * cos(PI * u)) / float(MIX_RATE)
		var pulse: float = 1.0 if sin(phase) >= 0.0 else -1.0
		var nasal: float = sin(f_phase) * (0.5 + 0.5 * pulse)
		var env: float = sin(PI * u) * (1.0 - 0.25 * u)
		samples[i] = clampf((nasal * 0.55 + sin(phase) * 0.35) * env, -1.0, 1.0)
	return _make_wav(samples)


func _bake_confetti() -> AudioStreamWAV:
	var dur: float = 0.52
	var count: int = int(dur * float(MIX_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var notes: Array[float] = [523.25, 659.25, 783.99, 1046.5]
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var pop: float = _rng.randf_range(-1.0, 1.0) * exp(-t * 30.0) * 0.75
		var shimmer: float = _rng.randf_range(-1.0, 1.0) * exp(-t * 7.0) * 0.18
		var chime: float = 0.0
		for n_idx: int in range(notes.size()):
			var start_t: float = float(n_idx) * 0.055
			if t >= start_t:
				var dt: float = t - start_t
				chime += sin(TAU * notes[n_idx] * dt) * exp(-dt * 10.0) * 0.25
		samples[i] = clampf(pop + shimmer + chime, -1.0, 1.0)
	return _make_wav(samples)


func _bake_blink() -> AudioStreamWAV:
	var dur: float = 0.09
	var count: int = int(dur * float(MIX_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = clampf(t / dur, 0.0, 1.0)
		var env: float = sin(PI * u)
		var soft_noise: float = _rng.randf_range(-1.0, 1.0) * 0.22
		var thump: float = sin(TAU * lerpf(260.0, 90.0, u) * t) * 0.45
		samples[i] = (soft_noise + thump) * env
	return _make_wav(samples)


func _bake_smoke() -> AudioStreamWAV:
	var dur: float = 0.46
	var count: int = int(dur * float(MIX_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var prev: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = clampf(t / dur, 0.0, 1.0)
		var env: float = sin(PI * u) * exp(-u * 1.4)
		var white: float = _rng.randf_range(-1.0, 1.0)
		prev = lerpf(prev, white, 0.22)
		samples[i] = clampf((white - prev * 0.6) * env * 0.55, -1.0, 1.0)
	return _make_wav(samples)


func _bake_heart_attack() -> AudioStreamWAV:
	var dur: float = 0.85
	var count: int = int(dur * float(MIX_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var drop: float = sin(TAU * lerpf(95.0, 38.0, clampf(t / 0.35, 0.0, 1.0)) * t) * exp(-t * 5.0) * 0.65
		var flatline_env: float = clampf((t - 0.12) / 0.12, 0.0, 1.0) * exp(-maxf(t - 0.45, 0.0) * 3.5)
		var beep: float = sin(TAU * 980.0 * t) * flatline_env * 0.45
		samples[i] = clampf(drop + beep, -1.0, 1.0)
	return _make_wav(samples)


func _bake_ui_click() -> AudioStreamWAV:
	var dur: float = 0.045
	var count: int = int(dur * float(MIX_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var tone: float = sin(TAU * 1450.0 * t) * exp(-t * 85.0) * 0.55
		var snap: float = _rng.randf_range(-1.0, 1.0) * exp(-t * 140.0) * 0.25
		samples[i] = tone + snap
	return _make_wav(samples)


func _bake_crowd_cheer() -> AudioStreamWAV:
	# Гул толпы + всплеск радости: шумовые голоса с формантами.
	var dur: float = 1.1
	var count: int = int(dur * float(MIX_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var voices: Array[float] = [0.0, 0.0, 0.0]
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = clampf(t / dur, 0.0, 1.0)
		var env: float = sin(PI * u) * (1.0 - 0.3 * u)
		var sum: float = 0.0
		for v: int in range(3):
			var f: float = 180.0 + float(v) * 55.0 + sin(TAU * (1.7 + float(v) * 0.6) * t) * 22.0
			voices[v] += TAU * f / float(MIX_RATE)
			sum += sin(voices[v]) * 0.5 + sin(voices[v] * 2.0) * 0.2
		var roar: float = _rng.randf_range(-1.0, 1.0) * 0.18
		samples[i] = clampf((sum * 0.22 + roar) * env, -1.0, 1.0)
	return _make_wav(samples)


func _bake_sprinkler() -> AudioStreamWAV:
	# Вода: шум с быстрой амплитудной модуляцией капель.
	var dur: float = 0.8
	var count: int = int(dur * float(MIX_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var prev: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = clampf(t / dur, 0.0, 1.0)
		var env: float = sin(PI * u)
		var white: float = _rng.randf_range(-1.0, 1.0)
		prev = lerpf(prev, white, 0.35)
		var hiss: float = white - prev
		var drops: float = 0.55 + 0.45 * sin(TAU * 23.0 * t + sin(TAU * 5.0 * t))
		samples[i] = clampf(hiss * drops * env * 0.5, -1.0, 1.0)
	return _make_wav(samples)


func _bake_camera_flash() -> AudioStreamWAV:
	# Щелчок затвора + короткий высокий «чик» вспышки.
	var dur: float = 0.14
	var count: int = int(dur * float(MIX_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var click: float = _rng.randf_range(-1.0, 1.0) * exp(-t * 90.0) * 0.6
		var chirp: float = sin(TAU * lerpf(2400.0, 900.0, clampf(t / 0.06, 0.0, 1.0)) * t) * exp(-t * 26.0) * 0.35
		samples[i] = clampf(click + chirp, -1.0, 1.0)
	return _make_wav(samples)


func _bake_tracker_noise() -> AudioStreamWAV:
	# Глитч-помеха трекера: искажённый пинг + рваный шум.
	var dur: float = 0.42
	var count: int = int(dur * float(MIX_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = clampf(t / dur, 0.0, 1.0)
		var gate: float = 1.0 if fmod(t * 17.0, 1.0) < 0.55 else 0.15
		phase += TAU * lerpf(1760.0, 420.0, u) / float(MIX_RATE)
		var ping: float = sin(phase) * exp(-t * 9.0) * 0.45
		var noise: float = _rng.randf_range(-1.0, 1.0) * exp(-t * 5.0) * 0.3
		samples[i] = clampf((ping + noise) * gate, -1.0, 1.0)
	return _make_wav(samples)


func _bake_helicopter() -> AudioStreamWAV:
	# Вертолётный рокот: низкий тон + лопасти + шум винта.
	var dur: float = 1.3
	var count: int = int(dur * float(MIX_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = clampf(t / dur, 0.0, 1.0)
		var env: float = sin(PI * u)
		var blade: float = 0.5 + 0.5 * sin(TAU * 13.0 * t)
		phase += TAU * (68.0 + sin(TAU * 13.0 * t) * 9.0) / float(MIX_RATE)
		var thump: float = sin(phase) * 0.6
		var noise: float = _rng.randf_range(-1.0, 1.0) * 0.16 * blade
		samples[i] = clampf((thump * blade + noise) * env, -1.0, 1.0)
	return _make_wav(samples)


func _bake_explosion() -> AudioStreamWAV:
	# Взрыв: низкий бум + треск + обломки.
	var dur: float = 1.15
	var count: int = int(dur * float(MIX_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var prev: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var freq: float = lerpf(85.0, 30.0, clampf(t / 0.5, 0.0, 1.0))
		var boom: float = sin(TAU * freq * t) * exp(-t * 3.2) * 0.8
		var white: float = _rng.randf_range(-1.0, 1.0)
		prev = lerpf(prev, white, 0.3)
		var crack: float = (white - prev * 0.5) * exp(-t * 2.4) * 0.55
		var debris: float = _rng.randf_range(-1.0, 1.0) * exp(-t * 1.6) * 0.18
		samples[i] = clampf(boom + crack + debris, -1.0, 1.0)
	return _make_wav(samples)
