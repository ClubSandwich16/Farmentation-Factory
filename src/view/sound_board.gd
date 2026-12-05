class_name SoundBoard
extends Node
## All the game's sound, made in code (no audio files): short effects built
## once as tiny waveforms at start, and a calm music loop rendered on a
## background thread, then played on repeat.
##
## Volumes are a per-computer setting (user://settings.cfg), not part of a
## save. play(&"name") plays an effect: place, remove, chop, dig, pick,
## craft, research, contract, warn, takeoff, landing.

const RATE := 22050
const SETTINGS_PATH := "user://settings.cfg"
## Length of the music loop, in seconds.
const MUSIC_SECONDS := 32.0
## Pentatonic scale (C D E G A), in semitones from C.
const SCALE: Array[int] = [0, 2, 4, 7, 9]

## 0..1 volumes.
var sfx_volume := 0.7
var music_volume := 0.4

var _sounds: Dictionary[StringName, AudioStreamWAV] = {}
var _players: Array[AudioStreamPlayer] = []
var _music := AudioStreamPlayer.new()
var _music_task := -1
var _music_data := PackedByteArray()
## Last time each effect played (ms), to stop rapid repeats piling up.
var _last: Dictionary[StringName, int] = {}


func _ready() -> void:
	_load_settings()
	_sounds[&"place"] = _wav(_thunk(150.0, 0.09, 0.35))
	_sounds[&"remove"] = _wav(_sweep(520.0, 220.0, 0.10, 0.25))
	_sounds[&"chop"] = _wav(_noise_burst(0.07, 0.35, 0.55))
	_sounds[&"dig"] = _wav(_noise_burst(0.10, 0.30, 0.15))
	_sounds[&"pick"] = _wav(_pluck(880.0, 0.12, 0.22))
	_sounds[&"craft"] = _wav(_notes([660.0, 990.0], 0.09, 0.22))
	_sounds[&"research"] = _wav(_notes([523.3, 659.3, 784.0, 1046.5], 0.13, 0.24))
	_sounds[&"contract"] = _wav(_notes([392.0, 523.3, 659.3, 784.0, 659.3, 784.0], 0.11, 0.24))
	_sounds[&"warn"] = _wav(_sweep(200.0, 150.0, 0.16, 0.22))
	_sounds[&"takeoff"] = _wav(_sweep(110.0, 260.0, 0.7, 0.16))
	_sounds[&"landing"] = _wav(_sweep(240.0, 120.0, 0.6, 0.14))
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	add_child(_music)
	_apply_volumes()
	# The music takes a few seconds to render; don't hold up the game for it.
	# (No music in a headless run: there's nobody to hear it.)
	if DisplayServer.get_name() != "headless":
		_music_task = WorkerThreadPool.add_task(_render_music)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_music.stop()


func _exit_tree() -> void:
	# Don't leave the music render running when the game closes.
	if _music_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_music_task)
		_music_task = -1
	# Stop playback before the players go, or the playing streams leak.
	_music.stop()
	_music.stream = null
	for p in _players:
		p.stop()
		p.stream = null


func _process(_delta: float) -> void:
	if _music_task >= 0 and WorkerThreadPool.is_task_completed(_music_task):
		WorkerThreadPool.wait_for_task_completion(_music_task)
		_music_task = -1
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = RATE
		wav.data = _music_data
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = _music_data.size() / 2
		_music.stream = wav
		_music.play()


## Plays effect `name` (see the class notes). Ignored if it played in the
## last 40 ms, so a drag of a hundred belts doesn't roar.
func play(name: StringName) -> void:
	var s: AudioStreamWAV = _sounds.get(name)
	if s == null or sfx_volume <= 0.0:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(name, -1000)) < 40:
		return
	_last[name] = now
	for p in _players:
		if not p.playing:
			p.stream = s
			p.pitch_scale = randf_range(0.95, 1.05)
			p.play()
			return


## Sets the effect and music volumes (0..1) and remembers them.
func set_volumes(sfx: float, music: float) -> void:
	sfx_volume = clampf(sfx, 0.0, 1.0)
	music_volume = clampf(music, 0.0, 1.0)
	_apply_volumes()
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.save(SETTINGS_PATH)


func _apply_volumes() -> void:
	for p in _players:
		p.volume_db = linear_to_db(maxf(sfx_volume, 0.0001))
	_music.volume_db = linear_to_db(maxf(music_volume, 0.0001))
	_music.stream_paused = music_volume <= 0.0


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		sfx_volume = clampf(float(cfg.get_value("audio", "sfx", sfx_volume)), 0.0, 1.0)
		music_volume = clampf(float(cfg.get_value("audio", "music", music_volume)), 0.0, 1.0)


