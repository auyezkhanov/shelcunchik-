class_name Level
extends Node2D
## One arena: the snow field, the Nutcracker, the HUD and effects, shared by every
## mini-game. The rules of the mini-game itself live in `mode` (see scripts/modes).
## Logic runs in 2D "logic pixels"; Stage renders it all in 3D.

signal finished(win: bool, stats: Dictionary)
signal pause_requested

const AUTO_AIM_RANGE := 560.0
const AUTO_AIM_FORWARD := 260.0

## On-screen stick and buttons (visible only in touch mode).
var touch: TouchControls

enum Phase { INTRO, PLAY, DONE }

const ARENA := Rect2(24, 72, 1232, 628)
const SPAWNS := [Vector2(70, 130), Vector2(1210, 130), Vector2(70, 650), Vector2(1210, 650), Vector2(640, 100)]
const INTRO_TIME := 2.2
const FADE_IN_TIME := 0.9
const FINISH_DELAY := 1.6
const SPAWN_CLEAR_RADIUS := 44.0
const AIM_LOOKAHEAD_PX := 160.0
const AIM_HEIGHT := 0.9  # the mouse cursor aims at this height above the ground

var level_num := 1
var cfg: Dictionary
var arena := ARENA
var field: SnowField
var player: Player
var mice: Array = []
var walls: Array = []
var walls_built := 0
var fx_layer: Node3D
var stage: Stage
var king: Mouse = null
var hud: Hud
var crown_node: Node2D = null
var mode: Mode
var elapsed := 0.0
var kills := 0
## Where the Nutcracker may walk (a mini-game can narrow it, e.g. the bowling line).
var player_bounds := ARENA
var autoplay := OS.get_cmdline_user_args().has("--autoplay")

var _entities: Node2D
var _hitstop_left := 0.0
var _phase := Phase.INTRO
var _phase_t := 0.0
var _hints_shown: Dictionary = {}


func setup(n: int) -> void:
	level_num = n
	cfg = Levels.get_level(n)
	mode = _make_mode(cfg.get("mode", "battle"))
	mode.level = self
	mode.name = "Mode"
	add_child(mode)


static func _make_mode(kind: String) -> Mode:
	match kind:
		"bowling":
			return BowlingMode.new()
		"crossing":
			return CrossingMode.new()
		"rink":
			return RinkMode.new()
		"fortress":
			return FortressMode.new()
		"sled":
			return SledMode.new()
	return BattleMode.new()


func _ready() -> void:
	_build_world()
	_build_overlays()
	hud.show_title(Loc.t("level_%d" % level_num), level_num)
	hint(mode.intro_hint())


func _build_world() -> void:
	field = SnowField.new()
	field.setup(Vector2(1280, 720), cfg["ground"], cfg["ground2"], cfg["coverage"], level_num * 97 + 13)
	field.regen_rate = cfg["regen"]
	field.visible = false  # the Stage terrain shader draws it in 3D
	for s in SPAWNS:
		field.take(s, SPAWN_CLEAR_RADIUS, 999.0)
	mode.prepare_field(field)
	add_child(field)
	stage = Stage.new()
	add_child(stage)
	stage.build(cfg, field, level_num, SPAWNS)
	fx_layer = stage.entities
	_entities = Node2D.new()
	add_child(_entities)
	player = Player.new()
	player.level = self
	player.position = Vector2(640, 420)
	_entities.add_child(player)
	player.died.connect(_on_player_died)
	mode.setup_player(player)


func _build_overlays() -> void:
	if not Stage.dev_off("grade"):
		add_child(Stage.make_grade())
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
	touch = TouchControls.new()
	touch.pause_requested.connect(func(): pause_requested.emit())
	hud_layer.add_child(touch)
	player.snow_changed.connect(hud.on_snow)
	player.snow_changed.connect(_on_snow_changed)
	player.hp_changed.connect(hud.on_hp)
	hud.on_snow(player.snow, Player.MAX_SNOW)
	hud.on_hp(player.hp)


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
	COLOR = vec4(0.02, 0.03, 0.1, v * 0.5);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	r.material = mat
	return r


