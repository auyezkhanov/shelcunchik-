class_name BattleMode
extends Mode
## Snowball battle: waves of mice, then the Mouse King; beat him and pick up his crown.
## With no waves in the config it is the final boss fight: the King comes at once,
## calls in reinforcements every `summon` seconds and gets angrier as he weakens.

enum Phase { WAVES, BREATHER, KING, CROWN }

const SPAWN_INTERVAL := 0.7
const BREATHER_TIME := 2.5

var _phase := Phase.WAVES
var _phase_t := 0.0
var _wave := 0
var _to_spawn := 0
var _spawn_t := 0.0
var _spawned_in_wave := 0
var _throw_hint_done := false
var _summon_t := 0.0
var _enraged := false


func start() -> void:
	if OS.get_cmdline_user_args().has("--king") or level.cfg["waves"].is_empty():
		_spawn_king()
	else:
		_start_wave(0)


func tick(delta: float) -> void:
	_phase_t += delta
	match _phase:
		Phase.WAVES:
			_tick_spawning(delta)
			if not _throw_hint_done and level.elapsed > 4.0:
				_throw_hint_done = true
				level.hint(level.cfg.get("hint", "hint_throw"))
			if _to_spawn == 0 and level.mice.is_empty():
				if _wave + 1 < level.cfg["waves"].size():
					_start_wave(_wave + 1)
				else:
					_start_breather()
		Phase.BREATHER:
			if _phase_t >= BREATHER_TIME:
				_spawn_king()
		Phase.KING:
			_tick_boss(delta)
	var left: int = _to_spawn + level.mice.size()
	if _phase == Phase.WAVES:
		level.hud.set_objective("mouse", "%s  ·  %d" % [Loc.t("wave") % (_wave + 1), left])
	else:
		level.hud.set_objective("", "")


## A short calm before the boss: banner, rumble, fresh snow to restock.
func _start_breather() -> void:
	_phase = Phase.BREATHER
	_phase_t = 0.0
	level.hud.show_banner(Loc.t("king_coming"))
	level.shake(3.0)
	var a: Rect2 = level.arena
	for i in 10:
		level.field.add(Vector2(randf_range(a.position.x + 60, a.end.x - 60), randf_range(a.position.y + 60, a.end.y - 60)), 40.0, 0.7)


func _start_wave(i: int) -> void:
	_wave = i
	_phase = Phase.WAVES
	_phase_t = 0.0
	_to_spawn = level.cfg["waves"][i]
	_spawned_in_wave = 0
	_spawn_t = 0.3
	level.hud.show_banner(Loc.t("wave") % (i + 1))
	Sfx.play("wave", 0.0, -4.0)
	level.log_bot("wave %d (%d mice)" % [i + 1, _to_spawn])


func _tick_spawning(delta: float) -> void:
	if _to_spawn <= 0:
		return
	_spawn_t -= delta
	if _spawn_t > 0.0:
		return
	_spawn_t = SPAWN_INTERVAL
	_to_spawn -= 1
	# teach before testing: the first wave brings exactly one candle mouse (the first one)
	var candle_ratio := float(level.cfg.get("candle", 0.0))
	var candle: bool = (_spawned_in_wave == 0) if (_wave == 0 and candle_ratio > 0.0) else randf() < candle_ratio
	_spawned_in_wave += 1
	level.spawn_mouse(Level.SPAWNS[randi() % Level.SPAWNS.size()], candle)


func _spawn_king() -> void:
	_phase = Phase.KING
	var k := Mouse.new()
	k.level = level
	k.setup_king(level.cfg["king_hp"], 8 - level.level_num)
	k.position = Vector2(640, 110)
	k.defeated.connect(_on_king_defeated)
	level.king = k
	level.mice.append(k)
	level.add_entity(k)
	Sfx.play("roar", 0.0)
	Sfx.play_music("boss")
	level.shake(6.0)
	level.hud.show_banner(Loc.t("king"))
	level.hint("hint_king" if not level.cfg["waves"].is_empty() else level.cfg.get("hint", "hint_king"))
	level.say(k, Loc.t("king_intro"))
	_summon_t = float(level.cfg.get("summon", 0.0))
	level.log_bot("king spawned, hp %.0f" % k.hp)


## Final boss only: reinforcements, and a faster, angrier King below half health.
func _tick_boss(delta: float) -> void:
	var every := float(level.cfg.get("summon", 0.0))
	var k: Mouse = level.king
	if every <= 0.0 or k == null or not is_instance_valid(k):
		return
	if not _enraged and k.hp <= k.max_hp * 0.5:
		_enraged = true
		k.speed *= 1.35
		k.dash_every *= 0.6
		level.hud.show_banner(Loc.t("king_rage"))
		level.shake(8.0)
		Sfx.play("roar", 0.0)
	_summon_t -= delta
	if _summon_t <= 0.0:
		_summon_t = every * (0.65 if _enraged else 1.0)
		for i in (3 if _enraged else 2):
			level.spawn_mouse(Level.SPAWNS[randi() % Level.SPAWNS.size()], randf() < 0.5)
		level.say(k, Loc.t("king_summon"))


func _on_king_defeated(k: Mouse) -> void:
	level.mice.erase(k)
	_phase = Phase.CROWN
	for m in level.mice.duplicate():
		if is_instance_valid(m):
			m._on_defeated()
	level.drop_crown(k.position + Vector2(0, 30))
	level.log_bot("king defeated, crown dropped")
