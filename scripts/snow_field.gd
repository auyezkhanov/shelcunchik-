class_name SnowField
extends Sprite2D
## Grid of snow depth / water / ice. Rendered through a shader from a tiny data texture.

const CELL := 16.0
const UPDATE_HZ := 15.0
const FREEZE_RATE := 0.35  # water -> ice per second

const SHADER_CODE := """
shader_type canvas_item;
uniform vec3 ground : source_color = vec3(0.86, 0.55, 0.63);
uniform vec3 ground2 : source_color = vec3(0.96, 0.82, 0.86);
uniform vec2 cells = vec2(80.0, 45.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec4 d = texture(TEXTURE, UV);
	vec2 p = UV * cells;
	float n = noise(p * 1.3) * 0.6 + noise(p * 4.1) * 0.4;
	float stripe = step(0.5, fract((p.x + p.y) * 0.12));
	vec3 g = mix(ground, ground2, stripe * 0.35) * (0.9 + n * 0.15);
	float snow = smoothstep(0.22, 0.42, d.r + (n - 0.5) * 0.25);
	vec2 px = 1.0 / cells;
	float dy = texture(TEXTURE, UV + vec2(0.0, px.y)).r - texture(TEXTURE, UV - vec2(0.0, px.y)).r;
	float dx = texture(TEXTURE, UV + vec2(px.x, 0.0)).r - texture(TEXTURE, UV - vec2(px.x, 0.0)).r;
	float shade = clamp(1.0 + dy * 0.45 - dx * 0.15, 0.78, 1.08);
	vec3 snowc = mix(vec3(0.80, 0.86, 1.0), vec3(0.97, 0.98, 1.0), smoothstep(0.3, 1.0, d.r)) * shade;
	vec2 cellp = floor(p * 5.0);
	float sp = step(0.988, hash(cellp)) * (0.5 + 0.5 * sin(TIME * 2.5 + hash(cellp) * 50.0));
	snowc += sp * 0.45 * snow;
	// drifts cast a soft shadow onto the ground below them (light from the top)
	float above = texture(TEXTURE, UV - vec2(0.0, px.y * 0.9)).r;
	g *= 1.0 - 0.38 * smoothstep(0.25, 0.55, above) * (1.0 - snow);
	// cold blue rim where a drift ends, so snow reads as a raised layer
	float rim = snow * (1.0 - smoothstep(0.42, 0.62, d.r + (n - 0.5) * 0.25));
	snowc = mix(snowc, vec3(0.62, 0.72, 0.95), rim * 0.55);
	vec3 col = mix(g, snowc, snow);
	float water = smoothstep(0.15, 0.45, d.g);
	col = mix(col, vec3(0.32, 0.45, 0.72) + 0.06 * sin(TIME * 2.0 + p.x), water * 0.85);
	float ice = smoothstep(0.15, 0.45, d.b);
	vec3 icec = vec3(0.68, 0.86, 1.0) + 0.18 * step(0.82, fract((p.x * 0.6 - p.y) * 0.35));
	col = mix(col, icec, ice * 0.9);
	COLOR = vec4(col, 1.0);
}
"""

var cols: int
var rows: int
var depth := PackedFloat32Array()
var water := PackedFloat32Array()
var ice := PackedFloat32Array()
var regen_rate := 0.0  # depth per second on bare ground (snowfall)
## Meltwater refreezes into ice (on by default). Rivers keep flowing: switch it off.
var freeze_water := true
## River cells: ice made here by snowballs thaws back into water at this rate per second.
var river := PackedByteArray()
var thaw_rate := 0.0

var _img: Image
var _tex: ImageTexture
var _bytes := PackedByteArray()
var _accum := 0.0
var _dirty := true


func setup(size: Vector2, ground: Color, ground2: Color, coverage: float, seed_value: int) -> void:
	cols = int(ceil(size.x / CELL))
	rows = int(ceil(size.y / CELL))
	var n := cols * rows
	depth.resize(n)
	water.resize(n)
	ice.resize(n)
	_bytes.resize(n * 3)
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.09
	for y in rows:
		for x in cols:
			var v := noise.get_noise_2d(x, y) * 0.5 + 0.5
			var i := y * cols + x
			depth[i] = clampf((v - (1.0 - coverage)) * 3.0, 0.0, 1.0)
			water[i] = 0.0
			ice[i] = 0.0
	_img = Image.create(cols, rows, false, Image.FORMAT_RGB8)
	_tex = ImageTexture.create_from_image(_img)
	texture = _tex
	centered = false
	scale = Vector2(CELL, CELL)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var sh := Shader.new()
	sh.code = SHADER_CODE
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("ground", ground)
	mat.set_shader_parameter("ground2", ground2)
	mat.set_shader_parameter("cells", Vector2(cols, rows))
	material = mat
	_push()


func _process(delta: float) -> void:
	_accum += delta
	var step := 1.0 / UPDATE_HZ
	if _accum < step:
		return
	_simulate(_accum)
	_accum = 0.0
	if _dirty:
		_push()


func _simulate(dt: float) -> void:
	for i in depth.size():
		if thaw_rate > 0.0 and river.size() > 0 and river[i] == 1:
			if ice[i] > 0.0:
				ice[i] = maxf(0.0, ice[i] - thaw_rate * dt)
				water[i] = 1.0 - ice[i]
				_dirty = true
			continue
		if water[i] > 0.0 and freeze_water:
			var f := minf(water[i], FREEZE_RATE * dt)
			water[i] -= f
			ice[i] = minf(1.0, ice[i] + f)
			_dirty = true
		elif regen_rate > 0.0 and ice[i] < 0.1 and depth[i] < 1.0:
			depth[i] = minf(1.0, depth[i] + regen_rate * dt)
			_dirty = true


