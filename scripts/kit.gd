class_name Kit
extends RefCounted
## Props from Kenney's Holiday Kit (CC0, www.kenney.nl), stored in assets/kenney_holiday.
## Every model is coloured from one small palette texture, so all of them share a single
## material: after Models.bake() a whole level's worth of set dressing is one draw call.

const DIR := "res://assets/kenney_holiday/"
## Kenney models are about half the size of this game's world (a tree is 1.9 m).
const WORLD_SCALE := 1.7

static var _meshes: Dictionary = {}
static var _mat: StandardMaterial3D


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.albedo_texture = load(DIR + "Textures/colormap.png")
		# the texture is a palette of flat swatches: filtering would bleed neighbouring colours
		_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_mat.roughness = 0.75
	return _mat


## The model as one mesh (a model may be several nodes, e.g. a present and its ribbon).
static func mesh(model: String) -> Mesh:
	if _meshes.has(model):
		return _meshes[model]
	var scene: PackedScene = load(DIR + model + ".glb")
	if scene == null:
		push_error("Kit: missing model %s" % model)
		return null
	var inst := scene.instantiate()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_merge(inst, Transform3D.IDENTITY, st)
	inst.free()
	var merged := st.commit()
	_meshes[model] = merged
	return merged


static func _merge(n: Node, xf: Transform3D, st: SurfaceTool) -> void:
	var here := xf
	if n is Node3D:
		here = xf * (n as Node3D).transform
	if n is MeshInstance3D:
		var m := (n as MeshInstance3D).mesh
		for s in m.get_surface_count():
			st.append_from(m, s, here)
	for c in n.get_children():
		_merge(c, here, st)


## A placed model, `k` times the world scale.
static func piece(model: String, k: float = 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(model)
	mi.material_override = material()
	mi.scale = Vector3.ONE * WORLD_SCALE * k
	return mi


static func pick(models: Array, rng: RandomNumberGenerator) -> String:
	return models[rng.randi() % models.size()]


# ---------- ready-made groups ----------

const TREES := ["tree-snow-a", "tree-snow-b", "tree-snow-c"]
const PRESENTS := ["present-a-cube", "present-a-rectangle", "present-a-round", "present-b-cube", "present-b-round"]
const ROCKS := ["rocks-small", "rocks-medium", "rocks-large"]


static func tree(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var model := "tree-decorated-snow" if rng.randf() < 0.12 else pick(TREES, rng)
	root.add_child(piece(model, rng.randf_range(0.85, 1.35)))
	root.set_meta("instanced", true)
	return root


## A decorated tree with presents piled underneath.
static func gift_tree(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	root.add_child(piece("tree-decorated-snow", 1.15))
	for i in rng.randi_range(3, 5):
		var a := TAU * i / 5.0 + rng.randf_range(-0.3, 0.3)
		var p := piece(pick(PRESENTS, rng), rng.randf_range(0.8, 1.1))
		p.position = Vector3(sin(a), 0.0, cos(a)) * rng.randf_range(1.2, 1.6)
		p.rotation.y = rng.randf() * TAU
		root.add_child(p)
	return root


## Small scenes for the snow around the arena; each is a few models arranged together.
static func vignette(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	match rng.randi() % 7:
		0:
			root.add_child(piece("snowman-hat" if rng.randf() < 0.5 else "snowman"))
			var pile := piece("snow-pile", 1.2)
			pile.position = Vector3(0.9, 0, 0.5)
			root.add_child(pile)
		1:
			root.add_child(piece("bench"))
			var p := piece(pick(PRESENTS, rng), 0.8)
			p.position = Vector3(1.4, 0, 0.3)
			root.add_child(p)
		2:
			root.add_child(piece("sled" if rng.randf() < 0.5 else "sled-long"))
			var p := piece(pick(PRESENTS, rng), 0.7)
			p.position = Vector3(0, 0.55, 0.0)
			root.add_child(p)
		3:
			root.add_child(piece("reindeer", 1.1))
		4:
			root.add_child(piece(pick(ROCKS, rng), rng.randf_range(0.6, 1.0)))
		5:
			for i in 3:
				var p := piece(pick(PRESENTS, rng), rng.randf_range(0.8, 1.2))
				p.position = Vector3(i * 0.9 - 0.9, 0, rng.randf_range(-0.3, 0.3))
				p.rotation.y = rng.randf() * TAU
				root.add_child(p)
		_:
			for i in 2:
				var g := piece("gingerbread-man" if i == 0 else "gingerbread-woman", 1.6)
				g.position = Vector3(i * 0.8, 0, 0)
				root.add_child(g)
	return root


## A candy cane fence post (red and green alternate).
static func cane(index: int) -> Node3D:
	var root := Node3D.new()
	root.add_child(piece("candy-cane-red" if index % 2 == 0 else "candy-cane-green", 1.45))
	return root


## A street lantern with its warm light.
static func lantern() -> Node3D:
	var root := Node3D.new()
	root.add_child(piece("lantern", 1.0))
	var light := OmniLight3D.new()
	light.position = Vector3(0, 2.6, 0.3)
	light.light_color = Color(1.0, 0.75, 0.45)
	light.light_energy = 1.6
	light.omni_range = 7.5
	root.add_child(light)
	return root
