class_name Crown
extends Node2D
## The crown the Mouse King drops. Touch it to win the level.

signal picked

var level
var _t := 0.0
var _taken := false


func _ready() -> void:
	var light := PointLight2D.new()
	light.texture = Fx.light_texture()
	light.texture_scale = 1.6
	light.energy = 1.3
	light.color = Color(1.0, 0.85, 0.4)
	add_child(light)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _taken:
		return
	if level.player.alive and position.distance_to(level.player.position) < 34.0:
		_taken = true
		Sfx.play("crown", 0.0)
		Fx.burst(level.fx_layer, position + Vector2(0, -20), Color(1.0, 0.85, 0.3), 30, 260.0)
		picked.emit()
		queue_free()


func _draw() -> void:
	var y := -20.0 + sin(_t * 3.0) * 5.0
	draw_colored_polygon(Fx.ellipse(Vector2(0, 4), 16, 5), Color(0, 0, 0, 0.3))
	var s := 1.6
	var base := Vector2(0, y + 10)
	var pts := PackedVector2Array([
		base + Vector2(-12, 0) * s, base + Vector2(-12, -12) * s, base + Vector2(-6, -6) * s,
		base + Vector2(0, -16) * s, base + Vector2(6, -6) * s, base + Vector2(12, -12) * s, base + Vector2(12, 0) * s])
	draw_colored_polygon(pts, Color(1.0, 0.8, 0.22))
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.7, 0.45, 0.05), 2.0)
	draw_circle(base + Vector2(0, -5) * s, 3.0, Color(0.85, 0.1, 0.25))
	var glow := 0.5 + 0.5 * sin(_t * 6.0)
	draw_circle(base + Vector2(-8, -14) * s, 2.0 + glow, Color(1, 1, 1, 0.8))
