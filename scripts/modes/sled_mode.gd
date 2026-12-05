class_name SledMode
extends Mode
## Konfetenburg: a sled run down the candy hill. The slope streams toward the camera; steer
## between candy canes, rocks, trees and presents, catch snowflakes, and snowball the
## mice that sled up to block the way. Reach the bottom with hearts left to win.

const RUN := 60.0
const SPEED_START := 250.0
const SPEED_END := 430.0
const LANE := Rect2(70, 420, 1140, 270)  # where the sled can steer
const OBSTACLES := ["candy-cane-red", "candy-cane-green", "rocks-medium", "tree-snow-a", "tree-snow-b",
		"present-a-cube", "present-b-round", "snowman"]
const FLAKE_R := 22.0

var _run_t := 0.0
var _speed := SPEED_START
var _scroll_px := 0.0
var _spawn_t := 1.0
var _flake_t := 0.6
var _mouse_t := 6.0
var _things: Array = []  # [Node3D view, Vector2 pos, radius, kind ("block"/"flake")]
var _flakes := 0
var _crashes := 0
var _over := false
var _noise := FastNoiseLite.new()
var _row := 0
var _flake_mat: StandardMaterial3D


func prepare_field(field: SnowField) -> void:
	field.regen_rate = 0.0
	_noise.frequency = 0.12
	for y in field.rows:
		_row += 1
		field.scroll_down(_fill_row)


func _fill_row(x: int) -> float:
	return clampf(0.55 + _noise.get_noise_2d(x, _row) * 0.6, 0.15, 1.0)


func setup_player(p: Player) -> void:
	p.can_build = false
	p.can_roll = false
	p.position = Vector2(640, 600)
	p.pose_speed = 0.0
	level.player_bounds = LANE
	var sled := Kit.piece("sled", 0.75)
	sled.rotation.y = PI
	sled.position = Vector3(0, -0.02, 0.1)
	p.rig.add_child(sled)


func intro_hint() -> String:
	return "hint_sled"


func camera_focus() -> Variant:
	return Vector2(640, 380)


func start() -> void:
	level.hud.show_banner(Loc.t("sled_go"))
	Sfx.play("dash", 0.0)
	_flake_mat = StandardMaterial3D.new()
	_flake_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flake_mat.albedo_color = Color(0.8, 0.93, 1.0)
	_flake_mat.emission_enabled = true
	_flake_mat.emission = Color(0.6, 0.85, 1.0)
	_flake_mat.emission_energy_multiplier = 2.0


func tick(delta: float) -> void:
	var p: Player = level.player
	p._face_dir = Vector2.UP
	p._face_hold = 1.0
	if _over:
		return
	_run_t += delta
	_speed = lerpf(SPEED_START, SPEED_END, clampf(_run_t / RUN, 0.0, 1.0))
	_scroll(delta)
	_spawn(delta)
	_move_things(delta)
	level.hud.set_objective("flake", "%d  ·  %d%%" % [_flakes, mini(100, int(_run_t / RUN * 100.0))])
	if _run_t >= RUN:
		_over = true
		for m in level.mice.duplicate():
			if is_instance_valid(m):
				m._on_defeated()
		level.hud.show_banner(Loc.t("sled_won"))
		level.drop_crown(p.position + Vector2(0, -90))
		level.player_bounds = level.arena


## The slope streams toward the camera: shift the field a row at a time, and slide the
## terrain smoothly between shifts with the shader's `scroll` uniform.
func _scroll(delta: float) -> void:
	_scroll_px += _speed * delta
	while _scroll_px >= SnowField.CELL:
		_scroll_px -= SnowField.CELL
		_row += 1
		level.field.scroll_down(_fill_row)
	level.stage.terrain_material.set_shader_parameter("scroll", _scroll_px / SnowField.CELL)
	# mice are carried down the hill too (slower: they sled up toward him)
	for m in level.mice:
		if is_instance_valid(m):
			m.position.y += _speed * 0.55 * delta
			if m.position.y > 760.0:
				level.mice.erase(m)
				m.queue_free()


