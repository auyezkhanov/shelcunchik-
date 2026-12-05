class_name MouseRig
extends Node3D
## A mouse soldier or the Mouse King (bigger, cape, crowns, red eyes). Faces +Z.

const BASE_SCALE := 1.35
const KING_SCALE := 2.5

var _body: Node3D
var _tail: Array[Node3D] = []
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


func _init(king: bool = false, candle: bool = false) -> void:
	_king = king
	var fur := Models.char_mat(Color(0.42, 0.38, 0.48) if king else Color(0.56, 0.54, 0.62), 0.85)
	var light_fur := Models.char_mat(Color(0.75, 0.72, 0.8), 0.85)
	var pink := Models.char_mat(Color(0.98, 0.62, 0.7), 0.6)
	var eye := Models.char_mat(Color(1.0, 0.1, 0.1), 0.2, 0.0, 3.0) if king else Models.char_mat(Color(0.03, 0.03, 0.05), 0.15)
	_body = Node3D.new()
	add_child(_body)
	var b := _body
	Models.add(b, Models.sphere(0.42), fur, Vector3(0, 0.4, 0), Vector3(0.85, 0.78, 1.1))
	Models.add(b, Models.sphere(0.3), light_fur, Vector3(0, 0.36, 0.2), Vector3(0.9, 0.85, 0.7))
	Models.add(b, Models.sphere(0.27), fur, Vector3(0, 0.66, 0.42))
	Models.add(b, Models.sphere(0.15), fur, Vector3(0, 0.6, 0.66), Vector3(0.9, 0.85, 1.4))
	Models.add(b, Models.sphere(0.06), pink, Vector3(0, 0.62, 0.86))
	for sx in [-1, 1]:
		Models.add(b, Models.cyl(0.17, 0.17, 0.04, 16), fur, Vector3(sx * 0.18, 0.92, 0.36), Vector3.ONE, Vector3(PI / 2 - 0.2, 0, sx * 0.3))
		Models.add(b, Models.cyl(0.11, 0.11, 0.045, 16), pink, Vector3(sx * 0.18, 0.92, 0.385), Vector3.ONE, Vector3(PI / 2 - 0.2, 0, sx * 0.3))
		Models.add(b, Models.sphere(0.05), eye, Vector3(sx * 0.11, 0.74, 0.62))
		Models.add(b, Models.sphere(0.08), pink, Vector3(sx * 0.2, 0.06, 0.25), Vector3(1, 0.6, 1.4))
		Models.add(b, Models.sphere(0.07), pink, Vector3(sx * 0.22, 0.06, -0.25), Vector3(1, 0.6, 1.3))
		for k in 2:
			Models.add(b, Models.box(Vector3(0.22, 0.01, 0.01)), Models.char_mat(Color(0.15, 0.15, 0.17)), Vector3(sx * 0.16, 0.6 + k * 0.04, 0.78), Vector3.ONE, Vector3(0, 0, sx * (0.25 - k * 0.4)))
	for i in 7:
		var seg := Models.add(b, Models.sphere(0.05 - i * 0.004), pink, Vector3(0, 0.3, -0.45 - i * 0.12))
		_tail.append(seg)
	if king:
		# royal robe around the body, with an ermine hem
		var robe := Models.char_mat(Color(0.5, 0.06, 0.38), 0.45)
		Models.add(b, Models.cyl(0.36, 0.55, 0.5, 20), robe, Vector3(0, 0.25, -0.16), Vector3(1, 1, 0.9))
		Models.add(b, Models.torus(0.48, 0.6), Models.char_mat(Color(0.97, 0.97, 0.95), 0.8), Vector3(0, 0.03, -0.1), Vector3(1, 0.6, 0.95))
		Models.add(b, Models.torus(0.18, 0.3), Models.char_mat(Color(0.97, 0.97, 0.95), 0.8), Vector3(0, 0.6, 0.2), Vector3(1, 0.6, 1), Vector3(0.3, 0, 0))
		_crowns = Node3D.new()
		_crowns.position = Vector3(0, 0.9, 0.4)
		b.add_child(_crowns)
		_dash = Models.add(self, Models.box(Vector3(0.18, 0.02, 1.0)), Models.glow(Color(1, 0.2, 0.2), 0.5), Vector3.ZERO)
		_dash.visible = false
	scale = Vector3.ONE * (KING_SCALE if king else BASE_SCALE)
	Models.bake_direct(_body, _tail)  # the tail segments wag one by one
	if candle:
		var holder := Node3D.new()
		holder.position = Vector3(0.3, 0.45, 0.45)
		b.add_child(holder)
		Models.add(holder, Models.cyl(0.05, 0.05, 0.32, 10), Models.char_mat(Color(0.98, 0.95, 0.86), 0.5), Vector3(0, 0.16, 0))
		_flame = Models.add(holder, Models.sphere(0.06), Models.glow(Color(1.0, 0.8, 0.35)), Vector3(0, 0.38, 0), Vector3(1, 1.7, 1))
		# a warm pool of light on the snow; a real OmniLight per candle mouse is too costly on the web
		_candle_light = Models.ground_glow(Color(1.0, 0.55, 0.2, 0.55), 1.3)
		_candle_light.position = Vector3(0.25, 0.04, 0.35)
		add_child(_candle_light)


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
	Models.bake(_crowns)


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
	for c in _body.get_children():
		if c is MeshInstance3D:
			c.material_overlay = _flash_mat if on else null


func animate(delta: float, speed: float, dash_dir: Vector3 = Vector3.ZERO, flash: float = 0.0) -> void:
	_t += delta
	_set_flash(flash)
	_punch = maxf(0.0, _punch - delta * 5.0)
	var hop := absf(sin(_t * 12.0)) * 0.1 * speed
	if dash_dir != Vector3.ZERO:
		hop = 0.0
		_body.position.x = sin(_t * 70.0) * 0.03
	else:
		_body.position.x = 0.0
	_body.position.y = hop
	_body.scale = Vector3(1.0 + _punch * 0.3, 1.0 - _punch * 0.3, 1.0 + _punch * 0.3)
	for i in _tail.size():
		_tail[i].position.x = sin(_t * 8.0 - i * 0.6) * 0.05 * i
		_tail[i].position.y = 0.3 + i * 0.015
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