func _push() -> void:
	for i in depth.size():
		_bytes[i * 3] = int(depth[i] * 255.0)
		_bytes[i * 3 + 1] = int(water[i] * 255.0)
		_bytes[i * 3 + 2] = int(ice[i] * 255.0)
	_img.set_data(cols, rows, false, Image.FORMAT_RGB8, _bytes)
	_tex.update(_img)
	_dirty = false


func _cells_in(pos: Vector2, radius: float) -> Array[int]:
	var out: Array[int] = []
	var cx := int(pos.x / CELL)
	var cy := int(pos.y / CELL)
	var r := int(ceil(radius / CELL))
	for y in range(cy - r, cy + r + 1):
		if y < 0 or y >= rows:
			continue
		for x in range(cx - r, cx + r + 1):
			if x < 0 or x >= cols:
				continue
			var c := Vector2((x + 0.5) * CELL, (y + 0.5) * CELL)
			if c.distance_to(pos) <= radius:
				out.append(y * cols + x)
	return out


## Removes up to `want` units of snow around `pos`. Returns the amount taken.
func take(pos: Vector2, radius: float, want: float) -> float:
	var got := 0.0
	for i in _cells_in(pos, radius):
		if got >= want:
			break
		var t := minf(depth[i], want - got)
		if t > 0.0:
			depth[i] -= t
			got += t
	if got > 0.0:
		_dirty = true
	return got


func add(pos: Vector2, radius: float, amount: float) -> void:
	for i in _cells_in(pos, radius):
		if ice[i] < 0.5:
			depth[i] = minf(1.0, depth[i] + amount)
	_dirty = true


## Heat: snow -> water, ice -> water. Water later refreezes into ice.
func melt(pos: Vector2, radius: float, amount: float) -> void:
	for i in _cells_in(pos, radius):
		var m := minf(depth[i], amount)
		depth[i] -= m
		var mi := minf(ice[i], amount)
		ice[i] -= mi
		water[i] = minf(1.0, water[i] + m + mi + amount * 0.3)
	_dirty = true


func snow_at(pos: Vector2) -> float:
	var x := int(pos.x / CELL)
	var y := int(pos.y / CELL)
	if x < 0 or y < 0 or x >= cols or y >= rows:
		return 0.0
	return depth[y * cols + x]


func is_water(pos: Vector2) -> bool:
	var x := int(pos.x / CELL)
	var y := int(pos.y / CELL)
	if x < 0 or y < 0 or x >= cols or y >= rows:
		return false
	var i := y * cols + x
	return water[i] > 0.5 and ice[i] < 0.5


## Snow thrown on water freezes it into a floe (river cells thaw back later).
func freeze(pos: Vector2, radius: float) -> void:
	for i in _cells_in(pos, radius):
		if water[i] > 0.0 or ice[i] > 0.0:
			ice[i] = 1.0
			water[i] = 0.0
	_dirty = true


## Paints a cell rectangle (in cells) with a fixed state, for mini-game layouts.
func paint(cell_rect: Rect2i, snow: float, wet: float, frozen: float, is_river: bool = false) -> void:
	if river.size() != depth.size():
		river.resize(depth.size())
	for y in range(maxi(0, cell_rect.position.y), mini(rows, cell_rect.end.y)):
		for x in range(maxi(0, cell_rect.position.x), mini(cols, cell_rect.end.x)):
			var i := y * cols + x
			depth[i] = snow
			water[i] = wet
			ice[i] = frozen
			river[i] = 1 if is_river else 0
	_dirty = true


## Paints a disc of cells (centre and radius in logic px).
func paint_disc(pos: Vector2, radius: float, snow: float, wet: float, frozen: float, is_river: bool = false) -> void:
	if river.size() != depth.size():
		river.resize(depth.size())
	for i in _cells_in(pos, radius):
		depth[i] = snow
		water[i] = wet
		ice[i] = frozen
		river[i] = 1 if is_river else 0
	_dirty = true


## Slides ice along rows [first, first+count) by one cell (+1 right, -1 left): a river
## carrying its floes. Water fills in behind; ice leaving the field is gone.
func shift_rows(first: int, count: int, dir: int) -> void:
	for y in range(first, mini(rows, first + count)):
		var row := y * cols
		if dir > 0:
			for x in range(cols - 1, 0, -1):
				ice[row + x] = ice[row + x - 1]
			ice[row] = 0.0
		else:
			for x in range(0, cols - 1):
				ice[row + x] = ice[row + x + 1]
			ice[row + cols - 1] = 0.0
		for x in cols:
			water[row + x] = 1.0 - ice[row + x]
	_dirty = true


## Moves the whole field one row toward the bottom (the sled run) and fills the new top
## row with `fill.call(x)` -> snow depth.
func scroll_down(fill: Callable) -> void:
	var row := PackedFloat32Array()
	row.resize(cols)
	for x in cols:
		row[x] = fill.call(x)
	var zeros := PackedFloat32Array()
	zeros.resize(cols)
	var n := cols * rows
	depth = row + depth.slice(0, n - cols)
	water = zeros + water.slice(0, n - cols)
	ice = zeros + ice.slice(0, n - cols)
	_dirty = true


func is_ice(pos: Vector2) -> bool:
	var x := int(pos.x / CELL)
	var y := int(pos.y / CELL)
	if x < 0 or y < 0 or x >= cols or y >= rows:
		return false
	return ice[y * cols + x] > 0.5
