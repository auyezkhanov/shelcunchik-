class_name MouseRig
extends Node3D
## A mouse soldier or the Mouse King (bigger, cape, crowns, red eyes). Faces +Z.

const BASE_SCALE := 1.35
const KING_SCALE := 2.5

var _body: Node3D
var _tail: Array[Node3D] = []
var _flash_meshes: Array[MeshInstance3D] = []
var _crowns: Node3D
var _crown_count := -1
var _flame: Node3D
var _candle_light: MeshInstance3D
var _dash: MeshInstance3D
var _t := randf() * 10.0
var _punch := 0.0
var _king := false
var _flash_mat: StandardMaterial3D
var _flash_on := false
# feet in two diagonal pairs (front-left + back-right, front-right + back-left), trotting
var _feet_a: Node3D
var _feet_b: Node3D
var _gait := 0.0
var _speed := 0.0
var _last_yaw := 0.0
var _roll := 0.0
var _sniff_at := randf_range(1.0, 4.0)

const MAX_DT := 1.0 / 30.0


const SCARVES := [Color(0.85, 0.12, 0.16), Color(0.15, 0.55, 0.3), Color(0.95, 0.7, 0.15), Color(0.2, 0.4, 0.85)]


func _init(king: bool = false, candle: bool = false) -> void:
	_king = king
	var pink := Models.char_mat(Color(1.0, 0.6, 0.68), 0.5)
	var scarf := randi() % SCARVES.size()
	# each part is one baked mesh, built once and shared by every mouse of its kind
	_body = Node3D.new()
	add_child(_body)
	var body_key := "mouse|king" if king else "mouse|%d" % scarf
	if not Models.toy_has(body_key):
		_build_body(_body, king, scarf, pink)
		if king:
			_build_king(_body)
	_flash_meshes.append(Models.bake_toy(_body, body_key))
	_feet_a = Node3D.new()
	_feet_b = Node3D.new()
	for pair in [_feet_a, _feet_b]:
		add_child(pair)
		var sx := -1.0 if pair == _feet_a else 1.0
		var feet_key := "mouse|feet%d" % int(sx)
		if not Models.toy_has(feet_key):
			Models.add(pair, Models.sphere(0.085), pink, Vector3(sx * 0.2, 0.06, 0.3), Vector3(1, 0.6, 1.5))
			Models.add(pair, Models.sphere(0.095), pink, Vector3(-sx * 0.25, 0.06, -0.22), Vector3(1, 0.6, 1.6))
		_flash_meshes.append(Models.bake_toy(pair, feet_key))
	# the tail: a chain of three links, each swinging on the one before
	var link_parent := _body
	for i in 3:
		var link := Node3D.new()
		link.position = Vector3(0, 0.3, -0.42) if i == 0 else Vector3(0, 0, -0.27)
		link_parent.add_child(link)
		var tail_key := "mouse|tail%d" % i
		if not Models.toy_has(tail_key):
			for j in 3:
				Models.add(link, Models.sphere(0.062 - (i * 3 + j) * 0.0045), pink, Vector3(0, 0, -0.03 - j * 0.09))
		_flash_meshes.append(Models.bake_toy(link, tail_key))
		_tail.append(link)
		link_parent = link
	if king:
		_crowns = Node3D.new()
		_crowns.position = Vector3(0, 0.95, 0.4)
		_body.add_child(_crowns)
		_dash = Models.add(self, Models.box(Vector3(0.18, 0.02, 1.0)), Models.glow(Color(1, 0.2, 0.2), 0.5), Vector3.ZERO)
		_dash.visible = false
	add_child(Models.contact_shadow(0.55))
	scale = Vector3.ONE * (KING_SCALE if king else BASE_SCALE)
	if candle:
		var holder := Node3D.new()
		holder.position = Vector3(0.3, 0.45, 0.45)
		_body.add_child(holder)
		if not Models.toy_has("mouse|candle"):
			Models.add(holder, Models.cyl(0.085, 0.1, 0.03, 12), Models.gold(), Vector3(0, 0.0, 0))
			Models.add(holder, Models.cyl(0.05, 0.055, 0.32, 10), Models.char_mat(Color(0.98, 0.95, 0.86), 0.5), Vector3(0, 0.16, 0))
		Models.bake_toy(holder, "mouse|candle")
		_flame = Models.add(holder, Models.sphere(0.06), Models.glow(Color(1.0, 0.8, 0.35)), Vector3(0, 0.38, 0), Vector3(1, 1.7, 1))
		# a warm pool of light on the snow; a real OmniLight per candle mouse is too costly on the web
		_candle_light = Models.ground_glow(Color(1.0, 0.55, 0.2, 0.55), 1.3)
		_candle_light.position = Vector3(0.25, 0.04, 0.35)
		add_child(_candle_light)


