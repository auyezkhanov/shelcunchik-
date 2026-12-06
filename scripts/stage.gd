class_name Stage
extends Node3D
## 3D view of a level. Gameplay stays in 2D "logic pixels" (Level.ARENA, positions, radii);
## the Stage maps them onto the XZ plane: logic (x, y) -> world (x * U, height, y * U).

const U := 1.0 / 40.0  # metres per logic pixel
const FIELD_PX := Vector2(1280, 720)
const SNOW_HEIGHT := 0.55
const CAM_OFFSET := Vector3(0.0, 13.5, 12.0)
const CAM_FOV := 42.0
const CAM_FOLLOW := 6.0  # exponential smoothing rate (1/s)
const SHAKE_MAX_M := 0.35
const TRAUMA_DECAY := 1.5
const TRAUMA_PER_SHAKE := 0.08  # legacy shake(amount) units -> trauma
const ZOOM_PUNCH_FOV := 35.0
## The camera target stays inside this box (metres) so the view never leaves the arena much.
const CAM_BOUNDS := Rect2(10.5, 5.5, 11.0, 6.5)

const TERRAIN_SHADER := preload("res://shaders/terrain.gdshader")
const VALLEY_SHADER := preload("res://shaders/valley.gdshader")
const GRADE_SHADER := preload("res://shaders/grade.gdshader")
const SKY_SHADER := preload("res://shaders/sky.gdshader")
## The mood of a scene: sky, key light (the moon, or a low sun), ambient and haze. A level
## overrides any of these with its own "look" (see Levels); the menu uses them as they are.
const BASE_LOOK := {
	"top": Color(0.015, 0.03, 0.11), "horizon": Color(0.2, 0.3, 0.6),
	"key": Color(1.0, 0.93, 0.84), "key_energy": 0.95, "key_rot": Vector3(-50, -38, 0),
	"ambient": Color(0.42, 0.55, 1.0), "ambient_energy": 0.36,
	"fog": Color(0.2, 0.27, 0.5), "aurora": Color(0.15, 0.9, 0.55),
}
## Height of the snow bank along the arena border, where the valley slopes begin.
const BANK_H := 0.55
const VALLEY_FAR := 110.0
const VALLEY_STEP := 2.0  # metres between valley vertices

## The arena snow material (mini-games set its `scroll` uniform).
var terrain_material: ShaderMaterial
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


## Dev-only performance bisecting: `-- --off-<part>` drops one part of the scene.
static func dev_off(part: String) -> bool:
	return OS.get_cmdline_user_args().has("--off-" + part)


## Each level looks at its arena from its own angle (cfg "cam") and has its own kind of
## border (cfg "fence"), so the seven places do not read as one board repainted.
var cam_offset := CAM_OFFSET
var cam_fov := CAM_FOV
var _fence := "cane"


func build(cfg: Dictionary, field: SnowField, level_num: int, spawns: Array) -> void:
	_rng.seed = level_num * 7919
	var cam: Dictionary = cfg.get("cam", {})
	cam_offset = cam.get("offset", CAM_OFFSET)
	cam_fov = cam.get("fov", CAM_FOV)
	_fence = cfg.get("fence", "cane")
	var look := look_of(cfg)
	var we := make_environment(look)
	if dev_off("sky"):
		we.environment.background_mode = Environment.BG_COLOR
	if dev_off("glow"):
		we.environment.glow_enabled = false
	add_child(we)
	_add_lights(look)
	if dev_off("shadows"):
		for c in get_children():
			if c is DirectionalLight3D:
				c.shadow_enabled = false
	_add_terrain(cfg, field)
	if not dev_off("props"):
		_add_props(cfg["prop"], spawns)
	if not dev_off("snowfall"):
		add_child(make_snowfall(Vector3(16, 13, 9), Vector3(30, 1, 22)))
	camera = Camera3D.new()
	camera.fov = cam_fov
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
	camera.look_at_from_position(_cam_target + cam_offset, _cam_target)
	_fit_camera()


