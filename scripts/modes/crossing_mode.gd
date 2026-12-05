class_name CrossingMode
extends Mode
## Orange Brook: three streams lie between the Nutcracker and the crown on the far bank.
## A snowball that lands in the water freezes a floe; the current carries floes (and him,
## if he stands on one) downstream, and they thaw after a few seconds. Freeze a path and
## hop across. Mice on the banks chase him - and drown if they follow him into the water.

const RIVERS := [Vector2i(32, 5), Vector2i(21, 6), Vector2i(10, 6)]  # (first row, rows) in cells
const FLOW := [1.6, -2.2, 2.8]  # cells per second; each stream runs its own way, faster upstream
const START := Vector2(640, 650)
const GOAL_Y := 140.0
const FLOE_R := 40.0
const THAW := 0.085  # ice per second: a floe holds for about 6 s
const TIME_LIMIT := 75.0
const MICE_PER_BANK := 2

var _left := TIME_LIMIT
var _checkpoint := START
var _spawn_t := 3.0
var _over := false
var _bot_wait := 0.0
var _gathering := false
var _gather_dir := 1.0
var _flow_acc := [0.0, 0.0, 0.0]


func prepare_field(field: SnowField) -> void:
	field.freeze_water = false
	field.thaw_rate = THAW
	for r in RIVERS:
		field.paint(Rect2i(0, r.x, field.cols, r.y), 0.0, 1.0, 0.0, true)
		# a strip of bare shore along each bank, so the water reads at a glance
		field.paint(Rect2i(0, r.x - 1, field.cols, 1), 0.0, 0.0, 0.0)
		field.paint(Rect2i(0, r.x + r.y, field.cols, 1), 0.0, 0.0, 0.0)


func setup_player(p: Player) -> void:
	p.position = START
	p.can_roll = false


func intro_hint() -> String:
	return "hint_crossing"


func start() -> void:
	level.hud.show_banner(Loc.t("crossing_go"))
	# the crown waits on the far bank from the start: it is the goal
	var c := Crown.new()
	c.level = level
	c.position = Vector2(640, 110)
	c.picked.connect(level._on_crown_picked)
	level.add_entity(c)
	level.crown_node = c


func on_snowball_landed(pos: Vector2, hit: bool) -> void:
	var f: SnowField = level.field
	var k := _river_at(pos.y)
	if not hit and k >= 0:
		# a snowball in a stream freezes a raft right across it, bank to bank
		var r: Vector2i = RIVERS[k]
		for row in range(r.x, r.x + r.y):
			f.freeze(Vector2(pos.x, (row + 0.5) * SnowField.CELL), FLOE_R * 0.6)
		for i in 3:
			Fx.burst(level.fx_layer, Vector2(pos.x, (r.x + r.y * (i + 0.5) / 3.0) * SnowField.CELL), Color(0.75, 0.9, 1.0), 8, 120.0, 0.2)
		Sfx.play("build", 0.15, -3.0)
		level.hint_once("hint_crossing_thaw")
	else:
		super.on_snowball_landed(pos, hit)


func tick(delta: float) -> void:
	if _over:
		return
	_left -= delta
	var p: Player = level.player
	# the bank the Nutcracker last stood on is where he climbs out of the water
	if _river_at(p.position.y) == -1:
		_checkpoint = p.position
	_flow(delta)
	drown_check(_checkpoint)
	_spawn_t -= delta
	if _spawn_t <= 0.0:
		_spawn_t = 4.0
		_spawn_bank_mouse()
	level.hud.set_objective("clock", fmt_time(_left))
	if _left <= 0.0:
		_over = true
		level.hud.show_banner(Loc.t("time_up"))
		level.finish(false)


## Which stream (index into RIVERS) a logic y lies in, or -1 on a bank.
func _river_at(y: float) -> int:
	for k in RIVERS.size():
		var r: Vector2i = RIVERS[k]
		if y >= r.x * SnowField.CELL - 4.0 and y < (r.x + r.y) * SnowField.CELL + 4.0:
			return k
	return -1