func _build_body(b: Node3D, king: bool, scarf_index: int, pink: Material) -> void:
	var fur := Models.char_mat(Color(0.36, 0.32, 0.4) if king else Color(0.6, 0.58, 0.62), 0.9)
	var light_fur := Models.char_mat(Color(0.7, 0.66, 0.72) if king else Color(0.88, 0.86, 0.88), 0.9)
	var black := Models.char_mat(Color(0.03, 0.03, 0.05), 0.1)
	var white := Models.char_mat(Color(1, 1, 0.97), 0.2)
	var eye := Models.char_mat(Color(1.0, 0.12, 0.1), 0.2, 0.0, 3.0) if king else black
	# pear-shaped body: fat haunches, a narrower chest, pale belly
	Models.add(b, Models.sphere(0.42), fur, Vector3(0, 0.41, -0.08), Vector3(0.95, 0.9, 1.05))
	Models.add(b, Models.sphere(0.32), fur, Vector3(0, 0.45, 0.2), Vector3(0.92, 0.9, 1.0))
	Models.add(b, Models.sphere(0.3), light_fur, Vector3(0, 0.33, 0.16), Vector3(0.85, 0.75, 1.0))
	# head: round skull, long snout with pale cheeks, a shiny pink nose and two buck teeth
	Models.add(b, Models.sphere(0.29), fur, Vector3(0, 0.7, 0.42), Vector3(1.0, 0.92, 1.0))
	Models.add(b, Models.sphere(0.17), fur, Vector3(0, 0.63, 0.68), Vector3(0.8, 0.72, 1.45))
	Models.add(b, Models.sphere(0.068), Models.char_mat(Color(1.0, 0.5, 0.6), 0.12), Vector3(0, 0.655, 0.91))
	for sx in [-1, 1]:
		Models.add(b, Models.sphere(0.12), light_fur, Vector3(sx * 0.1, 0.585, 0.7), Vector3(1.0, 0.8, 1.1))
		Models.add(b, Models.rbox(Vector3(0.04, 0.085, 0.025), 0.01, 2), white, Vector3(sx * 0.024, 0.52, 0.84))
		# ears: big saucers, pink inside
		Models.add(b, Models.sphere(0.21), fur, Vector3(sx * 0.25, 0.98, 0.33), Vector3(1, 1, 0.22), Vector3(-0.2, sx * 0.35, sx * 0.3))
		Models.add(b, Models.sphere(0.15), pink, Vector3(sx * 0.255, 0.985, 0.36), Vector3(1, 1, 0.2), Vector3(-0.2, sx * 0.35, sx * 0.3))
		# bead eyes with a highlight; slanted brows make them look up to no good
		Models.add(b, Models.sphere(0.072), eye, Vector3(sx * 0.15, 0.79, 0.61))
		Models.add(b, Models.sphere(0.024), Models.mat(Color(1, 1, 1), 0.2, 0.0, 1.5), Vector3(sx * 0.15 + 0.022, 0.82, 0.665))
		Models.add(b, Models.rbox(Vector3(0.15, 0.04, 0.05), 0.018, 2), Models.char_mat(Color(0.25, 0.22, 0.3), 0.8), Vector3(sx * 0.14, 0.885, 0.6), Vector3.ONE, Vector3(0.2, 0, sx * 0.45))
		for k in 3:
			Models.add(b, Models.box(Vector3(0.2, 0.006, 0.006)), Models.char_mat(Color(0.3, 0.28, 0.32), 0.6), Vector3(sx * 0.19, 0.59 + k * 0.03, 0.8), Vector3.ONE, Vector3(0, -sx * 0.25, sx * (0.3 - k * 0.3)))
		# little arms tucked against the chest
		Models.add(b, Models.capsule(0.055, 0.24), fur, Vector3(sx * 0.21, 0.36, 0.36), Vector3.ONE, Vector3(1.0, 0, sx * 0.3))
		Models.add(b, Models.sphere(0.06), pink, Vector3(sx * 0.2, 0.28, 0.47))
	if not king:
		# every soldier wears a scarf of his own colour
		var scarf := Models.char_mat(SCARVES[scarf_index], 0.7)
		Models.add(b, Models.torus(0.2, 0.31), scarf, Vector3(0, 0.56, 0.27), Vector3(1, 1.1, 1), Vector3(0.85, 0, 0))
		Models.add(b, Models.rbox(Vector3(0.1, 0.26, 0.05), 0.02, 2), scarf, Vector3(0.2, 0.42, 0.42), Vector3.ONE, Vector3(0.3, 0, -0.25))


