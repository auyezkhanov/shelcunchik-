class_name RinkMode
extends Mode
## Lemonade River: the river is frozen into a rink with dark holes in the ice. Snowballs
## don't hurt the mice here, they shove them, and on ice a shove goes a long way.
## Push mice into the holes; bumping is sumo, and the Nutcracker can fall in too.

const HOLES := [Vector2(330, 260), Vector2(950, 250), Vector2(640, 430), Vector2(300, 590), Vector2(990, 580)]
const HOLE_R := 54.0
const GOAL := 8
const ON_ICE_AT_ONCE := 4
const TIME_LIMIT := 150.0
const BUMP := 320.0
const BUMP_COOLDOWN := 0.4
const SAFE_SPOT := Vector2(640, 150)

var _left := TIME_LIMIT
var _sunk := 0
var _spawned := 0
var _spawn_t := 0.5
var _bumped: Dictionary = {}  # mouse -> cooldown
var _over := false


func prepare_field(field: SnowField) -> void:
	field.freeze_water = false
	field.regen_rate = 0.0
	field.paint(Rect2i(0, 0, field.cols, field.rows), 0.0, 0.0, 1.0)
	# snow to scoop up along the banks
	field.paint(Rect2i(0, 0, field.cols, 7), 0.85, 0.0, 0.0)
	field.paint(Rect2i(0, 0, 4, field.rows), 0.85, 0.0, 0.0)
	field.paint(Rect2i(field.cols - 4, 0, 4, field.rows), 0.85, 0.0, 0.0)
	for h in HOLES:
		field.paint_disc(h, HOLE_R, 0.0, 1.0, 0.0, true)


func setup_player(p: Player) -> void:
	p.can_build = false
	p.can_roll = false
	p.position = SAFE_SPOT + Vector2(0, 40)


func intro_hint() -> String:
	return "hint_rink"


func start() -> void:
	level.hud.show_banner(Loc.t("rink_go"))


func tick(delta: float) -> void:
	if _over:
		return
	_left -= delta
	for m in _bumped.keys():
		_bumped[m] -= delta
		if _bumped[m] <= 0.0 or not is_instance_valid(m):
			_bumped.erase(m)
	_spawn_t -= delta
	if _spawn_t <= 0.0 and _spawned < GOAL and level.mice.size() < ON_ICE_AT_ONCE:
		_spawn_t = 1.2
		_spawned += 1
		var at: Vector2 = [Vector2(120, 150), Vector2(1160, 150), Vector2(640, 660), Vector2(120, 660), Vector2(1160, 660)][randi() % 5]
		var m: Mouse = level.spawn_mouse(at)
		m.hp = 999.0  # snowballs only push here
		m.max_hp = 999.0
	drown_check(SAFE_SPOT)
	level.hud.set_objective("mouse", "%d / %d  ·  %s" % [_sunk, GOAL, fmt_time(_left)])
	if _sunk >= GOAL:
		_over = true
		level.hud.show_banner(Loc.t("rink_won"))
		level.drop_crown(SAFE_SPOT + Vector2(0, 60))
	elif _left <= 0.0:
		_over = true
		level.hud.show_banner(Loc.t("time_up"))
		level.finish(false)


func on_mouse_defeated(_m: Mouse) -> void:
	_sunk += 1
	if _sunk == 1:
		level.hint_once("hint_rink_sunk")
	elif _sunk == 2:
		level.say_once("egg_medeu")


## Sumo: no bite, a bump. The faster one sends the other flying.
func on_mouse_touch(m: Mouse) -> void:
	if _bumped.has(m):
		return
	_bumped[m] = BUMP_COOLDOWN
	var p: Player = level.player
	var away: Vector2 = (m.position - p.position).normalized()
	var push := p.vel.dot(away)  # how hard the Nutcracker rams the mouse
	m.vel += away * (BUMP + maxf(0.0, push) * 1.2)
	p.vel -= away * BUMP * (0.9 if push < 120.0 else 0.35)
	m.rig.punch()
	Sfx.play("hit", 0.15, -3.0)
	level.shake(2.5)


func score(win: bool) -> int:
	return _sunk * 50 + (int(_left) * 3 + level.player.hp * 40 + 150 if win else 0)


# ---------- autoplay: line up mouse and hole, then throw ----------

func bot_think(p: Player, _delta: float) -> bool:
	p._bot_roll = false
	p._bot_fire = false
	if level.crown_node != null and is_instance_valid(level.crown_node):
		p._bot_move = (level.crown_node.position - p.position).normalized()
		return true
	if p.snow < 4.0:
		p._bot_move = (Vector2(p.position.x, 95) - p.position).normalized()
		return true
	var target: Mouse = null
	var best := INF
	for m in level.mice:
		if is_instance_valid(m) and p.position.distance_to(m.position) < best:
			best = p.position.distance_to(m.position)
			target = m
	if target == null:
		p._bot_move = ((SAFE_SPOT - p.position) * 0.01).limit_length(1.0)
		return true
	var hole := _nearest_hole(target.position)
	var stand := target.position + (target.position - hole).normalized() * 170.0
	stand = stand.clamp(level.arena.position + Vector2(40, 40), level.arena.end - Vector2(40, 40))
	var move := (stand - p.position).normalized()
	# keep clear of the holes
	var near := _nearest_hole(p.position)
	if p.position.distance_to(near) < HOLE_R + 70.0:
		move = (move + (p.position - near).normalized() * 2.0).normalized()
	p._bot_move = move
	p._bot_aim = target.position
	p._bot_fire = p.position.distance_to(stand) < 90.0 or best < 110.0
	return true


func _nearest_hole(at: Vector2) -> Vector2:
	var best: Vector2 = HOLES[0]
	for h in HOLES:
		if at.distance_to(h) < at.distance_to(best):
			best = h
	return best