## The current: ice in each stream slides along it a cell at a time, and whoever stands
## on a floe rides along (smoothly, at the stream's speed).
func _flow(delta: float) -> void:
	var f: SnowField = level.field
	var p: Player = level.player
	for k in RIVERS.size():
		var r: Vector2i = RIVERS[k]
		var y0 := r.x * SnowField.CELL
		var y1 := (r.x + r.y) * SnowField.CELL
		if p.position.y >= y0 and p.position.y < y1 and f.is_ice(p.position):
			p.position.x += FLOW[k] * SnowField.CELL * delta
		_flow_acc[k] += absf(FLOW[k]) * delta
		while _flow_acc[k] >= 1.0:
			_flow_acc[k] -= 1.0
			f.shift_rows(r.x, r.y, 1 if FLOW[k] > 0.0 else -1)


## A mouse on one of the middle banks (the two between the streams), at most a couple each.
func _spawn_bank_mouse() -> void:
	var bank := randi() % 2
	var y: float = (RIVERS[bank + 1].x + RIVERS[bank + 1].y + RIVERS[bank].x) * SnowField.CELL / 2.0
	var count := 0
	for m in level.mice:
		if is_instance_valid(m) and absf(m.position.y - y) < 60.0:
			count += 1
	if count >= MICE_PER_BANK:
		return
	level.spawn_mouse(Vector2([80.0, 1200.0][randi() % 2], y))


## Mice only come after him when he is on their bank; otherwise they patrol it.
func mouse_target(m: Mouse) -> Vector2:
	var p: Vector2 = level.player.position
	if absf(p.y - m.position.y) < 90.0:
		return p
	return Vector2(p.x, m.position.y)


func score(win: bool) -> int:
	return level.kills * 20 + (int(_left) * 4 + level.player.hp * 40 + 150 if win else 0)


# ---------- autoplay: freeze the water straight ahead, then step onto the floe ----------

func bot_think(p: Player, delta: float) -> bool:
	p._bot_roll = false
	p._bot_fire = false
	var f: SnowField = level.field
	var threat: Mouse = null
	for m in level.mice:
		# only a mouse on his own bank is a threat; the stream keeps the others away
		if is_instance_valid(m) and p.position.distance_to(m.position) < 170.0 and absf(m.position.y - p.position.y) < 50.0:
			threat = m
	if threat:
		p._bot_aim = threat.position
		p._bot_fire = true
		# back off along the bank, never into the stream
		p._bot_move = Vector2(signf(p.position.x - threat.position.x), 0.0)
		_keep_dry(p)
		return true
	var drift := Vector2(clampf((640.0 - p.position.x) * 0.004, -0.3, 0.3), 0)
	_bot_wait -= delta
	# out of snow on a bank: scoop some up walking along it, then carry on
	if _river_at(p.position.y) == -1 and (p.snow < Player.SNOWBALL_COST * 2.0 or (_gathering and p.snow < 20.0)):
		_gathering = true
		if p.position.x < 120.0 or p.position.x > 1160.0:
			_gather_dir = -signf(p.position.x - 640.0)
		p._bot_move = Vector2(_gather_dir, 0.15).normalized()
		_keep_dry(p)
		return true
	_gathering = false
	# the first open water straight ahead, if any within reach
	var water_y := -1.0
	for step in range(1, 7):
		var y := p.position.y - step * 16.0
		if f.is_water(Vector2(p.position.x, y)):
			water_y = y
			break
	if water_y > 0.0 and p.position.y - water_y < 40.0:
		# right at the edge: freeze it (aim upstream, the current brings the floe in)
		var k := _river_at(water_y)
		var lead: float = -FLOW[k] * SnowField.CELL * 0.25 if k >= 0 else 0.0
		p._bot_aim = Vector2(p.position.x + lead, water_y - 10.0)
		p._bot_fire = _bot_wait <= 0.0 and p.snow >= Player.SNOWBALL_COST
		if p._bot_fire:
			_bot_wait = 0.3
		p._bot_move = drift
		return true
	p._bot_move = (Vector2(0, -1) + drift).normalized()
	_keep_dry(p)
	return true


## Never step where the next stride would be open water.
func _keep_dry(p: Player) -> void:
	if level.field.is_water(p.position + p._bot_move * 22.0):
		p._bot_move = Vector2(p._bot_move.x, 0.0) if not level.field.is_water(p.position + Vector2(p._bot_move.x, 0) * 22.0) else Vector2.ZERO
