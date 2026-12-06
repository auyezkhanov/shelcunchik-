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
## What the current mini-game allows.
var can_throw := true
var can_roll := true
var can_build := true
var speed_mul := 1.0
## >= 0: the rig holds this walk-cycle speed whatever he does (sitting on a sled).
var pose_speed := -1.0
var _cooldown := 0.0
var _invuln := 0.0
var _walk_t := 0.0
var _empty_warned := false
var _throw_anim := 0.0
var _ball: BigBall = null
var _roll_dir := Vector2.RIGHT
# Dev-only autopilot (run with `-- --autoplay`) used to smoke-test whole levels.
var _bot := OS.get_cmdline_user_args().has("--autoplay")
## The co-op partner's Nutcracker: steered over the network (Coop), aims by itself and
## cannot be hurt, so a dropped connection never costs the host a life.
var helper := false
const HELPER_AIM_RANGE := 520.0
var _bot_move := Vector2.ZERO
var _bot_aim := Vector2.ZERO
var _bot_fire := false
var _bot_roll := false
var _bot_roll_t := 4.0
var _bot_rolled := 0


const FACE_HOLD := 0.35  # seconds the model keeps facing its throw direction
const RIG_SCALE := 1.35
const WALL_COST := 8.0
const STUN_TIME := 0.15
const STUN_ACCEL := 3.0
const KNOCKBACK := 420.0
const WALL_COOLDOWN := 0.6
const WALL_DISTANCE := 52.0

var rig: NutcrackerRig
var _face_dir := Vector2.DOWN
var _face_hold := 0.0
var _wall_cd := 0.0
var _stun := 0.0
var _bot_build_t := 5.0
var _bot_build := false


func _ready() -> void:
	rig = NutcrackerRig.new()
	rig.scale = Vector3.ONE * RIG_SCALE
	level.stage.entities.add_child(rig)
	if helper:
		_bot = true
		# a blue pennant over the shako tells the two Nutcrackers apart
		var blue := Models.mat(Color(0.3, 0.65, 1.0), 0.3, 0.0, 1.2)
		Models.add(rig, Models.cyl(0.015, 0.015, 0.5, 6), Models.gold(), Vector3(0, 2.95, 0))
		Models.add(rig, Models.prism(Vector3(0.34, 0.22, 0.03)), blue, Vector3(0.18, 3.1, 0), Vector3.ONE, Vector3(0, 0, -PI / 2))
	_sync_rig(0.0)


func _exit_tree() -> void:
	if is_instance_valid(rig):
		rig.queue_free()


func _process(delta: float) -> void:
	_sync_rig(delta)


func _sync_rig(delta: float) -> void:
	_face_hold -= delta
	if _face_hold <= 0.0 and vel.length() > 30.0:
		_face_dir = vel.normalized()
	rig.position = Stage.to3d(position)
	var want := Stage.yaw_for(_face_dir)
	rig.rotation.y = lerp_angle(rig.rotation.y, want, clampf(delta * 14.0, 0.0, 1.0)) if delta > 0.0 else want
	var blink := _invuln > 0.0 and int(_invuln * 14.0) % 2 == 0
	rig.visible = not blink
	var walk := clampf(vel.length() / SPEED, 0.0, 1.0) if pose_speed < 0.0 else pose_speed
	rig.animate(delta, walk, _throw_anim)


func _physics_process(delta: float) -> void:
	if not alive:
		return
	if not level.is_playing():
		vel = vel.lerp(Vector2.ZERO, clampf(GROUND_ACCEL * delta, 0.0, 1.0))
		return
	if helper:
		_helper_think()
	elif _bot and not level.mode.bot_think(self, delta):
		_bot_think(delta)
	var input := _move_input()
	var on_ice: bool = level.field.is_ice(position)
	var accel := ICE_ACCEL if on_ice else GROUND_ACCEL
	if _stun > 0.0:
		accel = STUN_ACCEL
	_stun -= delta
	var top_speed := SPEED * speed_mul * (0.7 if _ball != null else 1.0)
	vel = vel.lerp(input * top_speed, clampf(accel * delta, 0.0, 1.0))
	position += vel * delta
	position = level.clamp_player(position, RADIUS)
	if absf(vel.x) > 10.0:
		facing = signf(vel.x)
	_walk_t += delta * vel.length() * 0.05
	_gather(delta)
	_cooldown -= delta
	_invuln -= delta
	_throw_anim = maxf(0.0, _throw_anim - delta * 5.0)
	_update_ball(input, delta)
	if _ball == null and can_throw and _fire_held() and _cooldown <= 0.0:
		_throw(_aim_point())
	_wall_cd -= delta
	if can_build and _build_pressed() and _wall_cd <= 0.0:
		_build_wall()


