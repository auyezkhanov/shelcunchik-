class_name Showcase
extends Node3D
## Dev-only model studio: `-- --showcase --shot N` puts the characters and props on a
## snowy floor under the game's own lighting, for close-up frame captures.
##   shot 0: front, eye level   1: the gameplay camera angle   2: the Mouse King
##   shot 3: from behind        4: props row       5: the yurt and the Karaganda sign

var _nut: NutcrackerRig
var _mice: Array[MouseRig] = []
var _t := 0.0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var shot := 0
	var idx := args.find("--shot")
	if idx >= 0 and idx + 1 < args.size():
		shot = int(args[idx + 1])
	add_child(Stage.make_environment())
	add_child(Stage.make_moon())
	var ground := PlaneMesh.new()
	ground.size = Vector2(120, 120)
	ground.subdivide_width = 59
	ground.subdivide_depth = 59
	Models.add(self, ground, Stage.make_valley_material(Vector2(-20, -10), Vector2(40, 24), 0.0), Vector3.ZERO)
	_nut = NutcrackerRig.new()
	_nut.scale = Vector3.ONE * Player.RIG_SCALE
	_nut.position = Vector3(-1.6, 0, 0)
	add_child(_nut)
	var mouse := MouseRig.new(false, false)
	mouse.position = Vector3(0.4, 0, 0.2)
	add_child(mouse)
	var candle := MouseRig.new(false, true)
	candle.position = Vector3(1.9, 0, 0.0)
	add_child(candle)
	var king := MouseRig.new(true, false)
	king.position = Vector3(5.0, 0, -0.4)
	king.set_crowns(7)
	add_child(king)
	_mice = [mouse, candle, king]
	var crown := Models.crown(1.6)
	crown.position = Vector3(-3.4, 0.5, 0.4)
	add_child(crown)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var kinds := ["lollipop", "orange", "lemon", "ginger", "candy", "castle", "fir"]
	for i in kinds.size():
		var prop := Models.prop(kinds[i], rng)
		prop.position = Vector3(-9.0 + i * 3.0, 0, -5.0)
		add_child(prop)
	var cam := Camera3D.new()
	add_child(cam)
	var yaw := 0.0
	match shot:
		1:
			cam.fov = Stage.CAM_FOV
			cam.look_at_from_position(Vector3(0.6, 0, 0) + Stage.CAM_OFFSET * 0.75, Vector3(0.6, 0, 0))
			yaw = PI
		2:
			cam.fov = 35.0
			cam.look_at_from_position(Vector3(5.0, 2.2, 7.0), Vector3(5.0, 1.3, 0))
		3:
			cam.fov = 35.0
			cam.look_at_from_position(Vector3(0.2, 3.2, 6.5), Vector3(0.2, 1.0, 0))
			yaw = PI
		4:
			cam.fov = 40.0
			cam.look_at_from_position(Vector3(0, 3.5, 6.0), Vector3(0, 1.6, -5.0))
		5:
			var yurt := Models.yurt()
			yurt.position = Vector3(-12.0, 0, 2.0)
			yurt.rotation.y = 0.25
			add_child(yurt)
			var sign_post := Models.karaganda_sign()
			sign_post.position = Vector3(-9.9, 0, 2.6)
			sign_post.rotation.y = -0.15
			add_child(sign_post)
			_nut.position = Vector3(-7.6, 0, 3.2)
			cam.fov = 36.0
			cam.look_at_from_position(Vector3(-9.9, 2.4, 12.0), Vector3(-9.9, 1.3, 2.4))
		_:
			cam.fov = 35.0
			cam.look_at_from_position(Vector3(0.2, 1.7, 6.5), Vector3(0.2, 1.1, 0))
	cam.make_current()
	_nut.rotation.y = yaw + 0.35
	mouse.rotation.y = yaw - 0.4
	candle.rotation.y = yaw - 0.2
	king.rotation.y = yaw - 0.5
	add_child(Stage.make_grade())


func _process(delta: float) -> void:
	_t += delta
	_nut.animate(delta, 0.5, 0.0)
	for m in _mice:
		m.animate(delta, 0.4)
