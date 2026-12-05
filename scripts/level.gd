class_name Level
extends Node2D
## One arena: snow field, waves of mice, then the Mouse King and his crown.

signal finished(win: bool, stats: Dictionary)

enum Phase { INTRO, WAVES, KING, CROWN, DONE }

const ARENA := Rect2(24, 72, 1232, 628)
const SPAWNS := [Vector2(70, 130), Vector2(1210, 130), Vector2(70, 650), Vector2(1210, 650), Vector2(640, 100)]
const SPAWN_INTERVAL := 0.7
const INTRO_TIME := 2.2
const FADE_IN_TIME := 0.9

var level_num := 1
var cfg: Dictionary
var arena := ARENA
var field: SnowField
var player: Player
var mice: Array = []
var fx_layer: Node2D
var hud: Hud
var crown_node: Node2D = null
var autoplay := OS.get_cmdline_user_args().has("--autoplay")

var _entities: Node2D
var _camera: Camera2D
var _shake := 0.0
var _phase := Phase.INTRO
var _phase_t := 0.0
var _wave := 0
var _to_spawn := 0
var _spawn_t := 0.0
var _elapsed := 0.0
var _kills := 0
var _hints_shown: Dictionary = {}
var _throw_hint_done := false


func setup(n: int) -> void:
	level_num = n
	cfg = Levels.get_level(n)


func _ready() -> void:
	_build_world()
	_build_overlays()
	hud.show_title(Loc.t("level_%d" % level_num), level_num)
	hint("hint_move")


func _build_world() -> void:
	var mod := CanvasModulate.new()
	mod.color = cfg["tint"]
	add_child(mod)
	field = SnowField.new()
	field.setup(Vector2(1280, 720), cfg["ground"], cfg["ground2"], cfg["coverage"], level_num * 97 + 13)
	field.regen_rate = cfg["regen"]
	add_child(field)
	var decor := Decor.new()
	decor.prop = cfg["prop"]
	decor.spawns = SPAWNS
	add_child(decor)
	_entities = Node2D.new()
	_entities.y_sort_enabled = true
	add_child(_entities)
	fx_layer = Node2D.new()
	add_child(fx_layer)
	player = Player.new()
	player.level = self
	player.position = Vector2(640, 420)
	_entities.add_child(player)
	player.died.connect(_on_player_died)
	_camera = Camera2D.new()
	_camera.position = Vector2(640, 360)
	add_child(_camera)
	_camera.make_current()


func _build_overlays() -> void:
	var snow_layer := CanvasLayer.new()
	snow_layer.layer = 1
	add_child(snow_layer)
	snow_layer.add_child(_make_snowfall())
	var vignette_layer := CanvasLayer.new()
	vignette_layer.layer = 2
	add_child(vignette_layer)
	vignette_layer.add_child(_make_vignette())
	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 5
	add_child(hud_layer)
	hud_layer.add_child(_make_fade_in())
	hud = Hud.new()
	hud.level = self
	hud_layer.add_child(hud)
	player.snow_changed.connect(hud.on_snow)
	player.hp_changed.connect(hud.on_hp)
	hud.on_snow(player.snow, Player.MAX_SNOW)
	hud.on_hp(player.hp)


func _make_snowfall() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = Vector2(640, -20)
	p.amount = 160
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(760, 10)
	p.direction = Vector2(0.15, 1)
	p.spread = 12.0
	p.gravity = Vector2(0, 8)
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 80.0
	p.scale_amount_min = 1.5
	p.scale_amount_max = 4.0
	p.color = Color(1, 1, 1, 0.75)
	return p


func _make_fade_in() -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.color = Color(0.02, 0.02, 0.06)
	r.ready.connect(func():
		var tw := r.create_tween()
		tw.tween_property(r, "modulate:a", 0.0, FADE_IN_TIME).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(r.queue_free))
	return r


func _make_vignette() -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	vec2 uv = UV - 0.5;
	float v = smoothstep(0.38, 0.85, length(uv * vec2(1.25, 1.0)));
	COLOR = vec4(0.02, 0.03, 0.1, v * 0.7);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	r.material = mat
	return r


func _process(delta: float) -> void:
	_update_shake(delta)
	if _phase == Phase.DONE:
		return
	_elapsed += delta
	_phase_t += delta
	match _phase:
		Phase.INTRO:
			if _phase_t >= INTRO_TIME:
				if OS.get_cmdline_user_args().has("--king"):
					_spawn_king()  # dev shortcut for testing the boss
				else:
					_start_wave(0)
		Phase.WAVES:
			_tick_spawning(delta)
			if not _throw_hint_done and _elapsed > 4.0:
				_throw_hint_done = true
				hint(cfg.get("hint", "hint_throw"))
			if _to_spawn == 0 and mice.is_empty():
				if _wave + 1 < cfg["waves"].size():
					_start_wave(_wave + 1)
				else:
					_spawn_king()
	hud.set_time(_elapsed)


