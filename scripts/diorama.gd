class_name Diorama
extends Node3D
## Living 3D backdrop for the menu and result screens: the Nutcracker faces the Mouse King
## across a snowy clearing, lit by lanterns, while snow falls.

const CAM_POS := Vector3(0, 2.4, 9.0)
const CAM_LOOK := Vector3(0, 1.0, 0)
## Flat snow floor (x, z) in front of the hills.
const FLOOR_ORIGIN := Vector2(-11, -6)
const FLOOR_SIZE := Vector2(22, 16)

var crowns := 7
## Finale mode: the prince and Marie, no Mouse King, fireworks overhead.
var finale := false
## Finale, first beats: still the wooden Nutcracker, the seven crowns laid before Marie.
## transform() then breaks the spell.
var spell_broken := true
var _nut: NutcrackerRig
var _king: MouseRig
var _cam: Camera3D
var _t := 0.0
var _throw := 0.0
var _next_throw := 2.5
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 2026
	add_child(Stage.make_environment())
	add_child(Stage.make_moon())
	# the valley shader with a flat floor where the characters stand, hills behind
	var ground := PlaneMesh.new()
	ground.size = Vector2(140, 140)
	ground.subdivide_width = 69
	ground.subdivide_depth = 69
	var floor_mi := Models.add(self, ground, Stage.make_valley_material(FLOOR_ORIGIN, FLOOR_SIZE, 0.0), Vector3.ZERO)
	floor_mi.extra_cull_margin = 16.0
	var scenery := Node3D.new()
	add_child(scenery)
	var mound := Models.mat(Color(0.74, 0.79, 0.94), 0.85)
	for i in 14:
		var mx := _rng.randf_range(-12, 12)
		var mz := _rng.randf_range(-14, 3)
		var p := Vector3(mx, _ground(mx, mz), mz)
		Models.add(scenery, Models.sphere(1.0), mound, p, Vector3(_rng.randf_range(1.0, 2.6), _rng.randf_range(0.25, 0.6), _rng.randf_range(1.0, 2.0)))
	for i in 28:
		var kind: String = ["fir", "fir", "lollipop", "candy", "orange"][_rng.randi() % 5]
		var prop := Models.prop(kind, _rng)
		var x := _rng.randf_range(-16, 16)
		var z := _rng.randf_range(-18, -3.5) - (0.0 if absf(x) > 5.0 else 2.0)
		prop.position = Vector3(x, _ground(x, z) - 0.08, z)
		scenery.add_child(prop)
	var gifts := Kit.gift_tree(_rng)
	gifts.position = Vector3(7.5, _ground(7.5, -4.5), -4.5)
	scenery.add_child(gifts)
	for v in [Vector3(-8.5, 0, -2.5), Vector3(-2.0, 0, -5.5), Vector3(3.5, 0, -6.5)]:
		var scene := Kit.vignette(_rng)
		scene.position = Vector3(v.x, _ground(v.x, v.z) - 0.05, v.z)
		scene.rotation.y = _rng.randf_range(-0.6, 0.6)
		scenery.add_child(scene)
	Models.bake(scenery)
	for x in [-6.5, 6.5]:
		var l := Kit.lantern()
		l.position = Vector3(x, 0, -1.5)
		add_child(l)
	add_child(Stage.make_snowfall(Vector3(0, 8, -4), Vector3(14, 1, 6)))
	_nut = NutcrackerRig.new()
	_nut.position = Vector3(-4.3, 0, 0.6)
	_nut.rotation.y = 0.75
	_nut.scale = Vector3.ONE * 1.15
	add_child(_nut)
	if finale:
		_nut.position = Vector3(-1.3, 0, 1.2)
		_nut.rotation.y = 0.5
		if spell_broken:
			_nut.become_prince()
		else:
			for i in 7:
				var crown := Models.crown(0.75)
				var arc := (i - 3) * 0.42
				crown.position = Vector3(sin(arc) * 1.5, 0.05, 2.3 - cos(arc) * 0.5)
				crown.rotation.y = arc
				add_child(crown)
		var marie := Models.marie()
		marie.position = Vector3(1.3, 0, 1.2)
		marie.rotation.y = -0.6
		marie.scale = Vector3.ONE * 1.15
		add_child(marie)
	else:
		_king = MouseRig.new(true, false)
		_king.position = Vector3(4.4, 0, -0.2)
		_king.rotation.y = -0.85
		add_child(_king)
		_king.set_crowns(crowns)
	var warm := OmniLight3D.new()
	warm.position = Vector3(0, 3.0, 3.0)
	warm.light_color = Color(1.0, 0.8, 0.6)
	warm.light_energy = 0.8
	warm.omni_range = 12.0
	add_child(warm)
	_cam = Camera3D.new()
	_cam.fov = 45.0
	add_child(_cam)
	_cam.look_at_from_position(CAM_POS, CAM_LOOK)
	_cam.make_current()
	add_child(Stage.make_grade())
	add_child(Quality.new())


## The curse of Mouserinks falls away in a swirl of snow and gold.
func transform() -> void:
	if spell_broken:
		return
	spell_broken = true
	for i in 5:
		var at := _nut.position + Vector3(0, 0.4 + i * 0.45, 0)
		Fx.burst_at(self, at, Color(1, 1, 1) if i % 2 == 0 else Color(1.0, 0.85, 0.4), 36, 220.0, 2.0)
	_nut.become_prince()
	Sfx.play("win", 0.0)


func _ground(x: float, z: float) -> float:
	return Stage.valley_height(Vector2(x, z), FLOOR_ORIGIN, FLOOR_SIZE, 0.0)


func _process(delta: float) -> void:
	_t += delta
	_next_throw -= delta
	if _next_throw <= 0.0:
		_next_throw = _rng.randf_range(2.5, 4.5)
		_throw = 1.0
	_throw = maxf(0.0, _throw - delta * 3.0)
	if finale and not spell_broken:
		_throw = 0.0
	elif finale:
		_throw = 0.0
		if _next_throw > 2.0:
			_next_throw = _rng.randf_range(0.4, 1.0)
			var colors := [Color(1.0, 0.8, 0.3), Color(1.0, 0.35, 0.5), Color(0.5, 0.8, 1.0), Color(0.6, 1.0, 0.6)]
			var at := Vector3(_rng.randf_range(-7, 7), _rng.randf_range(6, 9), _rng.randf_range(-8, -4))
			Fx.burst_at(self, at, colors[_rng.randi() % colors.size()], 40, 260.0, 1.5)
	_nut.animate(delta, 0.0, _throw)
	if _king:
		_king.animate(delta, 0.25 + 0.25 * sin(_t * 0.7))
	var sway := Vector3(sin(_t * 0.23) * 0.5, sin(_t * 0.31) * 0.12, 0)
	_cam.look_at_from_position(CAM_POS + sway, CAM_LOOK)
