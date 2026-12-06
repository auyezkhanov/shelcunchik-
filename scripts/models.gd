class_name Models
extends RefCounted
## Toy-like 3D pieces assembled from primitive meshes. Meshes and materials are cached,
## so hundreds of props share a handful of resources.

static var _mats: Dictionary = {}
static var _meshes: Dictionary = {}


static func mat(c: Color, rough: float = 0.55, metal: float = 0.0, emit: float = 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f|%.2f" % [c.to_html(), rough, metal, emit]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	_mats[key] = m
	return m


const TOY_SHADER := preload("res://shaders/toy.gdshader")


## Character material: lacquered toy paint (glossy reflections, soft rim) from toy.gdshader.
## Painted wood is kept fairly glossy whatever `rough` says; fur and cloth stay matte.
static func char_mat(c: Color, rough: float = 0.55, metal: float = 0.0, emit: float = 0.0) -> Material:
	var key := "char|%s|%.2f|%.2f|%.2f" % [c.to_html(), rough, metal, emit]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = TOY_SHADER
	m.set_shader_parameter("albedo", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("roughness", rough)
	m.set_shader_parameter("metallic", metal)
	m.set_shader_parameter("emission", emit)
	_mats[key] = m
	return m


static func glow(c: Color, alpha: float = 1.0) -> StandardMaterial3D:
	var key := "glow|%s|%.2f" % [c.to_html(), alpha]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c.r, c.g, c.b, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[key] = m
	return m


static func sphere(r: float) -> SphereMesh:
	var key := "s%.3f" % r
	if not _meshes.has(key):
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2.0
		m.radial_segments = 18
		m.rings = 9
		_meshes[key] = m
	return _meshes[key]


static func box(s: Vector3) -> BoxMesh:
	var key := "b%s" % s
	if not _meshes.has(key):
		var m := BoxMesh.new()
		m.size = s
		_meshes[key] = m
	return _meshes[key]


static func cyl(top: float, bottom: float, h: float, segs: int = 18) -> CylinderMesh:
	var key := "c%.3f|%.3f|%.3f|%d" % [top, bottom, h, segs]
	if not _meshes.has(key):
		var m := CylinderMesh.new()
		m.top_radius = top
		m.bottom_radius = bottom
		m.height = h
		m.radial_segments = segs
		m.rings = 1
		_meshes[key] = m
	return _meshes[key]


static func torus(inner: float, outer: float) -> TorusMesh:
	var key := "t%.3f|%.3f" % [inner, outer]
	if not _meshes.has(key):
		var m := TorusMesh.new()
		m.inner_radius = inner
		m.outer_radius = outer
		m.rings = 24
		m.ring_segments = 10
		_meshes[key] = m
	return _meshes[key]


static func prism(s: Vector3) -> PrismMesh:
	var key := "p%s" % s
	if not _meshes.has(key):
		var m := PrismMesh.new()
		m.size = s
		_meshes[key] = m
	return _meshes[key]


static func capsule(r: float, h: float) -> CapsuleMesh:
	var key := "k%.3f|%.3f" % [r, h]
	if not _meshes.has(key):
		var m := CapsuleMesh.new()
		m.radius = r
		m.height = h
		m.radial_segments = 14
		m.rings = 5
		_meshes[key] = m
	return _meshes[key]


## A lathe-turned shape, like a real wooden toy part: `pts` is the profile as
## (radius, height) from the bottom up, spun around the Y axis with smooth normals.
## Repeat a point to get a hard edge there; start or end at radius 0 to close the shape.
static func lathe(pts: Array, segs: int = 20) -> ArrayMesh:
	var key := "l%d|%s" % [segs, pts]
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := pts.size()
	for i in n:
		var here: Vector2 = pts[i]
		var prev: Vector2 = pts[i - 1] if i > 0 and pts[i - 1] != here else here
		var next: Vector2 = pts[i + 1] if i < n - 1 and pts[i + 1] != here else here
		var t := next - prev
		if t.length() < 0.00001:
			t = Vector2(0, 1)
		var out := Vector2(t.y, -t.x).normalized()
		for j in segs + 1:
			var a := TAU * j / segs
			st.set_normal(Vector3(cos(a) * out.x, out.y, sin(a) * out.x))
			st.add_vertex(Vector3(cos(a) * here.x, here.y, sin(a) * here.x))
	for i in n - 1:
		if pts[i] == pts[i + 1]:
			continue
		for j in segs:
			var a := i * (segs + 1) + j
			var b := a + segs + 1
			st.add_index(a)
			st.add_index(a + 1)
			st.add_index(b)
			st.add_index(a + 1)
			st.add_index(b + 1)
			st.add_index(b)
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh


## A box with rounded edges and corners (radius `r`): sanded wood instead of a sharp crate.
static func rbox(size: Vector3, r: float, seg: int = 3) -> ArrayMesh:
	var key := "r%s|%.3f|%d" % [size, r, seg]
	if _meshes.has(key):
		return _meshes[key]
	var half := size * 0.5
	r = minf(r, minf(half.x, minf(half.y, half.z)) - 0.0005)
	var inner := half - Vector3(r, r, r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [normal axis, its sign, u axis, v axis] with u x v pointing out of the face
	var faces := [[0, 1.0, 1, 2], [0, -1.0, 2, 1], [1, 1.0, 2, 0], [1, -1.0, 0, 2], [2, 1.0, 0, 1], [2, -1.0, 1, 0]]
	var per := (seg + 1) * 2
	var base := 0
	for f in faces:
		var w: int = f[0]
		var u: int = f[2]
		var v: int = f[3]
		var cu := _rbox_coords(half[u], inner[u], seg)
		var cv := _rbox_coords(half[v], inner[v], seg)
		for j in per:
			for i in per:
				var p := Vector3.ZERO
				p[w] = f[1] * half[w]
				p[u] = cu[i]
				p[v] = cv[j]
				var core := p.clamp(-inner, inner)
				var nrm := (p - core).normalized()
				st.set_normal(nrm)
				st.add_vertex(core + nrm * r)
		for j in per - 1:
			for i in per - 1:
				var a := base + j * per + i
				st.add_index(a)
				st.add_index(a + per)
				st.add_index(a + 1)
				st.add_index(a + 1)
				st.add_index(a + per)
				st.add_index(a + per + 1)
		base += per * per
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh


static func _rbox_coords(h: float, inner: float, seg: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for k in seg + 1:
		out.append(-h + (h - inner) * k / seg)
	for k in seg + 1:
		out.append(inner + (h - inner) * k / seg)
	return out


static func add(parent: Node3D, mesh: Mesh, m: Material, pos: Vector3,
		scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.scale = scl
	mi.rotation = rot
	parent.add_child(mi)
	return mi


## Merges every MeshInstance3D under `root` into one mesh per material, so hundreds of static
## props cost a handful of draw calls instead of one each. The original nodes are freed.
static func bake(root: Node3D) -> void:
	var tools := {}
	for c in root.get_children():
		if c is Node3D:
			_collect(c, (c as Node3D).transform, tools)
	for c in root.get_children():
		root.remove_child(c)
		c.queue_free()
	for m in tools:
		var mi := MeshInstance3D.new()
		mi.mesh = (tools[m] as SurfaceTool).commit()
		mi.material_override = m
		root.add_child(mi)


## Merges only the direct MeshInstance3D children of `node` (one mesh per material) and
## leaves every other child alone: for rigs, whose pivots must keep moving separately.
## `skip` lists meshes that are animated on their own (tail segments, flames).
static func bake_direct(node: Node3D, skip: Array = []) -> void:
	var tools := {}
	var used: Array[MeshInstance3D] = []
	for c in node.get_children():
		if c is MeshInstance3D and c.visible and not skip.has(c):
			_collect(c, (c as MeshInstance3D).transform, tools)
			used.append(c)
	if used.size() < 2:
		return
	for c in used:
		node.remove_child(c)
		c.free()
	for m in tools:
		var mi := MeshInstance3D.new()
		mi.mesh = (tools[m] as SurfaceTool).commit()
		mi.material_override = m
		node.add_child(mi)


static var _toy_meshes: Dictionary = {}
static var _toy_mat: ShaderMaterial


## The one material every toy-baked mesh shares (the paint is stored per vertex).
static func toy_baked_mat() -> ShaderMaterial:
	if _toy_mat == null:
		_toy_mat = ShaderMaterial.new()
		_toy_mat.shader = TOY_SHADER
		_toy_mat.set_shader_parameter("baked", true)
	return _toy_mat


static func toy_has(key: String) -> bool:
	return _toy_meshes.has(key)


## Merges the direct MeshInstance3D children of `node` into ONE mesh with ONE material,
## whatever their paints: each vertex carries its own colour, gloss and glow. A character
## part is then a single draw call. With a `key` the mesh is built once and reused by every
## later copy (check toy_has(key) first and skip building the pieces).
static func bake_toy(node: Node3D, key: String = "", deep: bool = false) -> MeshInstance3D:
	var mesh: ArrayMesh = _toy_meshes.get(key)
	if mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var count := [0]
		var used: Array[Node] = []
		for c in node.get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).visible:
				_toy_append(c, (c as MeshInstance3D).transform, st, count)
				used.append(c)
			elif deep and c is Node3D:
				_toy_append_tree(c, (c as Node3D).transform, st, count)
				used.append(c)
		for c in used:
			node.remove_child(c)
			c.free()
		mesh = st.commit()
		if key != "":
			_toy_meshes[key] = mesh
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = toy_baked_mat()
	node.add_child(mi)
	return mi


static func _toy_append_tree(n: Node3D, xf: Transform3D, st: SurfaceTool, count: Array) -> void:
	if n is MeshInstance3D and n.visible:
		_toy_append(n, xf, st, count)
	for c in n.get_children():
		if c is Node3D:
			_toy_append_tree(c, xf * (c as Node3D).transform, st, count)


static func _toy_append(mi: MeshInstance3D, xf: Transform3D, st: SurfaceTool, count: Array) -> void:
	# a mesh that is already toy-baked (a crown, say) keeps the paint its vertices carry
	var rebake := mi.material_override == _toy_mat and _toy_mat != null
	var paint := [Color.WHITE, 0.5, 0.0, 0.0] if rebake else _toy_paint(mi.material_override)
	var normal_xf := xf.basis.inverse().transposed()
	for s in mi.mesh.get_surface_count():
		var arrays := mi.mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var base: int = count[0]
		for i in verts.size():
			if rebake:
				st.set_color(arrays[Mesh.ARRAY_COLOR][i])
				st.set_uv(arrays[Mesh.ARRAY_TEX_UV][i])
				st.set_uv2(arrays[Mesh.ARRAY_TEX_UV2][i])
			else:
				st.set_color(paint[0])
				st.set_uv(Vector2(paint[1], paint[2]))
				st.set_uv2(Vector2(paint[3], 0.0))
			st.set_normal((normal_xf * normals[i]).normalized())
			st.add_vertex(xf * verts[i])
		var indices = arrays[Mesh.ARRAY_INDEX]
		if indices == null or indices.size() == 0:
			for i in verts.size():
				st.add_index(base + i)
		else:
			for i in indices:
				st.add_index(base + i)
		count[0] = base + verts.size()


## [albedo, roughness, metallic, emission] of a char_mat() or mat() material.
static func _toy_paint(m: Material) -> Array:
	if m is ShaderMaterial:
		var sm := m as ShaderMaterial
		var a: Vector3 = sm.get_shader_parameter("albedo")
		return [Color(a.x, a.y, a.z), sm.get_shader_parameter("roughness"), sm.get_shader_parameter("metallic"), sm.get_shader_parameter("emission")]
	if m is StandardMaterial3D:
		var bm := m as StandardMaterial3D
		return [bm.albedo_color, bm.roughness, bm.metallic, bm.emission_energy_multiplier if bm.emission_enabled else 0.0]
	return [Color.WHITE, 0.5, 0.0, 0.0]


static func _collect(n: Node3D, xf: Transform3D, tools: Dictionary) -> void:
	if n is MeshInstance3D and n.visible:
		var mi := n as MeshInstance3D
		var m: Material = mi.material_override
		if not tools.has(m):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[m] = st
		for s in mi.mesh.get_surface_count():
			(tools[m] as SurfaceTool).append_from(mi.mesh, s, xf)
	for c in n.get_children():
		if c is Node3D:
			_collect(c, xf * (c as Node3D).transform, tools)


## Damped spring step for procedural animation: `state` is (value, velocity); returns the
## new state. zeta < 1 overshoots and settles, which reads as weight and springiness.
static func spring(state: Vector2, target: float, stiffness: float, zeta: float, dt: float) -> Vector2:
	var v := state.y + (-stiffness * (state.x - target) - 2.0 * zeta * sqrt(stiffness) * state.y) * dt
	return Vector2(state.x + v * dt, v)


static var _glow_tex: GradientTexture2D


## A soft white dot (radial falloff), shared by glows and snowflakes.
static func soft_dot() -> GradientTexture2D:
	if _glow_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_glow_tex = GradientTexture2D.new()
		_glow_tex.gradient = g
		_glow_tex.fill = GradientTexture2D.FILL_RADIAL
		_glow_tex.fill_from = Vector2(0.5, 0.5)
		_glow_tex.fill_to = Vector2(1.0, 0.5)
		_glow_tex.width = 64
		_glow_tex.height = 64
	return _glow_tex

## A soft additive light pool on the ground: looks like a small lamp without costing a real light.
static func ground_glow(c: Color, radius: float) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = soft_dot()
	m.albedo_color = c
	m.no_depth_test = false
	var q := PlaneMesh.new()
	q.size = Vector2(radius * 2, radius * 2)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static var _contact_mat: StandardMaterial3D


## A soft dark patch under a character: grounds it on the snow where the moon's shadow
## falls off to the side (ambient occlusion, faked).
static func contact_shadow(radius: float) -> MeshInstance3D:
	if _contact_mat == null:
		_contact_mat = StandardMaterial3D.new()
		_contact_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_contact_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_contact_mat.albedo_texture = soft_dot()
		_contact_mat.albedo_color = Color(0.04, 0.05, 0.14, 0.5)
	var q := PlaneMesh.new()
	q.size = Vector2(radius * 2, radius * 2)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = _contact_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = 0.03
	return mi


# ---------- shared pieces ----------

static func gold() -> Material:
	return char_mat(Color(1.0, 0.76, 0.26), 0.25, 0.85, 0.12)


## A royal crown: gold band set with gems, five points tipped with pearls, and two gold
## arches over a red velvet cap. One baked mesh, shared by every crown in the game.
static func crown(k: float = 1.0) -> Node3D:
	var root := Node3D.new()
	if not toy_has("crown"):
		var g := gold()
		add(root, lathe([Vector2(0.225, 0.0), Vector2(0.262, 0.015), Vector2(0.27, 0.13), Vector2(0.25, 0.16), Vector2(0.22, 0.15)], 24), g, Vector3.ZERO)
		add(root, sphere(0.23), char_mat(Color(0.72, 0.05, 0.16), 0.65), Vector3(0, 0.17, 0), Vector3(1, 0.62, 1))
		var gems := [Color(0.95, 0.1, 0.25), Color(0.15, 0.45, 1.0), Color(0.2, 0.85, 0.4)]
		for i in 5:
			var a := TAU * i / 5.0
			var out := Vector3(sin(a), 0, cos(a))
			add(root, cyl(0.0, 0.07, 0.2, 8), g, out * 0.24 + Vector3(0, 0.25, 0))
			add(root, sphere(0.04), mat(Color(1, 0.96, 0.85), 0.15, 0.0, 1.6), out * 0.24 + Vector3(0, 0.37, 0))
			var b := TAU * (i + 0.5) / 5.0
			add(root, sphere(0.042), mat(gems[i % 3], 0.1, 0.0, 1.3), Vector3(sin(b) * 0.265, 0.075, cos(b) * 0.265))
		for yaw in [0.0, PI / 2.0]:
			add(root, torus(0.185, 0.22), g, Vector3(0, 0.2, 0), Vector3(1, 1.0, 1), Vector3(PI / 2.0, yaw, 0))
		add(root, sphere(0.06), g, Vector3(0, 0.44, 0))
	bake_toy(root, "crown")
	root.scale = Vector3.ONE * k
	return root


## Marie, a little girl in a festive dress (finale only).
static func marie() -> Node3D:
	var root := Node3D.new()
	var dress := char_mat(Color(0.96, 0.5, 0.66), 0.45)
	var lace := char_mat(Color(1, 1, 1), 0.5)
	var skin := char_mat(Color(0.99, 0.85, 0.74), 0.55)
	var hair := char_mat(Color(0.5, 0.28, 0.13), 0.6)
	var dark := char_mat(Color(0.08, 0.06, 0.1), 0.2)
	var ribbon := char_mat(Color(0.9, 0.15, 0.3), 0.3)
	# a bell skirt with a lace hem, a fitted bodice, a sash and puffed sleeves
	add(root, lathe([Vector2(0, 0.08), Vector2(0.56, 0.08), Vector2(0.58, 0.14), Vector2(0.5, 0.4), Vector2(0.3, 0.8), Vector2(0.19, 0.98), Vector2(0.2, 1.25), Vector2(0.13, 1.33), Vector2(0, 1.33)], 24), dress, Vector3.ZERO)
	add(root, torus(0.5, 0.6), lace, Vector3(0, 0.1, 0), Vector3(1, 0.6, 1))
	add(root, torus(0.15, 0.22), ribbon, Vector3(0, 0.98, 0), Vector3(1, 1.2, 1))
	add(root, sphere(0.09), ribbon, Vector3(0, 0.98, -0.2), Vector3(1.8, 1, 0.6))
	add(root, torus(0.08, 0.15), lace, Vector3(0, 1.32, 0), Vector3(1, 0.7, 1))
	for sx in [-1, 1]:
		add(root, sphere(0.11), dress, Vector3(sx * 0.24, 1.22, 0))
		add(root, capsule(0.045, 0.42), skin, Vector3(sx * 0.3, 1.0, 0.06), Vector3.ONE, Vector3(0.25, 0, sx * 0.22))
		add(root, sphere(0.055), skin, Vector3(sx * 0.345, 0.8, 0.12))
		add(root, sphere(0.07), char_mat(Color(0.25, 0.12, 0.1), 0.3), Vector3(sx * 0.13, 0.05, 0.42), Vector3(1, 0.6, 1.5))
	# head: big eyes with a sparkle, blush, a smile, hair in two tied bunches
	add(root, sphere(0.27), skin, Vector3(0, 1.6, 0.02), Vector3(1, 0.96, 0.95))
	add(root, sphere(0.29), hair, Vector3(0, 1.67, -0.07), Vector3(1.02, 0.95, 0.95))
	add(root, sphere(0.2), hair, Vector3(0, 1.8, 0.1), Vector3(1.25, 0.5, 0.8))
	for sx in [-1, 1]:
		add(root, sphere(0.13), hair, Vector3(sx * 0.33, 1.46, -0.06), Vector3(0.8, 1.5, 0.8))
		add(root, sphere(0.05), ribbon, Vector3(sx * 0.3, 1.63, -0.04))
		add(root, sphere(0.048), dark, Vector3(sx * 0.1, 1.61, 0.25), Vector3(1, 1.25, 0.5))
		add(root, sphere(0.016), mat(Color(1, 1, 1), 0.2, 0.0, 1.5), Vector3(sx * 0.1 + 0.018, 1.632, 0.275))
		add(root, sphere(0.055), char_mat(Color(1.0, 0.55, 0.58), 0.6), Vector3(sx * 0.17, 1.52, 0.22), Vector3(1, 0.7, 0.3))
	add(root, torus(0.035, 0.055), ribbon, Vector3(0, 1.49, 0.25), Vector3(1.3, 1, 0.5), Vector3(PI / 2 - 0.5, 0, 0))
	bake_toy(root, "marie")
	return root


## Godfather Drosselmeier, the clockmaker (a bust, for the mentor portrait): yellow coat,
## a black patch over his right eye and, as in Hoffmann, a wig of spun glass.
static func drosselmeyer() -> Node3D:
	var root := Node3D.new()
	var coat := char_mat(Color(0.86, 0.62, 0.16), 0.32)
	var skin := char_mat(Color(0.98, 0.8, 0.66), 0.45)
	var glass := char_mat(Color(0.9, 0.95, 1.0), 0.08, 0.0, 0.08)
	var black := char_mat(Color(0.04, 0.04, 0.06), 0.2)
	var white := char_mat(Color(0.97, 0.97, 0.98), 0.4)
	add(root, cyl(0.36, 0.62, 0.7, 28), coat, Vector3(0, 0.95, 0))
	add(root, sphere(0.24), coat, Vector3(-0.42, 1.18, 0), Vector3(1, 0.7, 1))
	add(root, sphere(0.24), coat, Vector3(0.42, 1.18, 0), Vector3(1, 0.7, 1))
	add(root, prism(Vector3(0.3, 0.3, 0.1)), white, Vector3(0, 1.2, 0.36), Vector3.ONE, Vector3(0, 0, PI))
	add(root, sphere(0.06), gold(), Vector3(0, 1.02, 0.5))
	add(root, cyl(0.13, 0.15, 0.2, 16), skin, Vector3(0, 1.35, 0))
	add(root, sphere(0.33), skin, Vector3(0, 1.66, 0.02), Vector3(0.95, 1.05, 0.95))
	# the glass wig: glossy curls around the back and sides, a smooth crown on top
	add(root, sphere(0.34), glass, Vector3(0, 1.8, -0.06), Vector3(1.02, 0.78, 1.0))
	for i in 7:
		var a := lerpf(-2.2, 2.2, i / 6.0)
		add(root, sphere(0.14), glass, Vector3(sin(a) * 0.33, 1.6 - absf(a) * 0.04, cos(a) * -0.3 + 0.02))
	for sx in [-1, 1]:
		add(root, sphere(0.12), glass, Vector3(sx * 0.37, 1.58, -0.04))
		add(root, sphere(0.1), glass, Vector3(sx * 0.35, 1.45, -0.06))
	# face: one bright eye under a bushy brow, a black patch over the other
	add(root, sphere(0.075), white, Vector3(0.12, 1.7, 0.29), Vector3(1, 1, 0.5))
	add(root, sphere(0.045), black, Vector3(0.125, 1.7, 0.325), Vector3(1, 1, 0.5))
	add(root, sphere(0.015), white, Vector3(0.14, 1.715, 0.345))
	add(root, box(Vector3(0.16, 0.05, 0.06)), white, Vector3(0.12, 1.8, 0.29), Vector3.ONE, Vector3(0, 0, 0.18))
	add(root, cyl(0.1, 0.1, 0.03, 20), black, Vector3(-0.12, 1.71, 0.3), Vector3(1, 1, 1), Vector3(PI / 2 - 0.15, 0, 0))
	add(root, box(Vector3(0.68, 0.025, 0.025)), black, Vector3(0.0, 1.79, 0.22), Vector3.ONE, Vector3(0, 0.0, -0.35))
	add(root, sphere(0.085), skin, Vector3(0, 1.6, 0.34), Vector3(0.9, 1.1, 1.0))
	add(root, sphere(0.07), char_mat(Color(1.0, 0.55, 0.55), 0.5), Vector3(0.2, 1.58, 0.25), Vector3(1, 0.7, 0.4))
	add(root, sphere(0.07), char_mat(Color(1.0, 0.55, 0.55), 0.5), Vector3(-0.2, 1.58, 0.25), Vector3(1, 0.7, 0.4))
	add(root, sphere(0.1), white, Vector3(-0.08, 1.5, 0.3), Vector3(1.1, 0.45, 0.6), Vector3(0, 0, 0.35))
	add(root, sphere(0.1), white, Vector3(0.08, 1.5, 0.3), Vector3(1.1, 0.45, 0.6), Vector3(0, 0, -0.35))
	add(root, box(Vector3(0.12, 0.025, 0.02)), char_mat(Color(0.45, 0.15, 0.15), 0.4), Vector3(0.02, 1.43, 0.31), Vector3.ONE, Vector3(0, 0, 0.12))
	return root


## Easter egg: a signpost pointing home to Karaganda.
static func karaganda_sign() -> Node3D:
	var root := Node3D.new()
	var wood := mat(Color(0.45, 0.3, 0.18), 0.8)
	add(root, cyl(0.07, 0.08, 2.4, 8), wood, Vector3(0, 1.2, 0))
	var boards := [["Қарағанды", 2.05, 0.15], ["Караганда", 1.55, -0.12]]
	for b in boards:
		var board := Node3D.new()
		board.position = Vector3(0, b[1], 0)
		board.rotation.y = b[2]
		root.add_child(board)
		add(board, box(Vector3(1.7, 0.36, 0.06)), mat(Color(0.25, 0.55, 0.85), 0.5), Vector3(0.75, 0, 0))
		add(board, prism(Vector3(0.36, 0.3, 0.06)), mat(Color(0.25, 0.55, 0.85), 0.5), Vector3(1.75, 0, 0), Vector3.ONE, Vector3(0, 0, -PI / 2))
		var label := Label3D.new()
		label.text = b[0]
		label.font = Game.font_heavy
		label.font_size = 64
		label.pixel_size = 0.004
		label.modulate = Color(1.0, 0.85, 0.3)
		label.outline_size = 0
		label.position = Vector3(0.8, 0, 0.04)
		board.add_child(label)
	add(root, sphere(0.25), mat(Color(0.95, 0.97, 1.0), 0.85), Vector3(0, 2.4, 0), Vector3(1, 0.5, 1))
	return root


## Easter egg: a Kazakh yurt (киіз үй) by the signpost: felt walls, a domed roof under
## snow, the shanyrak crown ring on top, an ornamented red door and woven bands.
static func yurt() -> Node3D:
	var root := Node3D.new()
	var felt := mat(Color(0.94, 0.89, 0.8), 0.9)
	var red := mat(Color(0.72, 0.12, 0.12), 0.6)
	var gold := mat(Color(0.95, 0.72, 0.25), 0.35, 0.4)
	var wood := mat(Color(0.5, 0.3, 0.16), 0.7)
	var snow := mat(Color(0.93, 0.96, 1.0), 0.85)
	add(root, lathe([Vector2(0, 0), Vector2(1.45, 0), Vector2(1.45, 0), Vector2(1.4, 1.05),
			Vector2(1.4, 1.05), Vector2(0, 1.05)], 28), felt, Vector3.ZERO)
	add(root, lathe([Vector2(1.52, 1.0), Vector2(1.5, 1.12), Vector2(1.1, 1.55),
			Vector2(0.55, 1.88), Vector2(0.32, 1.95), Vector2(0, 1.95)], 28), felt, Vector3.ZERO)
	add(root, lathe([Vector2(1.38, 1.22), Vector2(1.08, 1.62), Vector2(0.56, 1.93),
			Vector2(0.3, 2.0), Vector2(0, 2.0)], 28), snow, Vector3(0, 0.02, 0))
	add(root, torus(0.26, 0.36), wood, Vector3(0, 2.02, 0), Vector3(1, 0.6, 1))
	add(root, sphere(0.2), gold, Vector3(0, 2.05, 0), Vector3(1, 0.45, 1))
	for band in [[0.78, red], [0.92, gold], [0.28, red]]:
		add(root, cyl(1.43, 1.44, 0.07, 28), band[1], Vector3(0, band[0], 0))
	# the door faces the arena: carved red panel with a gold ram's-horn mark (қошқар мүйіз)
	add(root, rbox(Vector3(0.7, 0.95, 0.12), 0.04), red, Vector3(0, 0.48, 1.42))
	add(root, rbox(Vector3(0.84, 0.08, 0.14), 0.03), wood, Vector3(0, 0.98, 1.42))
	for side in [-1, 1]:
		add(root, rbox(Vector3(0.08, 1.0, 0.14), 0.03), wood, Vector3(side * 0.39, 0.5, 1.42))
		add(root, torus(0.07, 0.11), gold, Vector3(side * 0.1, 0.62, 1.49), Vector3.ONE, Vector3(PI / 2, 0, 0))
	add(root, box(Vector3(0.05, 0.3, 0.02)), gold, Vector3(0, 0.46, 1.49))
	return root


static func mouse_hole() -> Node3D:
	var root := Node3D.new()
	# a snow mound with a dark burrow entrance facing the arena
	add(root, sphere(1.0), mat(Color(0.86, 0.9, 1.0), 0.85), Vector3(0, -0.1, -0.55), Vector3(1.15, 0.7, 0.75))
	add(root, sphere(0.45), mat(Color(0.02, 0.015, 0.03), 1.0), Vector3(0, 0.18, 0.12), Vector3(1.0, 0.85, 0.35))
	add(root, cyl(0.7, 0.7, 0.04, 20), mat(Color(0.03, 0.02, 0.04), 1.0), Vector3(0, 0.02, 0), Vector3(1, 1, 0.65))
	add(root, torus(0.62, 0.82), mat(Color(0.45, 0.3, 0.22), 0.8), Vector3(0, 0.04, 0), Vector3(1, 0.5, 0.65))
	return root


# ---------- level props ----------

## How many different shapes of each procedural prop a level can show.
const PROP_VARIANTS := 4
static var _prop_parts := {}  # "kind|variant" -> Array of [ArrayMesh, Material]


## A piece of themed scenery. The procedural ones are costly to build (dozens of turned and
## rounded meshes), so each is built once per variant and merged to one mesh per material.
static func prop(kind: String, rng: RandomNumberGenerator) -> Node3D:
	if not ["lollipop", "orange", "lemon", "ginger", "candy", "castle"].has(kind):
		return Kit.tree(rng)
	var key := "%s|%d" % [kind, rng.randi() % PROP_VARIANTS]
	if not _prop_parts.has(key):
		var variant_rng := RandomNumberGenerator.new()
		variant_rng.seed = hash(key)
		_prop_parts[key] = _merged_parts(_build_prop(kind, variant_rng))
	var root := Node3D.new()
	for part in _prop_parts[key]:
		var mi := MeshInstance3D.new()
		mi.mesh = part[0]
		mi.material_override = part[1]
		root.add_child(mi)
	root.set_meta("instanced", true)  # copies share meshes: Stage draws them as MultiMeshes
	return root


static func _build_prop(kind: String, rng: RandomNumberGenerator) -> Node3D:
	match kind:
		"lollipop":
			return _lollipop(rng)
		"orange", "lemon":
			return _fruit_tree(kind == "orange", rng)
		"ginger":
			return _ginger_house(rng)
		"candy":
			return _candy(rng)
	return _tower(rng)


## One mesh per material out of everything under `src` (its own transform baked in);
## `src` is freed.
static func _merged_parts(src: Node3D) -> Array:
	var tools := {}
	_collect(src, src.transform, tools)
	src.free()
	var parts := []
	for m in tools:
		parts.append([(tools[m] as SurfaceTool).commit(), m])
	return parts


const SNOW_CAP := Color(0.96, 0.98, 1.0)
const ICING := Color(0.99, 0.98, 0.96)


static func _lollipop(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var colors := [Color(0.95, 0.25, 0.42), Color(0.35, 0.7, 0.98), Color(1.0, 0.78, 0.25), Color(0.6, 0.9, 0.45)]
	var c: Color = colors[rng.randi() % colors.size()]
	var h := rng.randf_range(1.3, 2.2)
	var white := mat(ICING, 0.3)
	add(root, cyl(0.05, 0.05, h, 8), white, Vector3(0, h / 2, 0))
	# a fat swirl disc: rings of colour and white, a snow cap on top
	var face := Vector3(PI / 2, 0, 0)
	add(root, lathe([Vector2(0, -0.08), Vector2(0.5, -0.08), Vector2(0.58, 0.0), Vector2(0.5, 0.08), Vector2(0, 0.08)], 28), mat(c, 0.2), Vector3(0, h + 0.4, 0), Vector3.ONE, face)
	for ring in [[0.36, 0.46], [0.12, 0.22]]:
		add(root, torus(ring[0], ring[1]), white, Vector3(0, h + 0.4, 0), Vector3(1, 2.4, 1), face)
	add(root, sphere(0.1), white, Vector3(0, h + 0.4, 0), Vector3(1, 1, 1.2))
	add(root, sphere(0.34), mat(SNOW_CAP, 0.85), Vector3(0, h + 0.93, 0), Vector3(1.2, 0.3, 0.5))
	add(root, sphere(0.36), mat(SNOW_CAP, 0.85), Vector3(0, 0, 0), Vector3(1.4, 0.35, 1.4))
	return root


static func _fruit_tree(orange: bool, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var fruit := Color(1.0, 0.5, 0.1) if orange else Color(1.0, 0.88, 0.2)
	var k := rng.randf_range(0.8, 1.2)
	var leaf := mat(Color(0.16, 0.5, 0.26), 0.75)
	var leaf2 := mat(Color(0.22, 0.6, 0.3), 0.75)
	var snow := mat(SNOW_CAP, 0.85)
	add(root, lathe([Vector2(0.2, 0.0), Vector2(0.13, 0.3), Vector2(0.11, 1.3), Vector2(0.16, 1.5)], 10), mat(Color(0.42, 0.27, 0.15), 0.85), Vector3.ZERO)
	# a crown of three leafy clumps, each with snow lying on top
	for clump in [[Vector3(0, 1.95, 0), 0.9], [Vector3(-0.55, 1.75, 0.25), 0.6], [Vector3(0.55, 1.8, -0.15), 0.65]]:
		var at: Vector3 = clump[0]
		var r: float = clump[1]
		add(root, sphere(1.0), leaf if r > 0.7 else leaf2, at, Vector3(r, r * 0.85, r))
		add(root, sphere(1.0), snow, at + Vector3(0, r * 0.5, 0), Vector3(r * 0.78, r * 0.4, r * 0.78))
	for i in 7:
		var a := TAU * i / 7.0 + rng.randf()
		var p := Vector3(sin(a) * 0.86, 1.7 + rng.randf_range(-0.3, 0.25), cos(a) * 0.86)
		add(root, sphere(0.19), mat(fruit, 0.3, 0.0, 0.2), p, Vector3(1, 0.92 if orange else 0.8, 1 if orange else 1.25))
	root.scale = Vector3.ONE * k
	return root


static func _ginger_house(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var w := rng.randf_range(1.7, 2.4)
	var ginger := mat(Color(0.66, 0.38, 0.17), 0.7)
	var dark := mat(Color(0.45, 0.24, 0.1), 0.7)
	var icing := mat(ICING, 0.4)
	var lit := mat(Color(1.0, 0.82, 0.45), 0.4, 0.0, 2.4)
	var sweets := [Color(0.95, 0.2, 0.3), Color(0.3, 0.75, 0.4), Color(0.3, 0.5, 0.95), Color(1.0, 0.75, 0.2)]
	add(root, rbox(Vector3(w, 1.5, 1.6), 0.08), ginger, Vector3(0, 0.75, 0))
	# the roof: gingerbread slabs under a thick layer of icing, drips along the eaves
	add(root, prism(Vector3(w + 0.3, 1.0, 1.9)), dark, Vector3(0, 1.98, 0))
	add(root, prism(Vector3(w + 0.5, 1.0, 1.7)), icing, Vector3(0, 2.1, 0))
	for i in 7:
		var x := lerpf(-w * 0.5 - 0.1, w * 0.5 + 0.1, i / 6.0)
		add(root, sphere(0.13), icing, Vector3(x, 1.5 + 0.03 * (i % 2), 0.9), Vector3(1, 1.0 + 0.5 * (i % 2), 0.8))
		add(root, sphere(0.085), mat(sweets[i % 4], 0.25, 0.0, 0.2), Vector3(x, 1.72, 0.84))
	add(root, rbox(Vector3(0.3, 0.6, 0.3), 0.04, 2), ginger, Vector3(w * 0.26, 2.35, -0.3))
	add(root, sphere(0.24), icing, Vector3(w * 0.26, 2.68, -0.3), Vector3(1, 0.5, 1))
	# door and windows, piped round with icing
	add(root, rbox(Vector3(0.56, 0.9, 0.06), 0.05, 2), icing, Vector3(0, 0.45, 0.8))
	add(root, rbox(Vector3(0.44, 0.8, 0.08), 0.05, 2), mat(Color(0.5, 0.12, 0.14), 0.5), Vector3(0, 0.42, 0.81))
	add(root, sphere(0.04), mat(Color(1.0, 0.8, 0.3), 0.2, 0.8), Vector3(0.14, 0.42, 0.86))
	for sx in [-1, 1]:
		add(root, rbox(Vector3(0.48, 0.48, 0.06), 0.05, 2), icing, Vector3(sx * w * 0.3, 0.98, 0.8))
		add(root, rbox(Vector3(0.36, 0.36, 0.08), 0.04, 2), lit, Vector3(sx * w * 0.3, 0.98, 0.805))
		add(root, box(Vector3(0.36, 0.035, 0.1)), icing, Vector3(sx * w * 0.3, 0.98, 0.805))
		add(root, box(Vector3(0.035, 0.36, 0.1)), icing, Vector3(sx * w * 0.3, 0.98, 0.805))
		add(root, sphere(0.16), mat(sweets[int(sx + 1)], 0.3), Vector3(sx * (w * 0.5 + 0.12), 0.12, 0.7), Vector3(1, 0.9, 1))
	add(root, sphere(0.5), mat(SNOW_CAP, 0.85), Vector3(0, 0.0, 0.3), Vector3(w * 1.3, 0.22, 2.4))
	return root


static func _candy(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var colors := [Color(0.85, 0.35, 0.85), Color(0.95, 0.3, 0.4), Color(0.35, 0.75, 0.95), Color(1.0, 0.75, 0.3)]
	var m := mat(colors[rng.randi() % colors.size()], 0.18)
	var white := mat(ICING, 0.25)
	var lie := Vector3(0, 0, PI / 2)
	# a wrapped sweet lying in the snow: a plump striped middle, twisted paper ends
	add(root, lathe([Vector2(0, -0.62), Vector2(0.3, -0.6), Vector2(0.46, -0.3), Vector2(0.48, 0.0), Vector2(0.46, 0.3), Vector2(0.3, 0.6), Vector2(0, 0.62)], 20), m, Vector3(0, 0.48, 0), Vector3.ONE, lie)
	for x in [-0.28, 0.0, 0.28]:
		add(root, torus(0.4, 0.5), white, Vector3(x, 0.48, 0), Vector3(1.0, 1.2, 1.0), lie)
	for sx in [-1, 1]:
		add(root, lathe([Vector2(0.08, 0.0), Vector2(0.2, 0.2), Vector2(0.44, 0.5), Vector2(0.4, 0.52), Vector2(0, 0.3)], 12), m, Vector3(sx * 0.58, 0.48, 0), Vector3.ONE, Vector3(0, 0, -sx * PI / 2))
	add(root, sphere(0.45), mat(SNOW_CAP, 0.85), Vector3(0, 0.95, 0), Vector3(1.2, 0.25, 0.9))
	root.rotation.y = rng.randf_range(-0.6, 0.6)
	return root


static func _tower(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var h := rng.randf_range(2.6, 4.0)
	var marzipan := mat(Color(0.97, 0.87, 0.72), 0.65)
	var trim := mat(ICING, 0.4)
	var roof := mat([Color(0.9, 0.3, 0.45), Color(0.55, 0.3, 0.75), Color(0.25, 0.55, 0.8)][rng.randi() % 3], 0.3)
	var lit := mat(Color(1.0, 0.8, 0.45), 0.4, 0.0, 2.4)
	# a turned marzipan tower: flared foot, a waist band of icing, a jutting parapet
	add(root, lathe([Vector2(1.0, 0.0), Vector2(0.82, 0.35), Vector2(0.76, h * 0.55), Vector2(0.78, h - 0.25), Vector2(0.95, h), Vector2(0.95, h), Vector2(0.95, h + 0.12), Vector2(0, h + 0.12)], 20), marzipan, Vector3.ZERO)
	add(root, torus(0.74, 0.86), trim, Vector3(0, h * 0.55, 0), Vector3(1, 0.7, 1))
	add(root, torus(0.9, 1.0), trim, Vector3(0, h, 0), Vector3(1, 0.7, 1))
	for i in 8:
		var a := TAU * i / 8.0
		add(root, rbox(Vector3(0.3, 0.34, 0.26), 0.05, 2), marzipan, Vector3(sin(a) * 0.82, h + 0.27, cos(a) * 0.82), Vector3.ONE, Vector3(0, a, 0))
	add(root, lathe([Vector2(0.86, 0.0), Vector2(0.9, 0.06), Vector2(0.5, 0.75), Vector2(0.16, 1.5), Vector2(0, 1.75)], 20), roof, Vector3(0, h + 0.3, 0))
	add(root, sphere(0.13), gold(), Vector3(0, h + 2.08, 0))
	add(root, cyl(0.02, 0.02, 0.6, 6), gold(), Vector3(0, h + 2.4, 0))
	add(root, prism(Vector3(0.3, 0.42, 0.03)), roof, Vector3(0.22, h + 2.52, 0), Vector3.ONE, Vector3(0, 0, -PI / 2))
	for y in [h * 0.35, h * 0.75]:
		add(root, rbox(Vector3(0.36, 0.56, 0.12), 0.12, 2), trim, Vector3(0, y, 0.74))
		add(root, rbox(Vector3(0.26, 0.46, 0.14), 0.1, 2), lit, Vector3(0, y, 0.75))
	add(root, sphere(0.6), mat(SNOW_CAP, 0.85), Vector3(0, 0.0, 0), Vector3(2.0, 0.3, 2.0))
	return root
