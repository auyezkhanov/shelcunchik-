class_name BowlingMode
extends Mode
## Christmas Forest: snow bowling. Roll a snowball on the snowy lane (it grows as it picks
## up snow), then let it go at a rack of ten mouse pins. Three frames, two balls each;
## knock down enough pins to win the crown. A falling pin can topple its neighbours.

const FOUL_LINE := 440.0  # the Nutcracker stays below this
const FRAMES := 3
const BALLS_PER_FRAME := 2
const TARGET := 18
const PIN_GAP := 46.0
const ROW_GAP := 42.0
const APEX_Y := 300.0
const TOPPLE_RANGE := 54.0
const TOPPLE_CHANCE := 0.55
const NEXT_FRAME_DELAY := 1.3

var _frame := 0
var _balls_in_frame := 0
var _down := 0
var _down_in_frame := 0
var _strikes := 0
var _pins: Array = []
var _rack_x := 640.0
var _balls_live := 0
var _waiting := 0.0
var _over := false
var _bot_phase := 0
var _bot_t := 0.0


func prepare_field(field: SnowField) -> void:
	var lane_top := int(FOUL_LINE / SnowField.CELL)
	field.paint(Rect2i(0, lane_top, field.cols, field.rows - lane_top), 0.95, 0.0, 0.0)
	field.paint(Rect2i(0, 0, field.cols, lane_top), 0.0, 0.0, 0.0)
	field.regen_rate = 0.03  # the lane fills back in between frames


func setup_player(p: Player) -> void:
	p.can_throw = false
	p.can_build = false
	p.position = Vector2(640, 600)
	level.player_bounds = Rect2(level.arena.position.x, FOUL_LINE, level.arena.size.x, level.arena.end.y - FOUL_LINE)


func intro_hint() -> String:
	return "hint_bowling"


func start() -> void:
	_rack()


func _rack() -> void:
	_rack_x = randf_range(430.0, 850.0) if _frame > 0 else 640.0
	_pins.clear()
	_balls_in_frame = 0
	_down_in_frame = 0
	for row in 4:
		for i in row + 1:
			var at := Vector2(_rack_x + (i - row / 2.0) * PIN_GAP, APEX_Y - row * ROW_GAP)
			var m: Mouse = level.spawn_mouse(at)
			m.passive = true
			m.hp = 1.0
			m.max_hp = 1.0
			_pins.append(m)
	level.hud.show_banner(Loc.t("bowling_frame") % [_frame + 1, FRAMES])
	Sfx.play("wave", 0.0, -4.0)


## Level.spawn_big_ball reports every ball the Nutcracker starts rolling.
func on_big_ball(b: BigBall) -> void:
	b.friction = 120.0  # bowling balls roll far
	_balls_live += 1
	b.tree_exited.connect(_on_ball_done)


func _on_ball_done() -> void:
	_balls_live -= 1
	_balls_in_frame += 1
	if _pins_standing() == 0 or _balls_in_frame >= BALLS_PER_FRAME:
		_waiting = NEXT_FRAME_DELAY


func on_mouse_defeated(m: Mouse) -> void:
	if not _pins.has(m):
		return
	_pins.erase(m)
	if _down == 0:
		level.say_once("egg_asyk")
	_down += 1
	_down_in_frame += 1
	# dominoes: a falling pin may knock over the ones next to it
	var fell_at := m.position
	for other in _pins.duplicate():
		if is_instance_valid(other) and other.position.distance_to(fell_at) < TOPPLE_RANGE and randf() < TOPPLE_CHANCE:
			_topple_later(other, fell_at)
	if _pins_standing() == 0 and not _over:
		if _balls_in_frame == 0:
			_strikes += 1
			level.hud.show_banner(Loc.t("bowling_strike"))
		else:
			level.hud.show_banner(Loc.t("bowling_spare"))
		level.shake(6.0)


func _topple_later(pin: Mouse, from: Vector2) -> void:
	await get_tree().create_timer(0.09).timeout
	if is_instance_valid(pin) and _pins.has(pin):
		pin.hit(1.0, (pin.position - from).normalized())


func _pins_standing() -> int:
	var n := 0
	for m in _pins:
		if is_instance_valid(m):
			n += 1
	return n


func tick(delta: float) -> void:
	level.hud.set_objective("mouse", "%d / %d  ·  %s" % [_down, TARGET,
			Loc.t("bowling_ball") % [mini(_frame * BALLS_PER_FRAME + _balls_in_frame + 1, FRAMES * BALLS_PER_FRAME), FRAMES * BALLS_PER_FRAME]])
	if _over or _waiting <= 0.0:
		return
	_waiting -= delta
	if _waiting > 0.0:
		return
	# clear what is left of the rack, then the next frame (or the verdict)
	for m in _pins.duplicate():
		if is_instance_valid(m):
			level.mice.erase(m)
			Fx.burst(level.fx_layer, m.position, Color(0.85, 0.85, 0.95), 8, 120.0, 0.4)
			m.queue_free()
	_pins.clear()
	level.log_bot("frame %d: %d down this frame, %d total" % [_frame + 1, _down_in_frame, _down])
	_frame += 1
	if _frame < FRAMES:
		_rack()
		return
	_over = true
	if _down >= TARGET:
		level.hud.show_banner(Loc.t("bowling_won") % _down)
		level.drop_crown(level.player.position + Vector2(0, -60))
	else:
		level.hud.show_banner(Loc.t("bowling_lost") % [_down, TARGET])
		level.finish(false)


func score(win: bool) -> int:
	return _down * 30 + _strikes * 100 + (200 if win else 0)


# ---------- autoplay: roll up the lane toward the rack, then let go at the apex ----------

func bot_think(p: Player, delta: float) -> bool:
	p._bot_fire = false
	if level.crown_node != null and is_instance_valid(level.crown_node):
		p._bot_move = (level.crown_node.position - p.position).normalized()
		p._bot_roll = false
		return true
	_bot_t -= delta
	match _bot_phase:
		0:  # walk back to the bottom of the lane, under the rack
			p._bot_roll = false
			var start := Vector2(_rack_x + randf_range(-20, 20), 650)
			p._bot_move = (start - p.position).normalized()
			if p.position.distance_to(start) < 30.0 and _balls_live == 0 and _waiting <= 0.0 and not _over:
				_bot_phase = 1
				_bot_t = 1.7
		1:  # roll the ball up the lane
			p._bot_roll = true
			p._bot_move = Vector2(( _rack_x - p.position.x) * 0.01, -1).normalized()
			p._bot_aim = Vector2(_rack_x, APEX_Y - ROW_GAP * 1.5)
			if _bot_t <= 0.0 or p.position.y < FOUL_LINE + 30.0:
				_bot_phase = 2
		2:  # release
			p._bot_roll = false
			p._bot_move = Vector2.ZERO
			_bot_phase = 0
	return true
