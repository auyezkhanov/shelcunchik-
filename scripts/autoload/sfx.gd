extends Node
## Procedurally synthesized sound effects + a music-box waltz (original melody).

const RATE := 22050
const MUSIC_RATE := 16000
const BEAT := 0.42  # seconds per beat (3/4 waltz)
const BOSS_BEAT := 0.3
const MUSIC_DB := -7.0
const FADE_S := 0.9
const SILENT_DB := -50.0
const BOSS_EVENTS_PER_FRAME := 4  # the boss theme renders in the background, a few notes a frame

# [start_beat, midi, length_beats]
const MELODY := [
	[0, 71, 2], [2, 76, 1], [3, 79, 2], [5, 78, 1], [6, 76, 2], [8, 71, 1], [9, 72, 3],
	[12, 69, 2], [14, 72, 1], [15, 76, 2], [17, 74, 1], [18, 71, 2], [20, 67, 1], [21, 66, 3],
	[24, 71, 2], [26, 76, 1], [27, 79, 1], [28, 81, 1], [29, 79, 1], [30, 78, 2], [32, 76, 1], [33, 75, 3],
	[36, 76, 2], [38, 72, 1], [39, 71, 1], [40, 69, 1], [41, 67, 1], [42, 66, 2], [44, 75, 1], [45, 76, 3],
]
const BASS_ROOTS := [52, 52, 52, 45, 45, 50, 43, 47, 52, 48, 47, 47, 45, 52, 47, 52]
const LOOP_BEATS := 48

var _sounds: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player := 0
var _note_cache: Dictionary = {}  # key -> PackedFloat32Array
var _themes: Dictionary = {}  # name -> looping AudioStreamWAV
var _music: Array[AudioStreamPlayer] = []  # two players, crossfaded
var _music_cur := 0
var _theme_name := ""
var _wanted_theme := ""
var _boss_job: Dictionary = {}  # incremental render state


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		p.volume_db = SILENT_DB
		add_child(p)
		_music.append(p)
	_build_sounds()
	_themes["calm"] = _render_all(_calm_events(), LOOP_BEATS * BEAT)
	_boss_job = {"events": _boss_events(), "i": 0, "mix": _blank(LOOP_BEATS * BOSS_BEAT)}


func _setup_buses() -> void:
	for bus in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) == -1:
			var i := AudioServer.bus_count
			AudioServer.add_bus(i)
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, "Master")


func play(name: String, pitch_jitter: float = 0.08, volume_db: float = 0.0) -> void:
	var stream: AudioStreamWAV = _sounds.get(name)
	if stream == null:
		push_warning("Unknown sound: " + name)
		return
	var p := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = stream
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.volume_db = volume_db
	p.play()


## Switches the background music to `theme` ("calm" or "boss") with a crossfade.
func play_music(theme: String) -> void:
	_wanted_theme = theme
	if theme == _theme_name or not _themes.has(theme):
		return  # an unfinished boss render starts playing as soon as it is ready
	_theme_name = theme
	var old := _music[_music_cur]
	_music_cur = 1 - _music_cur
	var p := _music[_music_cur]
	p.stream = _themes[theme]
	p.volume_db = SILENT_DB
	p.play()
	var tw := create_tween().set_parallel()
	tw.tween_property(p, "volume_db", MUSIC_DB, FADE_S)
	tw.tween_property(old, "volume_db", SILENT_DB, FADE_S)
	tw.chain().tween_callback(old.stop)


## Kept for the screen flow: the menu starts the calm theme.
func start_music() -> void:
	play_music("calm")


func stop_music() -> void:
	for p in _music:
		p.stop()
	_theme_name = ""


func _process(_delta: float) -> void:
	if _boss_job.is_empty():
		return
	var events: Array = _boss_job["events"]
	var i: int = _boss_job["i"]
	var stop := mini(i + BOSS_EVENTS_PER_FRAME, events.size())
	while i < stop:
		_mix_event(_boss_job["mix"], events[i])
		i += 1
	_boss_job["i"] = i
	if i >= events.size():
		_themes["boss"] = _to_wav(_boss_job["mix"], MUSIC_RATE, true)
		_boss_job = {}
		if _wanted_theme == "boss":
			play_music("boss")


