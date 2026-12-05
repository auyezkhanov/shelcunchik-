class_name Mouse
extends Node2D
## A mouse soldier, or (is_king = true) the Mouse King himself.

signal defeated(mouse: Mouse)

enum State { CHASE, WINDUP, DASH, FLEE }

var level
var is_king := false
var hp := 2.0
var max_hp := 2.0
var speed := 95.0
var radius := 14.0
var crowns_left := 7  # king only: crowns still on his heads
var vel := Vector2.ZERO
var state := State.CHASE
var _flash := 0.0
var _stun := 0.0
var _t := 0.0
var _wobble := randf() * TAU
var _dash_timer := 3.0
var _state_t := 0.0
var _dash_dir := Vector2.ZERO
var _said_half := false
var has_candle := false
## Pins (bowling) and the like: stands still and does not bite.
var passive := false
## Seconds between the King's charges (randomised a little each time).
var dash_every := 3.0

const MELT_RADIUS := 26.0
const CHEW_DPS_MUL := SnowWall.CHEW_DPS
const STUN_TIME := 0.2
const KNOCK_MOUSE := 300.0
const KNOCK_KING := 140.0
const STUN_GRIP := 2.5
const MELT_RATE := 1.4


var rig: MouseRig
var _face_dir := Vector2.DOWN


func _ready() -> void:
	rig = MouseRig.new(is_king, has_candle)
	level.stage.entities.add_child(rig)
	_sync_rig(0.0)


func _exit_tree() -> void:
	if is_instance_valid(rig):
		rig.queue_free()


func _process(delta: float) -> void:
	_sync_rig(delta)


func _sync_rig(delta: float) -> void:
	if vel.length() > 15.0:
		_face_dir = vel.normalized()
	if state == State.WINDUP:
		_face_dir = _dash_dir
	rig.position = Stage.to3d(position)
	var want := Stage.yaw_for(_face_dir)
	rig.rotation.y = lerp_angle(rig.rotation.y, want, clampf(delta * 10.0, 0.0, 1.0)) if delta > 0.0 else want
	if is_king:
		rig.set_crowns(crowns_left)
	var dash := Vector3(_dash_dir.x, 0, _dash_dir.y) if state == State.WINDUP else Vector3.ZERO
	rig.animate(delta, clampf(vel.length() / 120.0, 0.0, 1.0), dash, _flash)


func setup_king(king_hp: float, crowns: int) -> void:
	is_king = true
	hp = king_hp
	max_hp = king_hp
	speed = 85.0
	radius = 30.0
	crowns_left = crowns


func _physics_process(delta: float) -> void:
	_t += delta
	_flash = maxf(0.0, _flash - delta * 6.0)
	_stun = maxf(0.0, _stun - delta)
	var player = level.player
	if passive:
		vel = vel.lerp(Vector2.ZERO, clampf(6.0 * delta, 0.0, 1.0))
		position += vel * delta
		return
	if state == State.FLEE:
		_flee(delta)
		return
	if is_king:
		_king_logic(delta, player)
	else:
		_chase(delta, player)
	if has_candle:
		level.field.melt(position, MELT_RADIUS, MELT_RATE * delta)
	# separation from other mice
	for other in level.mice:
		if other == self:
			continue
		var d: Vector2 = position - other.position
		var min_d: float = radius + other.radius
		if d.length() < min_d and d.length() > 0.01:
			position += d.normalized() * (min_d - d.length()) * 0.5
	position += vel * delta
	_collide_walls(delta)
	position = level.clamp_to_arena(position, radius)
	if player.alive and position.distance_to(player.position) < radius + 14.0:
		level.mode.on_mouse_touch(self)


func _collide_walls(delta: float) -> void:
	for w in level.walls.duplicate():
		if not is_instance_valid(w) or not w.touches(position, radius):
			continue
		if is_king and state == State.DASH:
			w.crumble()  # a charging king bursts straight through
			level.shake(6.0)
			continue
		position = w.push_out(position, radius)
		w.damage(CHEW_DPS_MUL * delta * (3.0 if is_king else 1.0))


func _chase(delta: float, player) -> void:
	var to: Vector2 = (level.mode.mouse_target(self) - position).normalized()
	var side := to.orthogonal() * sin(_t * 3.0 + _wobble) * 0.45
	var desired := (to + side).normalized() * speed
	var grip := 1.0 if level.field.is_ice(position) else 6.0  # mice slide on ice
	if _stun > 0.0:
		grip = minf(grip, STUN_GRIP)  # let the knockback read
	vel = vel.lerp(desired, clampf(grip * delta, 0.0, 1.0))


func _king_logic(delta: float, player) -> void:
	_state_t += delta
	match state:
		State.CHASE:
			_chase(delta, player)
			_dash_timer -= delta
			if _dash_timer <= 0.0:
				state = State.WINDUP
				_state_t = 0.0
				_dash_dir = (player.position - position).normalized()
				Sfx.play("roar", 0.05)
				level.hint_once("hint_charge")
		State.WINDUP:
			vel = vel.lerp(Vector2.ZERO, 8.0 * delta)
			_dash_dir = _dash_dir.lerp((player.position - position).normalized(), 3.0 * delta).normalized()
			if _state_t > 0.7:
				state = State.DASH
				_state_t = 0.0
				Sfx.play("dash")
				level.shake(5.0)
		State.DASH:
			vel = _dash_dir * 560.0
			if _state_t > 0.42:
				state = State.CHASE
				_state_t = 0.0
				_dash_timer = dash_every * randf_range(0.8, 1.2)


func _flee(delta: float) -> void:
	vel = Vector2(0, -260)
	position += vel * delta
	if position.y < -80:
		queue_free()


func hit(damage: float, dir: Vector2) -> void:
	if state == State.FLEE:
		return
	hp -= damage
	_flash = 1.0
	_stun = STUN_TIME
	rig.punch()
	vel += dir * (KNOCK_KING if is_king else KNOCK_MOUSE)
	if hp > 0.0:
		level.hitstop(0.03)
	if hp <= 0.0:
		_on_defeated()
		return
	Sfx.play("squeak" if not is_king else "hit", 0.15)
	if is_king and not _said_half and hp <= max_hp * 0.5:
		_said_half = true
		level.say(self, Loc.t("king_half"))


## Fell into water: gone with a splash (the King just loses a crown's worth of pride).
func drown() -> void:
	if is_king:
		hit(max_hp * 0.25, Vector2.UP)
		return
	Sfx.play("squeak", 0.1)
	defeated.emit(self)
	queue_free()


func _on_defeated() -> void:
	if is_king:
		state = State.FLEE
		crowns_left -= 1
		Sfx.play("roar", 0.0)
		level.shake(10.0)
		level.hitstop(0.12)
		var line := Loc.t("king_flee_last") if crowns_left <= 0 else Loc.t("king_flee") % crowns_left
		level.say(self, line)
		defeated.emit(self)
		return
	Sfx.play("die", 0.1)
	Fx.burst(level.fx_layer, position, Color(0.72, 0.7, 0.8), 18, 200.0, 0.5)
	level.hitstop(0.05)
	defeated.emit(self)
	queue_free()