## A phone held upright: keep the arena's width in view (as a 16:9 screen shows it) and let
## the extra height show more of the far side, instead of zooming into the middle.
func _fit_camera() -> void:
	var view := get_viewport().get_visible_rect().size
	var upright := view.x < view.y * 1.2
	var want := Camera3D.KEEP_WIDTH if upright else Camera3D.KEEP_HEIGHT
	if camera.keep_aspect == want:
		return
	camera.keep_aspect = want
	camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(cam_fov) * 0.5) * 16.0 / 9.0)) if upright else cam_fov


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
	tw.tween_property(camera, "fov", cam_fov, 0.35).set_trans(Tween.TRANS_SINE)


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

static func look_of(cfg: Dictionary) -> Dictionary:
	var look := BASE_LOOK.duplicate()
	look.merge(cfg.get("look", {}), true)
	return look


static func make_environment(look: Dictionary = BASE_LOOK) -> WorldEnvironment:
	var env := Environment.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = SKY_SHADER
	sky_mat.set_shader_parameter("top_color", look["top"])
	sky_mat.set_shader_parameter("horizon_color", look["horizon"])
	sky_mat.set_shader_parameter("aurora_color", look["aurora"])
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.background_color = look["fog"]
	# reflections of an animated sky would re-render it every frame; snow does not need them
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = look["ambient"]
	env.ambient_light_energy = look["ambient_energy"]
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.74
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.3
	env.fog_enabled = true
	env.fog_light_color = look["fog"]
	env.fog_density = 0.012
	var we := WorldEnvironment.new()
	we.environment = env
	return we


## Colour grade over the 3D view; layer -1 draws after 3D but under every UI layer.
static func make_grade() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = -1
	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = GRADE_SHADER
	rect.material = m
	layer.add_child(rect)
	return layer


static func make_moon(look: Dictionary = BASE_LOOK) -> DirectionalLight3D:
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = look["key_rot"]
	moon.light_color = look["key"]
	moon.light_energy = look["key_energy"]
	moon.shadow_enabled = true
	moon.shadow_blur = 1.5
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 35.0
	return moon