func _start_wave(i: int) -> void:
	_wave = i
	_phase = Phase.WAVES
	_phase_t = 0.0
	_to_spawn = cfg["waves"][i]
	_spawn_t = 0.3
	hud.show_banner(Loc.t("wave") % (i + 1))
	_log("wave %d (%d mice)" % [i + 1, _to_spawn])


func _tick_spawning(delta: float) -> void:
	if _to_spawn <= 0:
		return
	_spawn_t -= delta
	if _spawn_t > 0.0:
		return
	_spawn_t = SPAWN_INTERVAL
	_to_spawn -= 1
	var m := Mouse.new()
	m.level = self
	m.hp = cfg["mouse_hp"]
	m.max_hp = m.hp
	m.speed = cfg["mouse_speed"] * randf_range(0.85, 1.15)
	m.position = SPAWNS[randi() % SPAWNS.size()]
	m.has_candle = randf() < float(cfg.get("candle", 0.0))
	m.defeated.connect(_on_mouse_defeated)
	mice.append(m)
	_entities.add_child(m)


func _spawn_king() -> void:
	_phase = Phase.KING
	var k := Mouse.new()
	k.level = self
	k.setup_king(cfg["king_hp"], 8 - level_num)
	k.position = Vector2(640, 110)
	k.defeated.connect(_on_king_defeated)
	mice.append(k)
	_entities.add_child(k)
	Sfx.play("roar", 0.0)
	shake(6.0)
	hud.show_banner(Loc.t("king"))
	hint("hint_king")
	say(k, Loc.t("king_intro"))
	_log("king spawned, hp %.0f" % k.hp)


func _on_mouse_defeated(m: Mouse) -> void:
	mice.erase(m)
	_kills += 1


func _on_king_defeated(k: Mouse) -> void:
	mice.erase(k)
	_phase = Phase.CROWN
	for m in mice.duplicate():
		if is_instance_valid(m):
			m._on_defeated()
	var c := Crown.new()
	c.level = self
	c.position = clamp_to_arena(k.position + Vector2(0, 30), 40.0)
	c.picked.connect(_on_crown_picked)
	_entities.add_child(c)
	crown_node = c
	hint("hint_crown")
	_log("king defeated, crown dropped")


func _on_crown_picked() -> void:
	say(player, Loc.t("nut_shout"))
	hud.add_crown()
	_finish(true)


func _on_player_died() -> void:
	_finish(false)


func _finish(win: bool) -> void:
	if _phase == Phase.DONE:
		return
	_phase = Phase.DONE
	var time_bonus := maxi(0, 240 - int(_elapsed)) * 2
	var score := _kills * 10 + (150 + time_bonus + player.hp * 40 if win else 0)
	var stats := {"score": score, "time": _elapsed, "kills": _kills, "level": level_num}
	_log("finished win=%s score=%d time=%.1fs kills=%d hp=%d balls_rolled=%d" % [win, score, _elapsed, _kills, player.hp, player._bot_rolled])
	get_tree().create_timer(1.6).timeout.connect(func(): finished.emit(win, stats))


func spawn_snowball(pos: Vector2, dir: Vector2) -> void:
	var b := Snowball.new()
	b.level = self
	b.dir = dir
	b.position = pos
	_entities.add_child(b)


func spawn_big_ball(pos: Vector2) -> BigBall:
	var b := BigBall.new()
	b.level = self
	b.position = pos
	_entities.add_child(b)
	return b


func clamp_to_arena(p: Vector2, r: float) -> Vector2:
	return Vector2(clampf(p.x, arena.position.x + r, arena.end.x - r), clampf(p.y, arena.position.y + r, arena.end.y - r / 2))


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func _update_shake(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta * 30.0)
	_camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake


func hint(key: String) -> void:
	_hints_shown[key] = true
	hud.show_hint(Loc.t(key))


func hint_once(key: String) -> void:
	if not _hints_shown.has(key):
		hint(key)


func _log(msg: String) -> void:
	if autoplay:
		print("[autoplay L%d %.1fs] %s" % [level_num, _elapsed, msg])


func say(who: Node2D, text: String) -> void:
	hud.say(who, text)
