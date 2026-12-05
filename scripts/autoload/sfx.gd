extends Node
## Procedurally synthesized sound effects + a music-box waltz (original melody).

const RATE := 22050
const MUSIC_RATE := 16000
const BEAT := 0.42  # seconds per beat (3/4 waltz)
const MUSIC_DB := -9.0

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
var _note_cache: Dictionary = {}
var _music_players: Array[AudioStreamPlayer] = []
var _music_next := 0
var _music_on := false
var _music_time := 0.0
var _events: Array = []  # [time, midi, volume]
var _event_idx := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.volume_db = MUSIC_DB
		add_child(p)
		_music_players.append(p)
	_build_sounds()
	_build_music_events()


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


func start_music() -> void:
	if _music_on:
		return
	_music_on = true
	_music_time = 0.0
	_event_idx = 0


func stop_music() -> void:
	_music_on = false


func _process(delta: float) -> void:
	if not _music_on:
		return
	_music_time += delta
	var loop_len := LOOP_BEATS * BEAT
	if _music_time >= loop_len:
		_music_time -= loop_len
		_event_idx = 0
	while _event_idx < _events.size() and _events[_event_idx][0] <= _music_time:
		var ev: Array = _events[_event_idx]
		_play_note(ev[1], ev[2])
		_event_idx += 1


func _play_note(midi: int, vol_db: float) -> void:
	var stream := _get_note(midi)
	var p := _music_players[_music_next]
	_music_next = (_music_next + 1) % _music_players.size()
	p.stream = stream
	p.volume_db = MUSIC_DB + vol_db
	p.play()


func _build_music_events() -> void:
	for n in MELODY:
		_events.append([n[0] * BEAT, n[1], 0.0])
	for bar in BASS_ROOTS.size():
		var root: int = BASS_ROOTS[bar]
		var t0: float = bar * 3 * BEAT
		_events.append([t0, root, -2.0])
		_events.append([t0 + BEAT, root + 7, -9.0])
		_events.append([t0 + 2 * BEAT, root + 12, -10.0])
	_events.sort_custom(func(a, b): return a[0] < b[0])
	for ev in _events:
		_get_note(ev[1])  # pre-render so playback never hitches


func _get_note(midi: int) -> AudioStreamWAV:
	if _note_cache.has(midi):
		return _note_cache[midi]
	var f := 440.0 * pow(2.0, (midi - 69) / 12.0)
	var length := 1.1 if midi < 60 else 0.9
	var n := int(MUSIC_RATE * length)
	var data := PackedFloat32Array()
	data.resize(n)
	for i in n:
		var t := float(i) / MUSIC_RATE
		var att := minf(1.0, t / 0.004)
		var s := sin(TAU * f * t) * exp(-3.2 * t)
		s += 0.35 * sin(TAU * f * 2.0 * t) * exp(-6.0 * t)
		s += 0.12 * sin(TAU * f * 3.01 * t) * exp(-9.0 * t)
		data[i] = s * att * 0.32
	var stream := _to_wav(data, MUSIC_RATE)
	_note_cache[midi] = stream
	return stream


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


func _synth(length: float, fn: Callable) -> AudioStreamWAV:
	var n := int(RATE * length)
	var data := PackedFloat32Array()
	data.resize(n)
	for i in n:
		data[i] = fn.call(float(i) / RATE, i)
	return _to_wav(data, RATE)


func _to_wav(samples: PackedFloat32Array, rate: int) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = bytes
	return w