# --- Synthesis (static, so tests can check it) ---

## A low "thunk": a sine dropping in pitch with a quick decay.
static func _thunk(freq: float, seconds: float, amp: float) -> PackedFloat32Array:
	var n := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / n
		phase += TAU * freq * (1.0 - 0.5 * t) / RATE
		out[i] = sin(phase) * amp * pow(1.0 - t, 3.0)
	return out


## A tone sliding from `f0` to `f1`.
static func _sweep(f0: float, f1: float, seconds: float, amp: float) -> PackedFloat32Array:
	var n := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / n
		phase += TAU * lerpf(f0, f1, t) / RATE
		out[i] = (sin(phase) + 0.3 * sin(phase * 2.0)) * amp * (1.0 - t) * minf(1.0, t * 40.0)
	return out


## A burst of noise; `bright` 0..1 (low = thuddy dig, high = sharp chop).
static func _noise_burst(seconds: float, amp: float, bright: float) -> PackedFloat32Array:
	var n := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var lp := 0.0
	for i in n:
		var t := float(i) / n
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), bright)
		out[i] = lp * amp * pow(1.0 - t, 2.0)
	return out


## A plucked string: a sine with an overtone, decaying.
static func _pluck(freq: float, seconds: float, amp: float) -> PackedFloat32Array:
	var n := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var env := exp(-t * 18.0) * minf(1.0, t * 400.0)
		out[i] = (sin(TAU * freq * t) + 0.35 * sin(TAU * freq * 2.0 * t)) * amp * env
	return out


## Notes one after another, each `step` seconds apart (a chime or fanfare).
static func _notes(freqs: Array, step: float, amp: float) -> PackedFloat32Array:
	var tail := 0.35
	var n := int((step * freqs.size() + tail) * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for k in freqs.size():
		var start := int(k * step * RATE)
		var f: float = freqs[k]
		for i in range(start, n):
			var t := float(i - start) / RATE
			out[i] += (sin(TAU * f * t) + 0.2 * sin(TAU * f * 3.0 * t)) * amp * exp(-t * 7.0) * minf(1.0, t * 300.0)
	return out


## Samples (-1..1) as a 16-bit AudioStreamWAV.
static func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = _to_pcm(samples)
	return wav


static func _to_pcm(samples: PackedFloat32Array) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, clampi(roundi(samples[i] * 32767.0), -32768, 32767))
	return bytes


## Renders the music loop (runs on a worker thread): soft chord pads moving
## through C - Am - F - G, with a gentle pentatonic melody of plucks on top,
## chosen from a fixed seed so it's the same tune every time.
func _render_music() -> void:
	_music_data = _to_pcm(render_music(MUSIC_SECONDS))


## The music loop as samples (static so tests can render a short piece).
static func render_music(seconds: float) -> PackedFloat32Array:
	var n := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	# Chords (MIDI notes) four bars each, cycling.
	var chords := [[48, 55, 64], [45, 52, 60], [41, 48, 57], [43, 50, 59]]
	var bar := seconds / 8.0
	for i in n:
		var t := float(i) / RATE
		var b := int(t / bar)
		var chord: Array = chords[b % chords.size()]
		var in_bar := fmod(t, bar) / bar
		# Swell in and out across each bar: chord changes (and the loop point)
		# happen in silence, so nothing clicks.
		var env := pow(sin(PI * in_bar), 0.7)
		var v := 0.0
		for m: int in chord:
			var f := 440.0 * pow(2.0, (m - 69) / 12.0)
			v += sin(TAU * f * t) * 0.05 + sin(TAU * f * 2.0 * t) * 0.012
		out[i] = v * env
	# Melody: a pluck roughly every half bar on a pentatonic note.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var t0 := bar * 0.5
	while t0 < seconds - 1.0:
		var deg := rng.randi() % SCALE.size()
		var octave := 72 if rng.randf() < 0.7 else 84
		var f := 440.0 * pow(2.0, (octave + SCALE[deg] - 69) / 12.0)
		var start := int(t0 * RATE)
		for i in range(start, mini(n, start + RATE * 2)):
			var t := float(i - start) / RATE
			out[i] += (sin(TAU * f * t) + 0.25 * sin(TAU * f * 2.0 * t)) * 0.07 * exp(-t * 2.5) * minf(1.0, t * 200.0)
		t0 += bar * (0.5 if rng.randf() < 0.6 else 1.0)
	return out