var helper: Player


## The partner's Nutcracker comes and goes with the co-op connection (not on the sled run,
## where there is one sled).
func _sync_helper() -> void:
	var want: bool = Coop.connected and cfg.get("mode", "battle") != "sled"
	if want and helper == null:
		helper = Player.new()
		helper.level = self
		helper.helper = true
		_entities.add_child(helper)
		mode.setup_player(helper)
		helper.position = clamp_player(player.position + Vector2(56, 0), Player.RADIUS)
		Fx.burst(fx_layer, helper.position, Color(0.5, 0.8, 1.0), 20, 200.0, 0.8)
	elif not want and helper != null:
		helper.queue_free()
		helper = null


func _process(delta: float) -> void:
	_update_hitstop(delta)
	_sync_helper()
	var aim: Vector2 = player._aim_point()
	var focus = mode.camera_focus()
	if focus == null:
		# look a little toward where the player aims; frame the boss together with the player
		focus = player.position + (aim - player.position).limit_length(AIM_LOOKAHEAD_PX) * 0.25 + Vector2(0, -30)
		if king != null and is_instance_valid(king) and king.state != Mouse.State.FLEE:
			focus = player.position.lerp(king.position, 0.4)
	stage.follow(focus)
	stage.set_reticle(aim, player.alive and _phase != Phase.DONE and player.can_throw)
	if _phase == Phase.DONE:
		return
	elapsed += delta
	_phase_t += delta
	if _phase == Phase.INTRO:
		if _phase_t >= INTRO_TIME:
			_phase = Phase.PLAY
			mode.start()
		return
	mode.tick(delta)
	hud.set_time(elapsed)


func add_entity(n: Node2D) -> void:
	_entities.add_child(n)


## A mouse soldier with this level's toughness and speed.
func spawn_mouse(at: Vector2, candle: bool = false) -> Mouse:
	var m := Mouse.new()
	m.level = self
	m.hp = cfg["mouse_hp"]
	m.max_hp = m.hp
	m.speed = cfg["mouse_speed"] * randf_range(0.85, 1.15)
	m.position = at
	m.has_candle = candle
	m.defeated.connect(_on_mouse_defeated)
	mice.append(m)
	_entities.add_child(m)
	return m


func _on_mouse_defeated(m: Mouse) -> void:
	mice.erase(m)
	kills += 1
	mode.on_mouse_defeated(m)


## The crown of this level appears; picking it up wins.
func drop_crown(at: Vector2) -> void:
	var c := Crown.new()
	c.level = self
	c.position = clamp_to_arena(at, 40.0)
	c.picked.connect(_on_crown_picked)
	_entities.add_child(c)
	crown_node = c
	hint("hint_crown")


func _on_crown_picked() -> void:
	say(player, Loc.t("nut_shout"))
	hud.add_crown()
	finish(true)


func _on_snow_changed(value: float, max_value: float) -> void:
	# easter egg: a full load of snow reminds the Nutcracker of Karaganda winters
	if value >= max_value:
		say_once("egg_karaganda")


func _on_player_died() -> void:
	finish(false)


## True once the intro is over and until the level ends.
func is_playing() -> bool:
	return _phase == Phase.PLAY


func is_done() -> bool:
	return _phase == Phase.DONE


func finish(win: bool) -> void:
	if _phase == Phase.DONE:
		return
	_phase = Phase.DONE
	Sfx.play_music("calm")
	if not win:
		Sfx.play("lose", 0.0)  # the win fanfare plays on the result screen, after the crown chime
	if win:
		hitstop(0.15)
		stage.zoom_punch()
		shake(8.0)
	var score := mode.score(win)
	var stats := {"score": score, "time": elapsed, "kills": kills, "level": level_num}
	log_bot("finished win=%s score=%d time=%.1fs kills=%d hp=%d balls_rolled=%d walls=%d" % [win, score, elapsed, kills, player.hp, player._bot_rolled, walls_built])
	var t := Timer.new()
	t.one_shot = true
	t.wait_time = FINISH_DELAY
	t.timeout.connect(func(): finished.emit(win, stats))
	add_child(t)
	t.start()