func _spawn(delta: float) -> void:
	_spawn_t -= delta
	if _spawn_t <= 0.0:
		_spawn_t = randf_range(0.55, 1.1) * SPEED_START / _speed
		var model: String = OBSTACLES[randi() % OBSTACLES.size()]
		var big := model.begins_with("tree") or model == "snowman" or model.begins_with("rocks")
		var scale := 1.0 if big else 1.6
		var view := Kit.piece(model, scale)
		view.rotation.y = randf() * TAU
		_add(view, Vector2(randf_range(LANE.position.x, LANE.end.x), 30.0), 34.0 if big else 24.0, "block")
	_flake_t -= delta
	if _flake_t <= 0.0:
		_flake_t = randf_range(0.35, 0.8)
		var flake := MeshInstance3D.new()
		flake.mesh = Models.sphere(0.22)
		flake.material_override = _flake_mat
		_add(flake, Vector2(randf_range(LANE.position.x + 30, LANE.end.x - 30), 30.0), FLAKE_R, "flake")
	_mouse_t -= delta
	if _mouse_t <= 0.0:
		_mouse_t = randf_range(3.0, 5.5) * SPEED_START / _speed
		var m: Mouse = level.spawn_mouse(Vector2(randf_range(200, 1080), 60))
		m.hp = 1.0
		m.max_hp = 1.0
		level.hint_once("hint_sled_mice")


func _add(view: Node3D, at: Vector2, radius: float, kind: String) -> void:
	var holder := Node3D.new()
	holder.add_child(view)
	if kind == "flake":
		var glow := Models.ground_glow(Color(0.5, 0.8, 1.0, 0.45), 0.7)
		holder.add_child(glow)
	level.stage.entities.add_child(holder)
	var thing := [holder, at, radius, kind]
	_things.append(thing)
	_place(thing)


func _place(thing: Array) -> void:
	var h := 0.9 + sin(level.elapsed * 4.0 + thing[1].x) * 0.15 if thing[3] == "flake" else 0.0
	(thing[0] as Node3D).position = Stage.to3d(thing[1], h)
	if thing[3] == "flake":
		(thing[0] as Node3D).rotation.y += 0.05


func _move_things(delta: float) -> void:
	var p: Player = level.player
	for thing in _things.duplicate():
		thing[1].y += _speed * delta
		_place(thing)
		var hit: bool = p.alive and p.position.distance_to(thing[1]) < thing[2] + Player.RADIUS
		if hit and thing[3] == "flake":
			_flakes += 1
			Sfx.play("pickup", 0.1, -4.0)
			Fx.burst(level.fx_layer, thing[1], Color(0.7, 0.9, 1.0), 8, 120.0, 0.9)
			_remove(thing)
		elif hit and p._invuln <= 0.0:
			_crashes += 1
			Fx.burst(level.fx_layer, thing[1], Color(0.95, 0.97, 1.0), 16, 200.0, 0.6)
			p.hurt(thing[1] + Vector2(0, -30))
			level.hint_once("hint_sled_crash")
			_remove(thing)
		elif thing[1].y > 780.0:
			_remove(thing)


func _remove(thing: Array) -> void:
	_things.erase(thing)
	if is_instance_valid(thing[0]):
		thing[0].queue_free()


func _exit_tree() -> void:
	for thing in _things:
		if is_instance_valid(thing[0]):
			thing[0].queue_free()


func score(win: bool) -> int:
	return _flakes * 15 + level.kills * 25 + (level.player.hp * 50 + 200 if win else 0)


# ---------- autoplay: dodge what is ahead in the lane, drift toward flakes ----------

func bot_think(p: Player, _delta: float) -> bool:
	p._bot_roll = false
	if level.crown_node != null and is_instance_valid(level.crown_node):
		p._bot_move = (level.crown_node.position - p.position).normalized()
		p._bot_fire = false
		return true
	var steer := 0.0
	var best_flake := INF
	for thing in _things:
		var d: Vector2 = thing[1] - p.position
		if d.y > 20.0 or d.y < -260.0:
			continue
		if thing[3] == "block" and absf(d.x) < thing[2] + 46.0:
			steer -= signf(d.x if d.x != 0.0 else 1.0) * (300.0 - absf(d.y)) / 100.0
		elif thing[3] == "flake" and absf(d.x) < best_flake and steer == 0.0:
			best_flake = absf(d.x)
			steer = signf(d.x) * 0.6
	# stay away from the lane edges
	if p.position.x < LANE.position.x + 80.0:
		steer += 1.0
	elif p.position.x > LANE.end.x - 80.0:
		steer -= 1.0
	p._bot_move = Vector2(clampf(steer, -1.0, 1.0), (560.0 - p.position.y) * 0.01)
	p._bot_fire = false
	for m in level.mice:
		if is_instance_valid(m) and m.position.y < p.position.y and p.position.distance_to(m.position) < 420.0:
			p._bot_aim = m.position + Vector2(0, 40)
			p._bot_fire = true
	return true
