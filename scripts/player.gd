class_name Player
extends Node2D
## The Nutcracker: walks, gathers snow from the ground, throws snowballs.

signal snow_changed(value: float, max_value: float)
signal hp_changed(value: int)
signal died

const SPEED := 240.0
const ICE_ACCEL := 2.5
const GROUND_ACCEL := 18.0
const MAX_SNOW := 40.0
const SNOWBALL_COST := 2.0
const GATHER_RATE := 9.0  # snow units per second while walking on snow
const THROW_COOLDOWN := 0.22
const MAX_HP := 5
const INVULN_TIME := 1.1
const RADIUS := 16.0

var level  # Level, untyped to avoid a cyclic reference
var hp := MAX_HP
var snow := 16.0
var vel := Vector2.ZERO
var facing := 1.0
var alive := true
var _cooldown := 0.0
var _invuln := 0.0
var _walk_t := 0.0
var _empty_warned := false
var _throw_anim := 0.0
var _ball: BigBall = null
var _roll_dir := Vector2.RIGHT
# Dev-only autopilot (run with `-- --autoplay`) used to smoke-test whole levels.
var _bot := OS.get_cmdline_user_args().has("--autoplay")
var _bot_move := Vector2.ZERO
var _bot_aim := Vector2.ZERO
var _bot_fire := false
var _bot_roll := false
var _bot_roll_t := 4.0
var _bot_rolled := 0


const DRAW_SCALE := 1.2


func _ready() -> void:
	scale = Vector2.ONE * DRAW_SCALE
	var light := PointLight2D.new()
	light.texture = Fx.light_texture()
	light.texture_scale = 2.2
	light.energy = 0.45
	light.color = Color(1.0, 0.93, 0.8)
	add_child(light)


func _physics_process(delta: float) -> void:
	if not alive:
		return
	if _bot:
		_bot_think(delta)
	var input := _move_input()
	var on_ice: bool = level.field.is_ice(position)
	var accel := ICE_ACCEL if on_ice else GROUND_ACCEL
	var top_speed := SPEED * (0.7 if _ball != null else 1.0)
	vel = vel.lerp(input * top_speed, clampf(accel * delta, 0.0, 1.0))
	position += vel * delta
	position = level.clamp_to_arena(position, RADIUS)
	if absf(vel.x) > 10.0:
		facing = signf(vel.x)
	_walk_t += delta * vel.length() * 0.05
	_gather(delta)
	_cooldown -= delta
	_invuln -= delta
	_throw_anim = maxf(0.0, _throw_anim - delta * 5.0)
	_update_ball(input, delta)
	if _ball == null and _fire_held() and _cooldown <= 0.0:
		_throw(_aim_point())
	queue_redraw()


func _move_input() -> Vector2:
	return _bot_move if _bot else Input.get_vector("move_left", "move_right", "move_up", "move_down")


func _aim_point() -> Vector2:
	return _bot_aim if _bot else get_global_mouse_position()


func _fire_held() -> bool:
	return _bot_fire if _bot else Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func _roll_held() -> bool:
	return _bot_roll if _bot else Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)


func _bot_think(delta: float) -> void:
	var target = null
	var best := INF
	for m in level.mice:
		if is_instance_valid(m) and position.distance_to(m.position) < best:
			best = position.distance_to(m.position)
			target = m
	_bot_fire = false
	if level.crown_node != null and is_instance_valid(level.crown_node):
		_bot_move = (level.crown_node.position - position).normalized()
		_bot_roll = false
		return
	var to_snow := _best_snow_dir()
	if target == null:
		_bot_move = to_snow
		return
	var away: Vector2 = (position - target.position).normalized()
	var strafe := away.orthogonal()
	if best < 200.0:
		_bot_move = (away + strafe * 0.6).normalized()
	elif best > 320.0:
		_bot_move = (-away + to_snow).normalized()
	else:
		_bot_move = (strafe + to_snow * (1.0 if snow < 12.0 else 0.3)).normalized()
	_bot_aim = target.position + target.vel * 0.25 + Vector2(0, -12)
	_bot_fire = best < 480.0
	_bot_roll_t -= delta
	if _bot_roll:
		_bot_move = (-away).normalized()
		_bot_aim = target.position
		if _bot_roll_t <= 0.0:
			_bot_roll = false
			_bot_roll_t = 6.0
			_bot_rolled += 1
	elif _bot_roll_t <= 0.0 and best > 260.0:
		_bot_roll = true
		_bot_roll_t = 1.2


func _best_snow_dir() -> Vector2:
	var best_dir := Vector2.ZERO
	var best_v := -1.0
	for i in 8:
		var d := Vector2.RIGHT.rotated(TAU * i / 8.0)
		var p := position + d * 90.0
		if not level.arena.grow(-30).has_point(p):
			continue
		var v: float = level.field.snow_at(p)
		if v > best_v:
			best_v = v
			best_dir = d
	return best_dir


func _update_ball(input: Vector2, delta: float) -> void:
	var holding := _roll_held()
	if holding and _ball == null:
		_ball = level.spawn_big_ball(position + Vector2(facing * 30, 6))
		_roll_dir = Vector2(facing, 0)
	if _ball == null:
		return
	if not is_instance_valid(_ball):
		_ball = null
		return
	if input.length() > 0.1:
		_roll_dir = input.normalized()
	if holding:
		_ball.push(position + _roll_dir * (_ball.radius + 18.0) + Vector2(0, 6), delta)
	else:
		var dir := (_aim_point() - _ball.position).normalized()
		_ball.launch(dir if dir != Vector2.ZERO else _roll_dir)
		_ball = null
		_throw_anim = 1.0