# ---------- music rendering ----------
# Each theme is mixed once into a single looping sample: no per-note scheduling,
# so frame hitches (and hit-stop) can never make the music stumble.

func _calm_events() -> Array:
	var ev := []
	for n in MELODY:
		ev.append([n[0] * BEAT, "bell", n[1], 1.0])
	for bar in BASS_ROOTS.size():
		var root: int = BASS_ROOTS[bar]
		var t0: float = bar * 3 * BEAT
		ev.append([t0, "bell", root, 0.8])
		ev.append([t0 + BEAT, "bell", root + 7, 0.35])
		ev.append([t0 + 2 * BEAT, "bell", root + 12, 0.32])
	return ev


## The same waltz, faster and darker: plucked bass on every beat, a drum on the downbeat.
func _boss_events() -> Array:
	var ev := []
	for n in MELODY:
		ev.append([n[0] * BOSS_BEAT, "pluck", n[1] - 12, 0.9])
	for bar in BASS_ROOTS.size():
		var root: int = BASS_ROOTS[bar] - 12
		var t0: float = bar * 3 * BOSS_BEAT
		ev.append([t0, "drum", 0, 1.0])
		for b in 3:
			ev.append([t0 + b * BOSS_BEAT, "pluck", root + (0 if b == 0 else 7), 0.9 if b == 0 else 0.5])
		ev.append([t0 + 1.5 * BOSS_BEAT, "tick", 0, 0.5])
		ev.append([t0 + 2.5 * BOSS_BEAT, "tick", 0, 0.4])
	return ev


func _render_all(events: Array, length_s: float) -> AudioStreamWAV:
	var mix := _blank(length_s)
	for e in events:
		_mix_event(mix, e)
	return _to_wav(mix, MUSIC_RATE, true)


func _blank(length_s: float) -> PackedFloat32Array:
	var mix := PackedFloat32Array()
	mix.resize(int(length_s * MUSIC_RATE))
	return mix


## Adds one note into the loop; a tail that runs past the end wraps to the start.
func _mix_event(mix: PackedFloat32Array, e: Array) -> void:
	var note := _note(e[1], e[2])
	var start := int(e[0] * MUSIC_RATE)
	var n := mix.size()
	var gain: float = e[3]
	for i in note.size():
		var j := (start + i) % n
		mix[j] += note[i] * gain


func _note(kind: String, midi: int) -> PackedFloat32Array:
	var key := "%s%d" % [kind, midi]
	if _note_cache.has(key):
		return _note_cache[key]
	var f := 440.0 * pow(2.0, (midi - 69) / 12.0)
	var length: float = {"bell": 1.1 if midi < 60 else 0.9, "pluck": 0.45, "drum": 0.3, "tick": 0.06}[kind]
	var n := int(MUSIC_RATE * length)
	var data := PackedFloat32Array()
	data.resize(n)
	for i in n:
		var t := float(i) / MUSIC_RATE
		var att := minf(1.0, t / 0.004)
		var s := 0.0
		match kind:
			"bell":  # music box: bright attack, long ring
				s = sin(TAU * f * t) * exp(-3.2 * t)
				s += 0.35 * sin(TAU * f * 2.0 * t) * exp(-6.0 * t)
				s += 0.12 * sin(TAU * f * 3.01 * t) * exp(-9.0 * t)
				s *= 0.32
			"pluck":  # darker, square-ish string
				var sq := sin(TAU * f * t) + 0.3 * sin(TAU * f * 3.0 * t) + 0.15 * sin(TAU * f * 5.0 * t)
				s = sq * exp(-7.0 * t) * 0.24
			"drum":
				var fd := lerpf(110.0, 45.0, t / 0.3)
				s = sin(TAU * fd * t) * exp(-11.0 * t) * 0.55
			"tick":
				s = randf_range(-1, 1) * exp(-70.0 * t) * 0.18
		data[i] = s * att
	_note_cache[key] = data
	return data


