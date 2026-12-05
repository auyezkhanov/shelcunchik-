class_name Icons
extends Node
## UI icons rendered from the game's own 3D toy models (lacquered heart, gold crown,
## snowball, a bust of Drosselmeier...), so the HUD matches the world instead of being
## flat vector shapes. Each icon is rendered once into a small offscreen viewport at
## startup and kept as a texture; until then `get_tex()` returns null and the HUD waits.

const SIZE := 128
const PORTRAIT_SIZE := 256

static var _tex: Dictionary = {}


static func get_tex(icon: String) -> Texture2D:
	return _tex.get(icon)


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return  # nothing renders headless (tests, bot runs)
	for icon in ["heart", "crown", "snowball", "mentor", "mouse", "gift", "flake", "clock", "sled", "tree", "rink", "king"]:
		await _bake(icon)
	# dev: `-- --dump-icons` writes them to user://icons/ for a look, then quits
	if OS.get_cmdline_user_args().has("--dump-icons"):
		DirAccess.make_dir_recursive_absolute("user://icons")
		for icon in _tex:
			(_tex[icon] as ImageTexture).get_image().save_png("user://icons/%s.png" % icon)
		print("icons: ", ProjectSettings.globalize_path("user://icons"))
		get_tree().quit()


func _bake(icon: String) -> void:
	var px := PORTRAIT_SIZE if icon == "mentor" else SIZE
	var vp := SubViewport.new()
	vp.size = Vector2i(px, px)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_CLEAR_COLOR
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.55, 0.6, 0.85)
	we.environment.ambient_light_energy = 0.55
	we.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	vp.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, -30, 0)
	key.light_energy = 1.35
	key.light_color = Color(1.0, 0.95, 0.88)
	vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-10, 150, 0)
	rim.light_energy = 0.9
	rim.light_color = Color(0.6, 0.75, 1.0)
	vp.add_child(rim)
	var spec := _model(icon)
	vp.add_child(spec[0])
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = spec[2]
	cam.position = spec[1] + Vector3(0, 0, 10)
	vp.add_child(cam)
	cam.current = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	if img != null and not img.is_empty():
		img.generate_mipmaps()
		_tex[icon] = ImageTexture.create_from_image(img)
	vp.queue_free()


## [root node, point to look at, ortho size]
func _model(icon: String) -> Array:
	var root := Node3D.new()
	match icon:
		"heart":
			var red := Models.char_mat(Color(0.9, 0.1, 0.2), 0.18)
			for sx in [-1, 1]:
				Models.add(root, Models.sphere(0.5), red, Vector3(sx * 0.36, 0.18, 0), Vector3(1, 1, 0.75))
			Models.add(root, Models.box(Vector3(0.74, 0.74, 0.62)), red, Vector3(0, -0.16, 0), Vector3.ONE, Vector3(0, 0, PI / 4))
			root.rotation = Vector3(0.15, -0.35, 0.0)
			return [root, Vector3(0, -0.1, 0), 2.0]
		"crown":
			var c := Models.crown(2.2)
			c.rotation = Vector3(0.35, 0.3, 0.0)
			root.add_child(c)
			return [root, Vector3(0, 0.38, 0), 1.45]
		"snowball":
			var snow := Models.char_mat(Color(0.93, 0.96, 1.0), 0.55)
			Models.add(root, Models.sphere(0.6), snow, Vector3.ZERO)
			for i in 6:
				var a := TAU * i / 6.0
				Models.add(root, Models.sphere(0.2), snow, Vector3(cos(a) * 0.45, sin(a) * 0.4, 0.2), Vector3(1, 1, 0.5))
			return [root, Vector3.ZERO, 1.5]
		"mentor":
			root.add_child(Models.drosselmeyer())
			root.rotation.y = 0.28
			return [root, Vector3(0, 1.6, 0), 1.3]
		"mouse":
			var m := MouseRig.new()
			m.rotation.y = 0.5
			root.add_child(m)
			return [root, Vector3(0, 0.85, 0.6), 1.5]
		"gift":
			var g := Kit.piece("present-a-cube", 1.0)
			g.rotation = Vector3(0.0, 0.6, 0.0)
			root.add_child(g)
			root.rotation.x = 0.35
			return [root, Vector3(0, 0.3, 0), 1.25]
		"flake":
			var ice := Models.char_mat(Color(0.75, 0.9, 1.0), 0.1, 0.0, 0.25)
			for i in 6:
				var arm := Node3D.new()
				arm.rotation.z = TAU * i / 6.0
				root.add_child(arm)
				Models.add(arm, Models.box(Vector3(0.12, 0.62, 0.08)), ice, Vector3(0, 0.33, 0))
				for sx in [-1, 1]:
					Models.add(arm, Models.box(Vector3(0.08, 0.24, 0.06)), ice, Vector3(sx * 0.1, 0.5, 0), Vector3.ONE, Vector3(0, 0, sx * 0.8))
			root.rotation = Vector3(0.25, 0.3, 0)
			return [root, Vector3.ZERO, 1.6]
		"sled":
			var sl := Kit.piece("sled", 1.0)
			sl.rotation = Vector3(0.0, 0.75, 0.0)
			root.add_child(sl)
			root.rotation.x = 0.4
			return [root, Vector3(0.1, 0.25, 0), 2.3]
		"tree":
			var rng := RandomNumberGenerator.new()
			rng.seed = 7
			var t := Kit.gift_tree(rng)
			root.add_child(t)
			root.rotation.x = 0.2
			return [root, Vector3(0, 1.75, 0), 4.2]
		"rink":
			var ice := Models.char_mat(Color(0.72, 0.88, 1.0), 0.08, 0.0, 0.1)
			Models.add(root, Models.cyl(0.62, 0.62, 0.14, 40), ice, Vector3.ZERO)
			Models.add(root, Models.cyl(0.26, 0.26, 0.16, 24), Models.char_mat(Color(0.05, 0.12, 0.35), 0.1), Vector3(0.18, 0.01, 0.12))
			var mm := MouseRig.new()
			mm.scale = Vector3.ONE * 0.42
			mm.position = Vector3(-0.25, 0.07, -0.05)
			mm.rotation.y = 0.9
			root.add_child(mm)
			root.rotation = Vector3(0.7, 0.4, 0)
			return [root, Vector3(0, 0.15, 0), 1.6]
		"king":
			var k := MouseRig.new()
			k.rotation.y = 0.45
			root.add_child(k)
			var cr := Models.crown(1.1)
			cr.position = Vector3(0, 1.22, 0.45)
			root.add_child(cr)
			return [root, Vector3(0, 0.95, 0.6), 1.8]
		_:  # "clock": a gold pocket watch
			var gold := Models.gold()
			Models.add(root, Models.cyl(0.55, 0.55, 0.16, 32), gold, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, 0, 0))
			Models.add(root, Models.cyl(0.46, 0.46, 0.18, 32), Models.char_mat(Color(0.97, 0.95, 0.88), 0.3), Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, 0, 0))
			Models.add(root, Models.box(Vector3(0.05, 0.32, 0.04)), Models.char_mat(Color(0.1, 0.08, 0.1), 0.3), Vector3(0, 0.13, 0.1))
			Models.add(root, Models.box(Vector3(0.24, 0.05, 0.04)), Models.char_mat(Color(0.1, 0.08, 0.1), 0.3), Vector3(0.1, 0, 0.1))
			Models.add(root, Models.torus(0.08, 0.14), gold, Vector3(0, 0.66, 0))
			root.rotation = Vector3(0.2, -0.3, 0)
			return [root, Vector3(0, 0.08, 0), 1.6]