func _gather(delta: float) -> void:
	if snow >= MAX_SNOW:
		return
	var moving := vel.length() > 30.0
	var rate := GATHER_RATE if moving else GATHER_RATE * 0.35
	var got: float = level.field.take(position + Vector2(0, 8), 22.0, rate * delta / 4.0)
	if got > 0.0:
		snow = minf(MAX_SNOW, snow + got * 4.0)
		_empty_warned = false
		snow_changed.emit(snow, MAX_SNOW)


func _throw(target: Vector2) -> void:
	if snow < SNOWBALL_COST:
		_cooldown = 0.35
		Sfx.play("empty")
		if not _empty_warned:
			_empty_warned = true
			level.hint("hint_empty")
		return
	snow -= SNOWBALL_COST
	snow_changed.emit(snow, MAX_SNOW)
	_cooldown = THROW_COOLDOWN
	_throw_anim = 1.0
	var dir := (target - position).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2(facing, 0)
	facing = signf(dir.x) if absf(dir.x) > 0.1 else facing
	level.spawn_snowball(position + dir * 20 + Vector2(0, -18), dir)
	Sfx.play("throw")


func hurt(from: Vector2) -> void:
	if _invuln > 0.0 or not alive:
		return
	hp -= 1
	_invuln = INVULN_TIME
	vel += (position - from).normalized() * 420.0
	hp_changed.emit(hp)
	Sfx.play("hurt", 0.02)
	level.shake(8.0)
	Fx.burst(level.fx_layer, position + Vector2(0, -20), Color(0.9, 0.2, 0.25), 14)
	if hp <= 0:
		alive = false
		died.emit()


func _draw() -> void:
	var blink := _invuln > 0.0 and int(_invuln * 14.0) % 2 == 0
	var a := 0.35 if blink else 1.0
	var bob := sin(_walk_t) * 2.0 if vel.length() > 30.0 else 0.0
	var step := sin(_walk_t) * 4.0 if vel.length() > 30.0 else 0.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
	# shadow
	_ellipse(Vector2(0, 2), 20, 7, Color(0.05, 0.02, 0.1, 0.4 * a))
	# legs + boots
	draw_rect(Rect2(-9, -14 + step * 0.3, 7, 14), Color(0.95, 0.95, 0.98, a))
	draw_rect(Rect2(2, -14 - step * 0.3, 7, 14), Color(0.95, 0.95, 0.98, a))
	draw_rect(Rect2(-10, -3 + step * 0.3, 9, 5), Color(0.08, 0.08, 0.1, a))
	draw_rect(Rect2(1, -3 - step * 0.3, 9, 5), Color(0.08, 0.08, 0.1, a))
	# coat
	var coat := Color(0.78, 0.1, 0.16, a)
	draw_rect(Rect2(-12, -40 + bob, 24, 27), coat)
	draw_rect(Rect2(-12, -18 + bob, 24, 4), Color(0.95, 0.8, 0.3, a))
	for i in 3:
		draw_circle(Vector2(0, -35 + i * 7 + bob), 1.8, Color(1.0, 0.85, 0.35, a))
	# arms (throwing arm swings)
	var arm_angle := -1.6 * _throw_anim
	draw_set_transform(Vector2(10 * facing, -36 + bob), arm_angle * facing, Vector2(facing, 1.0))
	draw_rect(Rect2(-3, 0, 6, 16), coat)
	draw_circle(Vector2(0, 17), 3.5, Color(0.98, 0.86, 0.74, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
	draw_rect(Rect2(-15, -38 + bob, 5, 16), coat)
	# epaulettes
	draw_circle(Vector2(-11, -39 + bob), 4, Color(1.0, 0.82, 0.3, a))
	draw_circle(Vector2(11, -39 + bob), 4, Color(1.0, 0.82, 0.3, a))
	# head
	var skin := Color(0.98, 0.86, 0.74, a)
	draw_rect(Rect2(-10, -60 + bob, 20, 20), skin)
	# big nutcracker jaw + white beard
	draw_rect(Rect2(-10, -46 + bob, 20, 7), Color(0.97, 0.97, 1.0, a))
	draw_line(Vector2(-7, -47 + bob), Vector2(7, -47 + bob), Color(0.2, 0.05, 0.05, a), 2.0)
	# eyes, cheeks, moustache
	draw_circle(Vector2(4, -54 + bob), 2.0, Color(0.05, 0.05, 0.1, a))
	draw_circle(Vector2(-3, -54 + bob), 2.0, Color(0.05, 0.05, 0.1, a))
	draw_circle(Vector2(7, -50 + bob), 2.2, Color(1.0, 0.55, 0.55, a * 0.8))
	draw_rect(Rect2(-4, -50 + bob, 12, 3), Color(0.97, 0.97, 1.0, a))
	# tall hat
	draw_rect(Rect2(-11, -80 + bob, 22, 22), Color(0.1, 0.1, 0.16, a))
	draw_rect(Rect2(-11, -64 + bob, 22, 4), Color(1.0, 0.82, 0.3, a))
	draw_rect(Rect2(-13, -60 + bob, 26, 3), Color(0.1, 0.1, 0.16, a))
	draw_circle(Vector2(0, -74 + bob), 3, Color(1.0, 0.82, 0.3, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	draw_colored_polygon(Fx.ellipse(c, rx, ry), col)