static func make_snowfall(center: Vector3, extents: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = center
	p.amount = 350
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.direction = Vector3(0.15, -1, 0.05)
	p.spread = 10.0
	p.gravity = Vector3(0, -0.3, 0)
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.8
	# soft round billboards: they read as falling flakes, not little balls
	var flake := QuadMesh.new()
	flake.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = Models.soft_dot()
	m.albedo_color = Color(0.95, 0.97, 1.0, 0.9)
	flake.material = m
	p.mesh = flake
	return p


# ---------- level pieces ----------

func _add_lights(look: Dictionary) -> void:
	add_child(make_moon(look))
	# warm lanterns just outside the arena corners
	for p in [Vector2(-40, 40), Vector2(1320, 40), Vector2(-40, 735), Vector2(1320, 735)]:
		var l := Kit.lantern()
		var w := to3d(p)
		l.position = Vector3(w.x, valley_height(Vector2(w.x, w.z)), w.z)
		add_child(l)


func _add_terrain(cfg: Dictionary, field: SnowField) -> void:
	var size := FIELD_PX * U
	var plane := PlaneMesh.new()
	plane.size = size
	plane.subdivide_width = field.cols * 2 - 1
	plane.subdivide_depth = field.rows * 2 - 1
	var m := ShaderMaterial.new()
	m.shader = TERRAIN_SHADER
	m.set_shader_parameter("data", field.texture)
	m.set_shader_parameter("ground", cfg["ground"])
	m.set_shader_parameter("cells", Vector2(field.cols, field.rows))
	m.set_shader_parameter("size_m", size)
	m.set_shader_parameter("snow_h", SNOW_HEIGHT)
	m.set_shader_parameter("bank_h", BANK_H)
	terrain_material = m
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = m
	mi.position = Vector3(size.x / 2, 0, size.y / 2)
	# displaced vertices leave the plane's flat AABB; keep it from being culled
	mi.extra_cull_margin = 2.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if not dev_off("valley"):
		_add_valley()


## The valley around the arena, as four slabs whose inner edges sit exactly on the arena
## border (a hole would leave seams or poke through the field).
func _add_valley() -> void:
	var size := FIELD_PX * U
	var m := make_valley_material(Vector2.ZERO, size, BANK_H)
	var f := VALLEY_FAR
	for r in [Rect2(-f, -f, size.x + f * 2, f), Rect2(-f, size.y, size.x + f * 2, f),
			Rect2(-f, 0, f, size.y), Rect2(size.x, 0, f, size.y)]:
		var slab := PlaneMesh.new()
		slab.size = r.size
		slab.subdivide_width = int(r.size.x / VALLEY_STEP) - 1
		slab.subdivide_depth = int(r.size.y / VALLEY_STEP) - 1
		var mi := MeshInstance3D.new()
		mi.mesh = slab
		mi.material_override = m
		mi.position = Vector3(r.get_center().x, 0.0, r.get_center().y)
		mi.extra_cull_margin = 16.0
		add_child(mi)


## CPU twin of valley_height() in valley.gdshader: ground height (m) at world point p (x, z).
## `origin`/`size` give the flat floor (the arena); `bank` is the floor's edge height.
static func valley_height(p: Vector2, origin := Vector2.ZERO, size := FIELD_PX * U, bank := BANK_H) -> float:
	p -= origin
	var c := size * 0.5
	var q := ((p - c).abs() - c).max(Vector2.ZERO)
	var d := q.length()
	var side := 0.4 if p.y >= size.y else 1.0
	var hills := maxf(0.3, 3.0 + 2.2 * sin(p.x * 0.11 + 1.3) * sin(p.y * 0.13 + 0.7)
			+ 1.2 * sin(p.x * 0.27 + p.y * 0.19))
	var far := smoothstep(18.0, 60.0, d) * (9.0 + 4.0 * sin(p.x * 0.05 + 0.4))
	return bank + (smoothstep(0.0, 16.0, d) * hills + far) * side


static func make_valley_material(origin: Vector2, size: Vector2, bank: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = VALLEY_SHADER
	m.set_shader_parameter("arena_origin", origin)
	m.set_shader_parameter("arena_size", size)
	m.set_shader_parameter("bank_h", bank)
	return m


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
	var n := 0
	while x < size.x:
		_place_post(n, Vector3(x, 0, -0.15), 0.0)
		x += 2.2
		n += 1
	var z := 2.8
	while z < size.y - 0.5:
		_place_post(n, Vector3(-0.15, 0, z), PI / 2.0)
		_place_post(n + 1, Vector3(size.x + 0.15, 0, z), -PI / 2.0)
		z += 2.2
		n += 2
	var drift := Models.mat(Color(0.86, 0.9, 0.98), 0.85)
	var edge := 0.0
	while edge < size.x + size.y * 2.0:
		var at: Vector3
		if edge < size.x:
			at = Vector3(edge, 0, -0.2)
		elif edge < size.x + size.y:
			at = Vector3(-0.2, 0, edge - size.x)
		else:
			at = Vector3(size.x + 0.2, 0, edge - size.x - size.y)
		var mound := Node3D.new()
		# long, low and uneven, so they read as a wind-blown ridge rather than a row of pillows
		var length_m := _rng.randf_range(1.6, 3.4)
		Models.add(mound, Models.sphere(1.0), drift, Vector3.ZERO,
				Vector3(length_m, _rng.randf_range(0.14, 0.3), _rng.randf_range(0.5, 0.8)))
		_place(mound, at + Vector3(0, 0, 0))
		if edge >= size.x:
			mound.rotation.y = PI / 2.0 + _rng.randf_range(-0.25, 0.25)  # along the side edges
		edge += length_m * _rng.randf_range(0.7, 1.4)
	# easter eggs on the far side, where every level's camera sees them: a yurt with its
	# door to the arena and the signpost home to Karaganda beside it
	var egg_x := size.x * 0.24
	var yurt := Models.yurt()
	yurt.position = Vector3(egg_x, valley_height(Vector2(egg_x, -4.2)), -4.2)
	yurt.rotation.y = 0.15
	add_child(yurt)
	var sign_post := Models.karaganda_sign()
	sign_post.position = Vector3(egg_x + 1.7, valley_height(Vector2(egg_x + 1.7, -2.3)), -2.3)
	sign_post.rotation.y = -0.2
	add_child(sign_post)
	# little scenes in the snow just behind the fence: snowmen, sleds, presents, a reindeer
	var vx := _rng.randf_range(1.0, 3.0)
	while vx < size.x - 1.0:
		_place(Kit.vignette(_rng), Vector3(vx, 0, _rng.randf_range(-2.6, -1.4)))
		vx += _rng.randf_range(3.5, 6.0)
	for corner in [Vector3(-3.0, 0, -2.5), Vector3(size.x + 3.0, 0, -2.5)]:
		_place(Kit.gift_tree(_rng), corner)
	# scenery: themed props mixed with snowy firs, denser further away
	for i in 70:
		var p := Vector3(_rng.randf_range(-16, size.x + 16), 0, _rng.randf_range(-12, -3.2))
		_place(_scenery(kind), p)
	for side in [-1, 1]:
		for i in 22:
			var px: float = _rng.randf_range(-14, -1.2) if side < 0 else _rng.randf_range(size.x + 1.2, size.x + 14)
			_place(_scenery(kind), Vector3(px, 0, _rng.randf_range(0, size.y + 6)))
	_instance_scenery()
	Models.bake(_static_root)


## Scenery that repeats (themed props, firs) is drawn as one MultiMesh per mesh: merging
## hundreds of copies vertex by vertex was most of a level's loading pause.
func _instance_scenery() -> void:
	var groups := {}  # Mesh -> [Material, Array of Transform3D]
	for c in _static_root.get_children():
		if not c.has_meta("instanced"):
			continue
		for part in c.get_children():
			var mi := part as MeshInstance3D
			if mi == null:
				continue
			if not groups.has(mi.mesh):
				groups[mi.mesh] = [mi.material_override, []]
			groups[mi.mesh][1].append((c as Node3D).transform * mi.transform)
		_static_root.remove_child(c)
		c.free()
	for mesh in groups:
		var copies: Array = groups[mesh][1]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = copies.size()
		for i in copies.size():
			mm.set_instance_transform(i, copies[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = groups[mesh][0]
		add_child(mmi)


func _scenery(kind: String) -> Node3D:
	return Models.prop(kind if _rng.randf() < 0.7 else "fir", _rng)


## A candy-cane fence post turned to face the arena (`yaw` 0 = along the far edge).
func _place_post(index: int, pos: Vector3, yaw: float) -> void:
	var post: Node3D
	match _fence:
		"none":
			return
		"fir":
			post = _kit_post(Kit.TREES[index % 3], 0.55 + 0.12 * (index % 3))
		"rock":
			post = _kit_post(Kit.ROCKS[index % 3], 1.5)
		"present":
			post = _kit_post(Kit.PRESENTS[index % 5], 1.3)
		_:
			post = Kit.cane(index)
	post.rotation.y = yaw + 0.001  # non-zero: _place() keeps it instead of randomising
	_place(post, pos)


func _kit_post(model: String, k: float) -> Node3D:
	var root := Node3D.new()
	root.add_child(Kit.piece(model, k))
	return root


## Puts a prop on the valley floor at (pos.x, pos.z); slightly sunk so it sits in the snow.
func _place(n: Node3D, pos: Vector3) -> void:
	n.position = Vector3(pos.x, valley_height(Vector2(pos.x, pos.z)) - 0.08, pos.z)
	if n.rotation.y == 0.0:
		n.rotation.y = _rng.randf_range(-0.4, 0.4)
	_static_root.add_child(n)
