class_name Decor
extends Node2D
## Static scenery around the arena edge: themed props and mouse holes.

## How far past the 1280-wide design area wide screens can show.
const SIDE := 700.0

var prop := "lollipop"
var spawns: Array = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = hash(prop)
	z_index = 0


func _draw() -> void:
	# soft border band outside the arena
	var a: Rect2 = Level.ARENA
	var band := Color(0.12, 0.1, 0.2, 0.55)
	draw_rect(Rect2(-SIDE, -SIDE, 1280 + SIDE * 2, a.position.y + SIDE), band)
	draw_rect(Rect2(-SIDE, a.end.y, 1280 + SIDE * 2, 720 - a.end.y + SIDE), band)
	draw_rect(Rect2(-SIDE, 0, a.position.x + SIDE, 720), band)
	draw_rect(Rect2(a.end.x, 0, 1280 - a.end.x + SIDE, 720), band)
	_draw_side_props()
	for s in spawns:
		_hole(s)
	var xs := range(60, 1260, 120)
	for x in xs:
		_prop(Vector2(x + _rng.randf_range(-20, 20), 62))
	for x in xs:
		if _rng.randf() < 0.6:
			_prop(Vector2(x + _rng.randf_range(-20, 20), 716))


func _draw_side_props() -> void:
	# snowy ground with scattered props beyond the arena, left and right
	for side in [-1, 1]:
		var x0: float = -SIDE if side < 0 else 1280.0
		draw_rect(Rect2(x0, 0, SIDE, 720), Color(0.86, 0.9, 1.0, 0.9))
		for row in range(0, 7):
			for col in range(0, 5):
				var x: float = (-40.0 - col * 120.0) if side < 0 else (1320.0 + col * 120.0)
				var y := 70.0 + row * 110.0 + (55.0 if col % 2 == 1 else 0.0)
				_prop(Vector2(x + _rng.randf_range(-25, 25), y + _rng.randf_range(-15, 15)))


func _hole(p: Vector2) -> void:
	draw_colored_polygon(Fx.ellipse(p + Vector2(0, 4), 26, 14), Color(0.08, 0.05, 0.08, 0.9))
	draw_colored_polygon(Fx.ellipse(p + Vector2(0, 6), 20, 9), Color(0, 0, 0, 1))


func _prop(p: Vector2) -> void:
	match prop:
		"lollipop":
			draw_line(p, p + Vector2(0, -34), Color(0.95, 0.95, 0.9), 4)
			draw_circle(p + Vector2(0, -44), 15, [Color(0.95, 0.3, 0.45), Color(0.4, 0.75, 0.95), Color(0.95, 0.8, 0.3)][_rng.randi() % 3])
			draw_arc(p + Vector2(0, -44), 9, 0, TAU * 0.8, 16, Color(1, 1, 1, 0.85), 3)
		"fir", "castle":
			var c := Color(0.12, 0.35, 0.22) if prop == "fir" else Color(0.95, 0.85, 0.7)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-24, 0), p + Vector2(24, 0), p + Vector2(0, -60)]), c)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-16, -14), p + Vector2(16, -14), p + Vector2(0, -60)]), Color(0.95, 0.97, 1.0, 0.8))
		"orange", "lemon":
			var c := Color(1.0, 0.6, 0.15) if prop == "orange" else Color(1.0, 0.92, 0.3)
			draw_circle(p + Vector2(0, -18), 17, c)
			draw_circle(p + Vector2(-5, -23), 5, Color(1, 1, 1, 0.35))
			draw_colored_polygon(Fx.ellipse(p + Vector2(6, -36), 7, 3), Color(0.25, 0.6, 0.25))
		"ginger":
			draw_rect(Rect2(p + Vector2(-20, -36), Vector2(40, 36)), Color(0.6, 0.35, 0.15))
			draw_colored_polygon(PackedVector2Array([p + Vector2(-26, -34), p + Vector2(26, -34), p + Vector2(0, -60)]), Color(0.96, 0.96, 1.0))
			draw_rect(Rect2(p + Vector2(-6, -18), Vector2(12, 18)), Color(0.35, 0.18, 0.08))
		_:
			draw_circle(p + Vector2(0, -20), 16, Color(0.85, 0.4, 0.8))
			draw_arc(p + Vector2(0, -20), 10, 0, TAU, 16, Color(1, 1, 1, 0.8), 3)
