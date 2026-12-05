class_name Stage
extends Node3D
## 3D view of a level. Gameplay stays in 2D "logic pixels" (Level.ARENA, positions, radii);
## the Stage maps them onto the XZ plane: logic (x, y) -> world (x * U, height, y * U).

const U := 1.0 / 40.0  # metres per logic pixel
const FIELD_PX := Vector2(1280, 720)
const SNOW_HEIGHT := 0.55
const CAM_OFFSET := Vector3(0.0, 16.0, 10.5)
const CAM_FOV := 42.0
const CAM_FOLLOW := 6.0  # exponential smoothing rate (1/s)
const SHAKE_MAX_M := 0.35
const TRAUMA_DECAY := 1.5
const TRAUMA_PER_SHAKE := 0.08  # legacy shake(amount) units -> trauma
const ZOOM_PUNCH_FOV := 35.0
## The camera target stays inside this box (metres) so the view never leaves the arena much.
const CAM_BOUNDS := Rect2(10.5, 5.5, 11.0, 6.5)

const TERRAIN_SHADER := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D data : filter_linear, repeat_disable;
uniform vec3 ground : source_color = vec3(0.86, 0.55, 0.63);
uniform vec3 ground2 : source_color = vec3(0.96, 0.82, 0.86);
uniform vec2 cells = vec2(80.0, 45.0);
uniform vec2 size_m = vec2(32.0, 18.0);
uniform float snow_h = 0.55;
varying vec3 v_data;
varying vec2 v_p;
varying float v_edge;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float edge_dist(vec2 uv) {
	vec2 p = uv * cells;
	return min(min(p.x, cells.x - p.x), min(p.y, cells.y - p.y));
}
float edge_snow(vec2 uv) {
	return 1.0 - smoothstep(0.4, 1.8, edge_dist(uv));
}
float height_at(vec2 uv) {
	vec4 d = textureLod(data, uv, 0.0);
	float s = smoothstep(0.08, 1.0, d.r);
	float bank = edge_snow(uv) * 0.6;
	float n = noise(uv * cells * 1.7);
	// settle to ground level at the very border so it meets the outer snow without a gap
	return max(s, bank) * snow_h * (0.75 + 0.5 * n) * smoothstep(0.0, 0.7, edge_dist(uv));
}
void vertex() {
	vec2 uv = UV;
	float h = height_at(uv);
	VERTEX.y += h;
	vec2 e = 0.6 / cells;
	float hx = height_at(uv + vec2(e.x, 0.0)) - height_at(uv - vec2(e.x, 0.0));
	float hz = height_at(uv + vec2(0.0, e.y)) - height_at(uv - vec2(0.0, e.y));
	NORMAL = normalize(vec3(-hx / (2.0 * e.x * size_m.x), 1.0, -hz / (2.0 * e.y * size_m.y)));
	v_data = textureLod(data, uv, 0.0).rgb;
	v_p = uv * cells;
	v_edge = edge_snow(uv);
}
void fragment() {
	float n = noise(v_p * 1.3) * 0.6 + noise(v_p * 4.1) * 0.4;
	float stripe = step(0.5, fract((v_p.x + v_p.y) * 0.12));
	vec3 g = mix(ground, ground2, stripe * 0.16) * (0.66 + n * 0.16);
	float snow = max(smoothstep(0.2, 0.42, v_data.r + (n - 0.5) * 0.25), v_edge);
	vec3 snowc = mix(vec3(0.72, 0.79, 0.95), vec3(0.93, 0.95, 1.0), smoothstep(0.3, 1.0, v_data.r));
	vec3 col = mix(g, snowc, snow);
	float rough = mix(0.7, 0.85, snow);
	float spec = mix(0.3, 0.45, snow);
	vec2 cellp = floor(v_p * 6.0);
	float sp = step(0.985, hash(cellp)) * (0.5 + 0.5 * sin(TIME * 2.5 + hash(cellp) * 50.0)) * snow;
	float water = smoothstep(0.15, 0.45, v_data.g);
	col = mix(col, vec3(0.16, 0.26, 0.45) + 0.04 * sin(TIME * 2.0 + v_p.x), water * 0.9);
	rough = mix(rough, 0.05, water);
	float ice = smoothstep(0.15, 0.45, v_data.b);
	vec3 icec = vec3(0.6, 0.8, 0.98) + 0.15 * step(0.82, fract((v_p.x * 0.6 - v_p.y) * 0.35));
	col = mix(col, icec, ice * 0.92);
	rough = mix(rough, 0.04, ice);
	spec = mix(spec, 0.9, ice);
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = vec3(sp * 1.6) + icec * ice * 0.05;
}
"""

var camera: Camera3D
var entities: Node3D
var _trauma := 0.0  # 0..1; shake strength is trauma squared
var _shake_t := 0.0
var _reticle: MeshInstance3D
var _cam_target := Vector3(16, 0, 10)
var _rng := RandomNumberGenerator.new()
var _static_root: Node3D


static func to3d(p: Vector2, h: float = 0.0) -> Vector3:
	return Vector3(p.x * U, h, p.y * U)


static func to2d(v: Vector3) -> Vector2:
	return Vector2(v.x / U, v.z / U)


## Yaw that turns a +Z-facing model toward logic direction `dir`.
static func yaw_for(dir: Vector2) -> float:
	return atan2(dir.x, dir.y)


func build(cfg: Dictionary, field: SnowField, level_num: int, spawns: Array) -> void:
	_rng.seed = level_num * 7919
	add_child(make_environment(cfg.get("ambient", Color(0.5, 0.56, 0.85))))
	_add_lights()
	_add_terrain(cfg, field)
	_add_props(cfg["prop"], spawns)
	var snow := make_snowfall(Vector3(16, 13, 9), Vector3(30, 1, 22))
	add_child(snow)
	camera = Camera3D.new()
	camera.fov = CAM_FOV
	add_child(camera)
	camera.make_current()
	follow(Vector2(640, 420), true)
	entities = Node3D.new()
	add_child(entities)
	add_child(Quality.new())


## Smoothly keeps the camera on logic point `p` (the player).
func follow(p: Vector2, snap: bool = false) -> void:
	var t := to3d(p)
	t.x = clampf(t.x, CAM_BOUNDS.position.x, CAM_BOUNDS.end.x)
	t.z = clampf(t.z, CAM_BOUNDS.position.y, CAM_BOUNDS.end.y)
	var k := 1.0 if snap else 1.0 - exp(-CAM_FOLLOW * get_process_delta_time())
	_cam_target = _cam_target.lerp(t, k)
	camera.look_at_from_position(_cam_target + CAM_OFFSET, _cam_target)


func _process(delta: float) -> void:
	# real time, so shake keeps decaying and moving during hit-stop
	var real_dt := delta / maxf(Engine.time_scale, 0.01)
	_trauma = maxf(0.0, _trauma - TRAUMA_DECAY * real_dt)
	_shake_t += real_dt
	if camera == null:
		return
	var s := _trauma * _trauma * SHAKE_MAX_M
	camera.h_offset = s * (sin(_shake_t * 31.0) * 0.6 + sin(_shake_t * 53.0) * 0.4)
	camera.v_offset = s * (sin(_shake_t * 37.0) * 0.6 + sin(_shake_t * 47.0) * 0.4)


func shake(amount: float) -> void:
	_trauma = clampf(maxf(_trauma, amount * TRAUMA_PER_SHAKE), 0.0, 1.0)


## Quick zoom-in and back, for the biggest moments (crown pickup).
func zoom_punch() -> void:
	var tw := create_tween()
	tw.tween_property(camera, "fov", ZOOM_PUNCH_FOV, 0.12).set_trans(Tween.TRANS_SINE)
	tw.tween_property(camera, "fov", CAM_FOV, 0.35).set_trans(Tween.TRANS_SINE)


## Ground ring where a throw will land; hidden when `visible_now` is false.
func set_reticle(p: Vector2, visible_now: bool) -> void:
	if _reticle == null:
		_reticle = Models.add(self, Models.torus(0.28, 0.4), Models.glow(Color(1.0, 0.9, 0.55), 0.7), Vector3.ZERO, Vector3(1, 0.15, 1))
	_reticle.visible = visible_now
	_reticle.position = to3d(p, 0.45)
	_reticle.rotation.y += get_process_delta_time() * 2.0


## Logic point under a screen position, on the horizontal plane at height h.
func ground_point(screen: Vector2, h: float = 0.0) -> Vector2:
	var o := camera.project_ray_origin(screen)
	var d := camera.project_ray_normal(screen)
	if absf(d.y) < 0.0001:
		return to2d(o)
	return to2d(o + d * ((h - o.y) / d.y))


func screen_pos(p: Vector2, h: float) -> Vector2:
	return camera.unproject_position(to3d(p, h))


# ---------- shared builders (also used by the menu diorama) ----------

static func make_environment(ambient: Color) -> WorldEnvironment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.04, 0.1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient
	env.ambient_light_energy = 0.26
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.88
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.3
	env.fog_enabled = true
	env.fog_light_color = env.background_color
	env.fog_density = 0.012
	var we := WorldEnvironment.new()
	we.environment = env
	return we


static func make_moon() -> DirectionalLight3D:
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-52, -32, 0)
	moon.light_color = Color(0.62, 0.72, 1.0)
	moon.light_energy = 0.7
	moon.shadow_enabled = true
	moon.shadow_blur = 1.5
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 35.0
	return moon


static func make_snowfall(center: Vector3, extents: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = center
	p.amount = 500
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.direction = Vector3(0.15, -1, 0.05)
	p.spread = 10.0
	p.gravity = Vector3(0, -0.3, 0)
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var flake := SphereMesh.new()
	flake.radius = 0.035
	flake.height = 0.07
	flake.radial_segments = 6
	flake.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.92, 0.95, 1.0)
	flake.material = m
	p.mesh = flake
	return p


# ---------- level pieces ----------

func _add_lights() -> void:
	add_child(make_moon())
	# warm lanterns just outside the arena corners
	for p in [Vector2(-40, 40), Vector2(1320, 40), Vector2(-40, 735), Vector2(1320, 735)]:
		var l := Models.lantern()
		l.position = to3d(p)
		add_child(l)


func _add_terrain(cfg: Dictionary, field: SnowField) -> void:
	var size := FIELD_PX * U
	var plane := PlaneMesh.new()
	plane.size = size
	plane.subdivide_width = field.cols * 2 - 1
	plane.subdivide_depth = field.rows * 2 - 1
	var sh := Shader.new()
	sh.code = TERRAIN_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("data", field.texture)
	m.set_shader_parameter("ground", cfg["ground"])
	m.set_shader_parameter("ground2", cfg["ground2"])
	m.set_shader_parameter("cells", Vector2(field.cols, field.rows))
	m.set_shader_parameter("size_m", size)
	m.set_shader_parameter("snow_h", SNOW_HEIGHT)
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = m
	mi.position = Vector3(size.x / 2, 0, size.y / 2)
	# displaced vertices leave the plane's flat AABB; keep it from being culled
	mi.extra_cull_margin = 2.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# snowy world around the field, as four slabs so it never pokes through the arena
	var outer := Models.mat(Color(0.78, 0.83, 0.96), 0.85)
	var far := 80.0
	for r in [Rect2(-far, -far, size.x + far * 2, far), Rect2(-far, size.y, size.x + far * 2, far),
			Rect2(-far, 0, far, size.y), Rect2(size.x, 0, far, size.y)]:
		var slab := PlaneMesh.new()
		slab.size = r.size
		var sm := Models.add(self, slab, outer, Vector3(r.get_center().x, 0.0, r.get_center().y))
		sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_props(kind: String, spawns: Array) -> void:
	# everything static goes under one root and is merged into a few meshes at the end
	_static_root = Node3D.new()
	add_child(_static_root)
	for s in spawns:
		var hole := Models.mouse_hole()
		hole.position = to3d(s, 0.02)
		_static_root.add_child(hole)
	# candy-cane fence along the far edge and the sides
	var size := FIELD_PX * U
	var x := 0.4
	while x < size.x:
		_place(Models.candy_post(), Vector3(x, 0, 0.6))
		x += 2.2
	var z := 2.8
	while z < size.y - 0.5:
		_place(Models.candy_post(), Vector3(0.3, 0, z))
		_place(Models.candy_post(), Vector3(size.x - 0.3, 0, z))
		z += 2.2
	var sign_post := Models.karaganda_sign()
	sign_post.position = Vector3(-2.2, 0, 15.5)
	sign_post.rotation.y = 0.35
	add_child(sign_post)
	# scenery: themed props mixed with snowy firs, denser further away
	for i in 70:
		var p := Vector3(_rng.randf_range(-16, size.x + 16), 0, _rng.randf_range(-12, -0.8))
		_place(_scenery(kind), p)
	for side in [-1, 1]:
		for i in 22:
			var px: float = _rng.randf_range(-14, -1.2) if side < 0 else _rng.randf_range(size.x + 1.2, size.x + 14)
			_place(_scenery(kind), Vector3(px, 0, _rng.randf_range(0, size.y + 6)))
	Models.bake(_static_root)


func _scenery(kind: String) -> Node3D:
	return Models.prop(kind if _rng.randf() < 0.7 else "fir", _rng)


func _place(n: Node3D, pos: Vector3) -> void:
	n.position = pos
	if n.rotation.y == 0.0:
		n.rotation.y = _rng.randf_range(-0.4, 0.4)
	_static_root.add_child(n)
