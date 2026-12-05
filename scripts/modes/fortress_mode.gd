class_name FortressMode
extends Mode
## Gingerbread Town: the mice want the Christmas tree in the middle of the square, not the
## Nutcracker. Hold them off with snowballs and snow walls until the clock runs out;
## every mouse that reaches the tree gnaws at it.

const TREE_AT := Vector2(640, 400)
const TREE_R := 46.0
const TREE_HP := 25.0
const SURVIVE := 60.0
const GNAW_DPS := 0.6
const FIRST_GAP := 1.8
const LAST_GAP := 0.5

var _tree_hp := TREE_HP
var _left := SURVIVE
var _spawn_t := 1.0
var _tree_view: Node3D
var _shake := 0.0
var _won := false


func prepare_field(field: SnowField) -> void:
	field.take(TREE_AT, TREE_R + 20.0, 999.0)  # a cleared square around the tree


func setup_player(player: Player) -> void:
	player.position = TREE_AT + Vector2(0, 90)


func intro_hint() -> String:
	return "hint_fortress"


func start() -> void:
	_tree_view = Kit.gift_tree(RandomNumberGenerator.new())
	_tree_view.position = Stage.to3d(TREE_AT)
	level.stage.entities.add_child(_tree_view)
	var glow := Models.ground_glow(Color(1.0, 0.7, 0.35, 0.5), 3.0)
	glow.position = Vector3(0, 0.05, 0)
	_tree_view.add_child(glow)
	level.hud.show_banner(Loc.t("fortress_go"))
	Sfx.play("wave", 0.0, -4.0)


func mouse_target(m: Mouse) -> Vector2:
	# mice go for the tree; one that has bumped into the Nutcracker keeps on going
	return TREE_AT if not m.is_king else level.player.position


func tick(delta: float) -> void:
	if _won:
		return
	_left -= delta
	_tick_spawning(delta)
	_gnaw(delta)
	if _tree_view:
		_shake = maxf(0.0, _shake - delta * 4.0)
		_tree_view.rotation.z = sin(level.elapsed * 40.0) * 0.04 * _shake
	level.hud.set_objective("gift", "%d / %d  ·  %s" % [ceili(_tree_hp), int(TREE_HP), fmt_time(_left)])
	if _tree_hp <= 0.0:
		level.hud.show_banner(Loc.t("fortress_lost"))
		level.finish(false)
	elif _left <= 0.0:
		_win()


func _tick_spawning(delta: float) -> void:
	_spawn_t -= delta
	if _spawn_t > 0.0:
		return
	var k := 1.0 - _left / SURVIVE
	_spawn_t = lerpf(FIRST_GAP, LAST_GAP, k)
	var at: Vector2 = Level.SPAWNS[randi() % Level.SPAWNS.size()]
	level.spawn_mouse(at, randf() < float(level.cfg.get("candle", 0.0)) * 0.5)


func _gnaw(delta: float) -> void:
	var biting := 0
	for m in level.mice:
		if not is_instance_valid(m):
			continue
		var d: Vector2 = m.position - TREE_AT
		var reach: float = TREE_R + m.radius
		if d.length() < reach:
			m.position = TREE_AT + d.normalized() * reach
			biting += 1
	if biting > 0:
		_tree_hp -= GNAW_DPS * biting * delta
		_shake = 1.0
		level.hint_once("hint_fortress_bite")
		if randf() < delta * 6.0:
			Fx.burst(level.fx_layer, TREE_AT + Vector2(randf_range(-30, 30), randf_range(-10, 20)), Color(0.3, 0.6, 0.35), 4, 90.0, 1.0)


func _win() -> void:
	_won = true
	level.hud.show_banner(Loc.t("fortress_won"))
	for m in level.mice.duplicate():
		if is_instance_valid(m):
			m._on_defeated()
	level.drop_crown(TREE_AT + Vector2(0, TREE_R + 40))


func score(win: bool) -> int:
	return level.kills * 10 + int(_tree_hp) * 20 + (200 + level.player.hp * 40 if win else 0)


# ---------- autoplay ----------

func bot_think(p: Player, delta: float) -> bool:
	if level.crown_node != null and is_instance_valid(level.crown_node):
		p._bot_move = (level.crown_node.position - p.position).normalized()
		p._bot_fire = false
		return true
	# the mouse closest to the tree is the threat
	var threat: Mouse = null
	var best := INF
	for m in level.mice:
		if is_instance_valid(m) and m.position.distance_to(TREE_AT) < best:
			best = m.position.distance_to(TREE_AT)
			threat = m
	var guard := TREE_AT + Vector2(0, 110)
	if threat:
		guard = TREE_AT + (threat.position - TREE_AT).normalized() * 120.0
		p._bot_aim = threat.position + threat.vel * 0.2
		p._bot_fire = p.position.distance_to(threat.position) < 460.0
		p._bot_build_t -= delta
		if p._bot_build_t <= 0.0 and best < 220.0 and p.snow > 14.0:
			p._bot_build_t = 3.0
			p._face_dir = (threat.position - p.position).normalized()
			p._bot_build = true
	else:
		p._bot_fire = false
	var to_guard := guard - p.position
	p._bot_move = to_guard.normalized() if to_guard.length() > 30.0 else Vector2.ZERO
	if p.snow < 8.0:
		p._bot_move = (p._bot_move + p._best_snow_dir() * 1.5).normalized()
	p._bot_roll = false
	return true