## Snow, ice and a splash where something falls into water.
func splash(at: Vector2) -> void:
	Fx.burst(fx_layer, at, Color(0.45, 0.65, 0.95), 16, 180.0, 0.3)
	Sfx.play("splash", 0.15)
	shake(3.0)


func spawn_snowball(pos: Vector2, dir: Vector2, distance: float = INF) -> void:
	var b := Snowball.new()
	b.level = self
	b.dir = dir
	b.set_range(distance)
	b.position = pos
	_entities.add_child(b)


func spawn_wall(pos: Vector2, facing: Vector2) -> void:
	var w := SnowWall.new()
	w.level = self
	w.position = clamp_to_arena(pos, SnowWall.THICKNESS)
	w.axis = facing.orthogonal().normalized()
	walls.append(w)
	walls_built += 1
	_entities.add_child(w)
	Sfx.play("build", 0.12)


func spawn_big_ball(pos: Vector2) -> BigBall:
	var b := BigBall.new()
	b.level = self
	b.position = pos
	_entities.add_child(b)
	mode.on_big_ball(b)
	return b


func clamp_player(p: Vector2, r: float) -> Vector2:
	var b := player_bounds
	return Vector2(clampf(p.x, b.position.x + r, b.end.x - r), clampf(p.y, b.position.y + r, b.end.y - r / 2))


func clamp_to_arena(p: Vector2, r: float) -> Vector2:
	return Vector2(clampf(p.x, arena.position.x + r, arena.end.x - r), clampf(p.y, arena.position.y + r, arena.end.y - r / 2))


func shake(amount: float) -> void:
	stage.shake(amount)


## A few frames of near-freeze on impactful hits.
func hitstop(duration: float) -> void:
	if autoplay:
		return
	_hitstop_left = maxf(_hitstop_left, duration)
	Engine.time_scale = 0.08


func _update_hitstop(_delta: float) -> void:
	if _hitstop_left <= 0.0:
		return
	# real time, not scaled time
	_hitstop_left -= get_process_delta_time() / maxf(Engine.time_scale, 0.01)
	if _hitstop_left <= 0.0:
		Engine.time_scale = 1.0


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_hitstop_left = 0.0
		Engine.time_scale = 1.0


## Logic point under the mouse cursor; on a touchscreen, the nearest threat.
func aim_point() -> Vector2:
	if Game.touch_mode:
		return auto_aim()
	return stage.ground_point(get_viewport().get_mouse_position(), AIM_HEIGHT)


## Nearest mouse within range (the King counts as closer, he is the real threat);
## with nobody around, a point ahead of the Nutcracker.
func auto_aim() -> Vector2:
	var best: Mouse = null
	var best_d := AUTO_AIM_RANGE
	for m in mice:
		if not is_instance_valid(m) or m.state == Mouse.State.FLEE:
			continue
		var d := player.position.distance_to(m.position) * (0.6 if m.is_king else 1.0)
		if d < best_d:
			best_d = d
			best = m
	if best:
		return best.position
	return player.position + player._face_dir * AUTO_AIM_FORWARD


## Screen position just above a character's head, for speech bubbles.
func screen_pos(who: Node2D) -> Vector2:
	var h := 3.6
	if who is Mouse:
		h = 3.2 if who.is_king else 1.7
	return stage.screen_pos(who.position, h)


func hint(key: String) -> void:
	_hints_shown[key] = true
	hud.show_hint(Loc.t(key))


func hint_once(key: String) -> void:
	if not _hints_shown.has(key):
		hint(key)


func log_bot(msg: String) -> void:
	if autoplay:
		print("[autoplay L%d %.1fs] %s" % [level_num, elapsed, msg])


## The Nutcracker says the line `key` once per level (asides and easter eggs).
func say_once(key: String) -> void:
	if _hints_shown.has(key):
		return
	_hints_shown[key] = true
	say(player, Loc.t(key))


func say(who: Node2D, text: String) -> void:
	hud.say(who, text)
