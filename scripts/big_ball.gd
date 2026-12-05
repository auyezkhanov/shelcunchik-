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
var _spin := 0.0
var _hit: Array = []


func push(to: Vector2, delta: float) -> void:
	var moved := position.distance_to(to)
	position = to
	_spin += moved * 0.05
	if moved > 0.1 and radius < MAX_R:
		var got: float = level.field.take(position + Vector2(0, radius * 0.6), radius * 0.8, moved * 0.02)
		radius = minf(MAX_R, radius + got * GROW_PER_PX * 50.0)
	queue_redraw()


func launch(dir: Vector2) -> void:
	rolling = false
	vel = dir * LAUNCH_SPEED
	Sfx.play("dash", 0.1)


func _physics_process(delta: float) -> void:
	if rolling:
		return
	position += vel * delta
	_spin += vel.length() * delta * 0.05
	var speed := vel.length()
	speed = maxf(0.0, speed - FRICTION * delta)
	vel = vel.normalized() * speed
	for m in level.mice:
		if not is_instance_valid(m) or _hit.has(m):
			continue
		if position.distance_to(m.position + Vector2(0, -10)) < radius + m.radius:
			_hit.append(m)
			var dmg := 1.0 + radius / 8.0
			m.hit(dmg, vel.normalized())
			level.shake(4.0)
	if speed < 40.0 or not level.arena.grow(-radius).has_point(position):
		_break()
	queue_redraw()


func _break() -> void:
	Fx.burst(level.fx_layer, position, Color(0.95, 0.97, 1.0), int(radius), 220.0)
	Sfx.play("hit", 0.1)
	level.field.add(position + Vector2(0, radius * 0.5), radius * 1.2, 0.9)
	queue_free()


func _draw() -> void:
	draw_colored_polygon(Fx.ellipse(Vector2(0, radius * 0.85), radius * 1.05, radius * 0.35), Color(0, 0, 0, 0.28))
	draw_circle(Vector2.ZERO, radius, Color(0.8, 0.86, 1.0))
	draw_circle(Vector2(-radius * 0.15, -radius * 0.15), radius * 0.82, Color(0.97, 0.98, 1.0))
	for i in 3:
		var a := _spin + i * TAU / 3.0
		draw_circle(Vector2(cos(a), sin(a)) * radius * 0.55, radius * 0.12, Color(0.85, 0.9, 1.0))
