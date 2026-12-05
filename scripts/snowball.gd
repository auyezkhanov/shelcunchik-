class_name Snowball
extends Node2D
## A thrown snowball. Hits the first mouse it touches; leaves a bit of snow where it breaks.

const SPEED := 620.0
const LIFETIME := 0.85
const DAMAGE := 1.0

var level
var dir := Vector2.RIGHT
var _life := LIFETIME


func _physics_process(delta: float) -> void:
	position += dir * SPEED * delta
	_life -= delta
	for m in level.mice:
		if not is_instance_valid(m):
			continue
		if position.distance_to(m.position + Vector2(0, -12 * (2.1 if m.is_king else 1.0))) < m.radius + 8.0:
			m.hit(DAMAGE, dir)
			_pop(true)
			return
	if _life <= 0.0 or not level.arena.grow(40).has_point(position):
		_pop(false)


func _pop(hit_something: bool) -> void:
	Fx.burst(level.fx_layer, position, Color(0.95, 0.97, 1.0), 10 if hit_something else 6, 140.0)
	if hit_something:
		Sfx.play("hit", 0.12, -4.0)
	level.field.add(position + Vector2(0, 18), 10.0, 0.25)
	queue_free()


func _draw() -> void:
	draw_colored_polygon(Fx.ellipse(Vector2(0, 18), 6, 2.5), Color(0, 0, 0, 0.25))
	draw_circle(Vector2.ZERO, 7.0, Color(0.82, 0.88, 1.0))
	draw_circle(Vector2(-1.5, -1.5), 5.5, Color(0.98, 0.99, 1.0))