## The Mouse King's regalia: a purple robe with an ermine hem and collar, a gold chain,
## fangs, and a place on his head for the stolen crowns.
func _build_king(b: Node3D) -> void:
	var robe := Models.char_mat(Color(0.48, 0.05, 0.36), 0.4)
	var ermine := Models.char_mat(Color(0.98, 0.97, 0.94), 0.85)
	var spot := Models.char_mat(Color(0.05, 0.04, 0.06), 0.6)
	Models.add(b, Models.lathe([Vector2(0.6, 0.0), Vector2(0.6, 0.0), Vector2(0.56, 0.2), Vector2(0.4, 0.55), Vector2(0.3, 0.62)], 24), robe, Vector3(0, 0.02, -0.16), Vector3(1, 1, 0.95))
	Models.add(b, Models.lathe([Vector2(0.56, 0.0), Vector2(0.66, 0.02), Vector2(0.67, 0.1), Vector2(0.58, 0.14)], 24), ermine, Vector3(0, 0.0, -0.16), Vector3(1, 1, 0.95))
	Models.add(b, Models.torus(0.21, 0.37), ermine, Vector3(0, 0.57, 0.25), Vector3(1, 1.0, 1), Vector3(0.85, 0, 0))
	for i in 10:
		var a := TAU * i / 10.0
		Models.add(b, Models.sphere(0.03), spot, Vector3(sin(a) * 0.66, 0.08, cos(a) * 0.63 - 0.16), Vector3(1, 1.5, 1))
	Models.add(b, Models.sphere(0.07), Models.gold(), Vector3(0, 0.5, 0.5))
	for sx in [-1, 1]:
		Models.add(b, Models.cyl(0.0, 0.022, 0.09, 6), Models.char_mat(Color(1, 1, 0.95), 0.2), Vector3(sx * 0.075, 0.535, 0.8), Vector3.ONE, Vector3(PI, 0, 0))


func set_crowns(n: int) -> void:
	if _crowns == null or n == _crown_count:
		return
	_crown_count = n
	for c in _crowns.get_children():
		c.queue_free()
	for i in n:
		var c := Models.crown(0.36)
		var off := (i - (n - 1) / 2.0)
		c.position = Vector3(off * 0.11, absf(off) * -0.03 + (0.06 if i % 2 == 0 else 0.0), -absf(off) * 0.04)
		c.rotation.z = -off * 0.12
		_crowns.add_child(c)
	Models.bake_toy(_crowns, "", true)


func punch() -> void:
	_punch = 1.0


