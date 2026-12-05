class_name Snowball
extends Node2D
## A thrown snowball. Hits the first mouse it touches; leaves a bit of snow where it breaks.

const SPEED := 620.0
const LIFETIME := 0.85
const DAMAGE := 1.0
const START_H := 1.45  # leaves the hand at shoulder height
const END_H := 0.45
const ARC_H := 0.5
const MIN_LIFETIME := 0.1

var level
var dir := Vector2.RIGHT
var _life := LIFETIME
var _lifetime := LIFETIME
var _ball: MeshInstance3D


func _ready() -> void:
	_ball = MeshInstance3D.new()
	_ball.mesh = Models.sphere(0.17)
	_ball.material_override = Models.mat(Color(0.97, 0.98, 1.0), 0.6, 0.0, 0.25)
	level.stage.entities.add_child(_ball)
	_sync()


## Flight time so the ball comes down at the aimed point (within limits).
func set_range(distance: float) -> void:
	_lifetime = clampf(distance / SPEED, MIN_LIFETIME, LIFETIME)
	_life = _lifetime


func _exit_tree() -> void:
	if is_instance_valid(_ball):
		_ball.queue_free()


func _height() -> float:
	var k := 1.0 - _life / _lifetime
	return lerpf(START_H, END_H, k) + sin(k * PI) * ARC_H


func _sync() -> void:
	_ball.position = Stage.to3d(position, _height())


func _physics_process(delta: float) -> void:
	position += dir * SPEED * delta
	_life -= delta
	_sync()
	for m in level.mice.duplicate():
		if not is_instance_valid(m):
			continue
		if position.distance_to(m.position) < m.radius + 10.0:
			m.hit(DAMAGE, dir)
			_pop(true)
			return
	if _life <= 0.0 or not level.arena.grow(40).has_point(position):
		_pop(false)


func _pop(hit_something: bool) -> void:
	Fx.burst(level.fx_layer, position, Color(0.95, 0.97, 1.0), 12 if hit_something else 7, 150.0, _height())
	if hit_something:
		Sfx.play("hit", 0.12, -4.0)
	level.mode.on_snowball_landed(position, hit_something)
	queue_free()
