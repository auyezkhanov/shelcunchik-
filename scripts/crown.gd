class_name Crown
extends Node2D
## The crown the Mouse King drops. Touch it to win the level.

signal picked

var level
var _t := 0.0
var _taken := false
var _view: Node3D


func _ready() -> void:
	_view = Node3D.new()
	_view.add_child(Models.crown(1.6))
	var light := OmniLight3D.new()
	light.position = Vector3(0, 0.4, 0)
	light.light_color = Color(1.0, 0.82, 0.4)
	light.light_energy = 2.2
	light.omni_range = 4.0
	_view.add_child(light)
	level.stage.entities.add_child(_view)


func _exit_tree() -> void:
	if is_instance_valid(_view):
		_view.queue_free()


func _process(delta: float) -> void:
	_t += delta
	_view.position = Stage.to3d(position, 0.7 + sin(_t * 3.0) * 0.15)
	_view.rotation.y = _t * 1.6
	if _taken:
		return
	if level.player.alive and position.distance_to(level.player.position) < 34.0:
		_taken = true
		Sfx.play("crown", 0.0)
		Fx.burst(level.fx_layer, position, Color(1.0, 0.85, 0.3), 36, 280.0, 0.8)
		picked.emit()
		queue_free()