## dash_dir: non-zero while the king is winding up a charge (shown as a red line).
func _set_flash(amount: float) -> void:
	if _flash_mat == null:
		_flash_mat = StandardMaterial3D.new()
		_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_mat.albedo_color = Color(1, 1, 1, amount * 0.85)
	var on := amount > 0.02
	if on == _flash_on:
		return
	_flash_on = on
	for mesh in _flash_meshes:
		mesh.material_overlay = _flash_mat if on else null


func animate(delta: float, speed: float, dash_dir: Vector3 = Vector3.ZERO, flash: float = 0.0) -> void:
	var dt := minf(delta, MAX_DT)
	_t += dt
	_set_flash(flash)
	_punch = maxf(0.0, _punch - dt * 5.0)
	_speed = lerpf(_speed, speed, 1.0 - exp(-dt * 10.0))
	var s := _speed
	# the king is heavy: a slower, longer stride
	_gait += dt * (4.0 + 14.0 * s) * (0.65 if _king else 1.0)
	var g := _gait
	# trot: one diagonal pair swings forward and lifts while the other pushes back
	_feet_a.position = Vector3(0, maxf(0.0, cos(g)) * 0.07 * s, sin(g) * 0.12 * s)
	_feet_b.position = Vector3(0, maxf(0.0, -cos(g)) * 0.07 * s, -sin(g) * 0.12 * s)
	# body: soft bob twice per stride, stretching on the way up
	var bob := (0.5 - 0.5 * cos(g * 2.0)) * s
	# lean into turns, from how fast the rig's facing is changing
	var yaw_rate := angle_difference(_last_yaw, rotation.y) / maxf(dt, 0.001)
	_last_yaw = rotation.y
	_roll = lerpf(_roll, clampf(-yaw_rate * 0.04, -0.25, 0.25), 1.0 - exp(-dt * 8.0))
	_body.rotation.z = _roll + sin(g) * 0.05 * s
	# idle: every few seconds a quick sniff (a fast nod for half a second)
	var pitch := s * 0.12
	if s < 0.15:
		if _t > _sniff_at:
			_sniff_at = _t + randf_range(2.5, 6.0)
		var since := _t - (_sniff_at - 2.5)
		if since < 0.5:
			pitch += sin(since * 40.0) * 0.03
	_body.rotation.x = pitch
	if dash_dir != Vector3.ZERO:
		bob = 0.0
		_body.position.x = sin(_t * 70.0) * 0.03
	else:
		_body.position.x = 0.0
	_body.position.y = bob * 0.08
	# stretch on the way up, breathe at rest; a hit squashes
	var stretch := 1.0 + (bob - 0.5 * s) * 0.1 + sin(_t * 3.0) * 0.012
	_body.scale = Vector3(1.0 + _punch * 0.3, stretch - _punch * 0.3, 1.0 + _punch * 0.3)
	# the tail swings link by link, a little behind the body, and curls up at the tip
	for i in _tail.size():
		_tail[i].rotation.y = sin(_t * (5.0 + 6.0 * s) - i * 0.9) * (0.22 + 0.2 * s)
		_tail[i].rotation.x = 0.16 + sin(_t * 3.0 - i * 0.7) * 0.07
	if _flame:
		var f := 1.0 + sin(_t * 23.0) * 0.12 + sin(_t * 37.0) * 0.08
		_flame.scale = Vector3(f, 1.7 * f, f)
		_candle_light.scale = Vector3.ONE * (0.92 + 0.08 * f)
	if _dash:
		_dash.visible = dash_dir != Vector3.ZERO
		if _dash.visible:
			# line is drawn in world space: undo the rig's own rotation and scale
			var length_m := 3.5
			var basis_world := Basis.looking_at(dash_dir, Vector3.UP) * Basis.from_scale(Vector3(1, 1, length_m))
			_dash.global_transform = Transform3D(basis_world, global_position + dash_dir * length_m * 0.5 + Vector3(0, 0.05, 0))
