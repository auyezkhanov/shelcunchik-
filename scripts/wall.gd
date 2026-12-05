class_name SnowWall
extends Node2D
## A snow wall the Nutcracker builds. Blocks mice (they chew through it), breaks on a
## king's charge, and gives its snow back to the ground when it falls.

const HALF_LENGTH := 46.0  # logic px from the centre to each end
const THICKNESS := 14.0
const MAX_HP := 4.0
const CHEW_DPS := 1.0  # damage per second from each mouse pressing on it
const BLOCK_SIZE := Vector3(0.62, 0.42, 0.72)

var level
var axis := Vector2.RIGHT  # along the wall
var hp := MAX_HP
var _view: Node3D
var _blocks: Node3D
var _shake := 0.0


func _ready() -> void:
	_view = Node3D.new()
	_blocks = Node3D.new()
	_view.add_child(_blocks)
	var snow := Models.mat(Color(0.9, 0.93, 1.0), 0.8)
	var snow2 := Models.mat(Color(0.8, 0.85, 0.98), 0.85)
	# two staggered rows of snow bricks, the wall runs along local X
	for i in 4:
		Models.add(_blocks, Models.box(BLOCK_SIZE), snow if i % 2 == 0 else snow2, Vector3((i - 1.5) * 0.6, 0.21, 0))
	for i in 3:
		Models.add(_blocks, Models.box(BLOCK_SIZE * 0.95), snow2 if i % 2 == 0 else snow, Vector3((i - 1.0) * 0.6, 0.61, 0.02))
	Models.add(_blocks, Models.sphere(0.35), snow, Vector3(0, 0.82, 0), Vector3(2.6, 0.35, 0.8))
	_view.position = Stage.to3d(position)
	_view.rotation.y = -atan2(axis.y, axis.x)
	_blocks.scale = Vector3(1, 0.05, 1)
	level.stage.entities.add_child(_view)
	var tw := _view.create_tween()
	tw.tween_property(_blocks, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.burst(level.fx_layer, position, Color(0.95, 0.97, 1.0), 14, 140.0, 0.3)


func _exit_tree() -> void:
	if is_instance_valid(_view):
		_view.queue_free()


func _process(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta * 4.0)
	_blocks.position.x = sin(Time.get_ticks_msec() * 0.06) * 0.04 * _shake


## Closest point of the wall's centre line to `p`.
func closest_point(p: Vector2) -> Vector2:
	var t := clampf((p - position).dot(axis), -HALF_LENGTH, HALF_LENGTH)
	return position + axis * t


## Pushes a circle of radius `r` at `p` out of the wall. Returns the corrected position.
func push_out(p: Vector2, r: float) -> Vector2:
	var c := closest_point(p)
	var d := p - c
	var min_d := r + THICKNESS
	if d.length() >= min_d:
		return p
	var n := d.normalized() if d.length() > 0.01 else axis.orthogonal()
	return c + n * min_d


func touches(p: Vector2, r: float) -> bool:
	return p.distance_to(closest_point(p)) < r + THICKNESS + 2.0


func damage(amount: float) -> void:
	hp -= amount
	_shake = 1.0
	_blocks.scale.y = clampf(0.45 + 0.55 * hp / MAX_HP, 0.45, 1.0)
	if hp <= 0.0:
		crumble()


func crumble() -> void:
	if is_queued_for_deletion():
		return
	Fx.burst(level.fx_layer, position, Color(0.95, 0.97, 1.0), 26, 220.0, 0.5)
	Sfx.play("crumble", 0.1)
	Sfx.play("hit", 0.1)
	level.field.add(position, HALF_LENGTH, 0.8)
	level.walls.erase(self)
	queue_free()