func _helper_think() -> void:
	_bot_move = Coop.move
	_bot_fire = Coop.fire
	_bot_roll = Coop.roll
	_bot_build = Coop.build
	var best_d := HELPER_AIM_RANGE
	_bot_aim = position + _face_dir * 200.0
	for m in level.mice:
		if not is_instance_valid(m) or m.state == Mouse.State.FLEE:
			continue
		var d := position.distance_to(m.position)
		if d < best_d:
			best_d = d
			_bot_aim = m.position


func _move_input() -> Vector2:
	if _bot:
		return _bot_move
	var keys := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	return level.touch.move if level.touch.move != Vector2.ZERO else keys


func _aim_point() -> Vector2:
	return _bot_aim if _bot else level.aim_point()


func _fire_held() -> bool:
	if _bot:
		return _bot_fire
	# a touch also emulates a left click, so the mouse is ignored in touch mode
	return level.touch.fire if Game.touch_mode else Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func _build_pressed() -> bool:
	if _bot:
		var b := _bot_build
		_bot_build = false
		return b
	return Input.is_action_pressed("build") or level.touch.build


func _build_wall() -> void:
	_wall_cd = WALL_COOLDOWN
	if snow < WALL_COST:
		Sfx.play("empty")
		level.hint_once("hint_wall_snow")
		return
	snow -= WALL_COST
	snow_changed.emit(snow, MAX_SNOW)
	_throw_anim = 1.0
	level.spawn_wall(position + _face_dir * WALL_DISTANCE, _face_dir)
	Sfx.play("throw", 0.1, -2.0)


func _roll_held() -> bool:
	if _bot:
		return _bot_roll
	return level.touch.roll if Game.touch_mode else Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)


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
	_bot_aim = target.position + target.vel * 0.25
	_bot_build_t -= delta
	if _bot_build_t <= 0.0 and best < 170.0 and snow > 14.0:
		_bot_build_t = 5.0
		_face_dir = (target.position - position).normalized()
		_bot_build = true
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
	var holding := _roll_held() and can_roll
	if holding and _ball == null:
		_ball = level.spawn_big_ball(position + _face_dir * 30)
		_roll_dir = _face_dir
	if _ball == null:
		return
	if not is_instance_valid(_ball):
		_ball = null
		return
	if input.length() > 0.1:
		_roll_dir = input.normalized()
	if holding:
		_ball.push(position + _roll_dir * (_ball.radius + 18.0), delta)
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
	var got: float = level.field.take(position, 22.0, rate * delta / 4.0)
	if got > 0.0:
		snow = minf(MAX_SNOW, snow + got * 4.0)
		_empty_warned = false
		snow_changed.emit(snow, MAX_SNOW)


func _throw(target: Vector2) -> void:
	if snow < SNOWBALL_COST:
		_cooldown = 0.35
		Sfx.play("empty")
		if not _empty_warned and not helper:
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
	_face_dir = dir
	_face_hold = FACE_HOLD
	level.spawn_snowball(position + dir * 20, dir, position.distance_to(target))
	Sfx.play("throw")


func hurt(from: Vector2) -> void:
	if _invuln > 0.0 or not alive or helper:
		return
	hp -= 1
	_invuln = INVULN_TIME
	vel += (position - from).normalized() * KNOCKBACK
	_stun = STUN_TIME
	level.hitstop(0.08)
	hp_changed.emit(hp)
	Sfx.play("hurt", 0.02)
	level.shake(8.0)
	Fx.burst(level.fx_layer, position, Color(0.95, 0.25, 0.3), 14, 160.0, 1.4)
	if hp <= 0:
		alive = false
		if _ball != null and is_instance_valid(_ball):
			_ball.launch(_roll_dir)
			_ball = null
		died.emit()
