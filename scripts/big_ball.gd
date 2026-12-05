class_name BigBall
extends Node2D
## A snowball the player rolls: grows while pushed over snow, then flies and bowls mice over.

const MIN_R := 10.0
const MAX_R := 46.0
const GROW_PER_PX := 0.07  # growth factor per unit of snow picked up
const LAUNCH_SPEED := 560.0
const FRICTION := 260.0


var level
var radius := MIN_R
var rolling := true  # true while held by the player
var vel := Vector2.ZERO
var friction := FRICTION
var _hit: Array = []
var _view: Node3D
var _ball: Node3D


func _ready() -> void:
	_view = Node3D.new()
	_ball = Node3D.new()
	_view.add_child(_ball)
	var snow := Models.mat(Color(0.95, 0.97, 1.0), 0.75, 0.0, 0.08)
	var lump := Models.mat(Color(0.82, 0.87, 0.98), 0.85)
	Models.add(_ball, Models.sphere(1.0), snow, Vector3.ZERO)
	# lumps make the rolling visible
	for i in 7:
		var d := Vector3(sin(i * 2.4), cos(i * 1.7), sin(i * 3.1 + 1.0)).normalized()
		Models.add(_ball, Models.sphere(0.22), lump, d * 0.9)
	level.stage.entities.add_child(_view)
	_sync(Vector2.ZERO)


func _exit_tree() -> void:
	if is_instance_valid(_view):
		_view.queue_free()


func _sync(moved: Vector2) -> void:
	var r := radius * Stage.U
	_view.position = Stage.to3d(position, r)
	_ball.scale = Vector3.ONE * r
	if moved.length() > 0.001:
		var axis := Vector3(moved.y, 0, -moved.x).normalized()
		_ball.global_rotate(axis, moved.length() * Stage.U / r)


func push(to: Vector2, delta: float) -> void:
	var moved := to - position
	position = to
	if moved.length() > 0.1 and radius < MAX_R:
		var got: float = level.field.take(position, radius * 0.8, moved.length() * 0.02)
		radius = minf(MAX_R, radius + got * GROW_PER_PX * 50.0)
	_sync(moved)


func launch(dir: Vector2) -> void:
	rolling = false
	vel = dir * LAUNCH_SPEED
	Sfx.play("dash", 0.1)


func _physics_process(delta: float) -> void:
	if rolling:
		return
	var moved := vel * delta
	position += moved
	var speed := vel.length()
	speed = maxf(0.0, speed - friction * delta)
	vel = vel.normalized() * speed
	_sync(moved)
	for m in level.mice.duplicate():
		if not is_instance_valid(m) or _hit.has(m):
			continue
		if position.distance_to(m.position) < radius + m.radius:
			_hit.append(m)
			var dmg := 1.0 + radius / 8.0
			m.hit(dmg, vel.normalized())
			level.shake(3.0 + 6.0 * radius / MAX_R)
			level.hitstop(0.06)
	if speed < 40.0 or not level.arena.grow(-radius).has_point(position):
		_break()


func _break() -> void:
	Fx.burst(level.fx_layer, position, Color(0.95, 0.97, 1.0), int(radius), 240.0, radius * Stage.U)
	Sfx.play("hit", 0.1)
	level.field.add(position, radius * 1.2, 0.9)
	queue_free()