func _build_sounds() -> void:
	_sounds["throw"] = _synth(0.13, func(t, _i): return randf_range(-1, 1) * exp(-28.0 * t) * 0.5)
	_sounds["hit"] = _synth(0.16, func(t, _i):
		var f := lerpf(160.0, 60.0, t / 0.16)
		return (sin(TAU * f * t) * 0.8 + randf_range(-1, 1) * 0.35) * exp(-18.0 * t))
	_sounds["squeak"] = _synth(0.14, func(t, _i):
		var f := lerpf(1700.0, 2600.0, t / 0.14)
		return sin(TAU * f * t) * exp(-14.0 * t) * 0.35)
	_sounds["die"] = _synth(0.3, func(t, _i):
		var f := lerpf(2500.0, 700.0, t / 0.3)
		return sin(TAU * f * t) * exp(-9.0 * t) * 0.35)
	_sounds["hurt"] = _synth(0.3, func(t, _i):
		var f := lerpf(260.0, 110.0, t / 0.3)
		return signf(sin(TAU * f * t)) * exp(-8.0 * t) * 0.25)
	_sounds["empty"] = _synth(0.08, func(t, _i): return signf(sin(TAU * 120.0 * t)) * exp(-40.0 * t) * 0.3)
	_sounds["roar"] = _synth(0.7, func(t, _i):
		var f := 85.0 + 12.0 * sin(TAU * 7.0 * t)
		var saw := 2.0 * fmod(f * t, 1.0) - 1.0
		return (saw * 0.5 + randf_range(-1, 1) * 0.2) * minf(1.0, t * 12.0) * exp(-3.0 * t))
	_sounds["crown"] = _synth(1.1, func(t, _i):
		var s := 0.0
		var notes := [1046.5, 1318.5, 1568.0, 2093.0]
		for k in notes.size():
			var start := k * 0.09
			if t >= start:
				var tt: float = t - start
				s += sin(TAU * notes[k] * tt) * exp(-4.0 * tt) * 0.22
		return s)
	_sounds["click"] = _synth(0.05, func(t, _i): return sin(TAU * 900.0 * t) * exp(-60.0 * t) * 0.4)
	_sounds["dash"] = _synth(0.35, func(t, _i): return randf_range(-1, 1) * sin(PI * t / 0.35) * 0.35)
	_sounds["build"] = _crunch(0.22, 0.5, 26.0)
	_sounds["crumble"] = _crunch(0.45, 0.45, 9.0)
	_sounds["pickup"] = _chime([1318.5, 1760.0], 0.045, 0.35)
	_sounds["splash"] = _crunch(0.5, 0.35, 6.0)
	_sounds["wave"] = _chime([659.3, 987.8], 0.08, 0.7)
	_sounds["win"] = _chime([523.3, 659.3, 784.0, 1046.5, 1318.5], 0.11, 1.6)
	_sounds["lose"] = _chime([392.0, 311.1, 261.6, 196.0], 0.22, 1.4, 2.5)


## Packed snow: low thump plus a crackle of noise grains.
func _crunch(length: float, vol: float, decay: float) -> AudioStreamWAV:
	return _synth(length, func(t, _i):
		var grain := randf_range(-1, 1) if randf() < 0.35 else 0.0
		var thump := sin(TAU * lerpf(140.0, 60.0, t / length) * t)
		return (grain * 0.7 + thump * 0.5) * exp(-decay * t) * vol)


## A short arpeggio of bell tones (stingers for waves, victory and defeat).
func _chime(freqs: Array, step: float, length: float, decay: float = 4.0) -> AudioStreamWAV:
	return _synth(length, func(t, _i):
		var s := 0.0
		for k in freqs.size():
			var tt: float = t - k * step
			if tt >= 0.0:
				s += (sin(TAU * freqs[k] * tt) + 0.3 * sin(TAU * freqs[k] * 2.0 * tt)) * exp(-decay * tt) * 0.17
		return s)


func _synth(length: float, fn: Callable) -> AudioStreamWAV:
	var n := int(RATE * length)
	var data := PackedFloat32Array()
	data.resize(n)
	for i in n:
		data[i] = fn.call(float(i) / RATE, i)
	return _to_wav(data, RATE)


func _to_wav(samples: PackedFloat32Array, rate: int, loop: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w
