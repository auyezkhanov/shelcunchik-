class_name Fx
extends RefCounted
## Shared 3D effects: one-shot particle bursts (snow puffs, hits, sparkles).

static var _mesh: SphereMesh


static func _burst_mesh() -> SphereMesh:
	if _mesh == null:
		_mesh = SphereMesh.new()
		_mesh.radius = 0.07
		_mesh.height = 0.14
		_mesh.radial_segments = 6
		_mesh.rings = 3
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.8
		m.emission_enabled = true
		m.emission = Color(0.25, 0.25, 0.3)
		_mesh.material = m
	return _mesh


## One-shot burst at logic point `pos`, `height` metres above the ground. Frees itself.
static func burst(parent: Node, pos: Vector2, color: Color, amount: int = 12, speed: float = 160.0, height: float = 0.6) -> void:
	burst_at(parent, Stage.to3d(pos, height), color, amount, speed)


## Same burst at a 3D position (menu / finale scenes have no logic coordinates).
static func burst_at(parent: Node, pos: Vector3, color: Color, amount: int = 12, speed: float = 160.0, gravity: float = 11.0) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var p := CPUParticles3D.new()
	p.position = pos
	p.mesh = _burst_mesh()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = maxi(amount, 2)
	p.lifetime = 0.7
	p.direction = Vector3.UP
	p.spread = 75.0 if gravity > 5.0 else 180.0
	p.initial_velocity_min = speed * Stage.U * 0.6
	p.initial_velocity_max = speed * Stage.U * 1.4
	p.gravity = Vector3(0, -gravity, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.5
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))
	p.scale_amount_curve = shrink
	p.color = color
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
