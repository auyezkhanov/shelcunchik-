extends Node
## Headless unit + integration tests. A scene, not a -s script, so the autoloads exist.
## Run: godot --headless --path . res://tests/test_runner.tscn
## Exit code is the number of failed tests (0 = all passed).
## Every test returns true at its end: a test that crashes midway returns null and fails.

var _failed := 0
var _passed := 0
var _current := ""


func _ready() -> void:
	Game.persist = false
	for m in get_script().get_script_method_list():
		var name: String = m["name"]
		if not name.begins_with("test_"):
			continue
		_current = name
		var before := _failed
		var finished = await call(name)
		check(finished == true, "test ran to the end (no script error)")
		if _failed == before:
			_passed += 1
			print("  ok   ", name)
	print("")
	print("%d passed, %d failed" % [_passed, _failed])
	get_tree().quit(_failed)


func check(cond: bool, what: String) -> void:
	if not cond:
		_failed += 1
		printerr("  FAIL %s: %s" % [_current, what])


func near(a: float, b: float, eps: float = 0.001) -> bool:
	return absf(a - b) <= eps


# ---------- data ----------

func test_levels_are_complete_and_get_harder() -> bool:
	check(Levels.DATA.size() == 7, "seven levels, one per crown")
	var modes := {}
	var prev_king := 0.0
	for i in Levels.DATA.size():
		var cfg: Dictionary = Levels.get_level(i + 1)
		for key in ["mode", "ground", "ground2", "tint", "coverage", "regen", "waves", "mouse_hp", "mouse_speed", "king_hp", "prop"]:
			check(cfg.has(key), "level %d has %s" % [i + 1, key])
		modes[cfg["mode"]] = true
		for w in cfg["waves"]:
			check(int(w) > 0, "level %d: waves are positive" % (i + 1))
		if cfg["mode"] == "battle":
			check(cfg["king_hp"] >= prev_king, "level %d: the King is not weaker than before" % (i + 1))
			prev_king = cfg["king_hp"]
			check(not cfg["waves"].is_empty() or cfg.get("summon", 0.0) > 0.0, "level %d: a boss with no waves calls for help" % (i + 1))
	check(modes.size() == 6, "six different mini-games (the battle opens and closes)")
	check(Levels.get_level(7)["waves"].is_empty(), "the finale is the boss fight")
	check(Levels.get_level(99) == Levels.DATA[6], "out-of-range level clamps to the last")
	return true


func test_every_string_has_all_languages() -> bool:
	for key in Loc.S:
		var entry: Dictionary = Loc.S[key]
		for lang in Loc.LANGS:
			check(str(entry.get(lang, "")).strip_edges() != "", "%s has %s" % [key, lang])
		# format placeholders must match, or Loc.t("wave") % n crashes in one language
		var ru := str(entry.get("ru", "")).count("%d")
		for lang in Loc.LANGS:
			check(str(entry.get(lang, "")).count("%d") == ru, "%s: %%d count matches in %s" % [key, lang])
	return true


func test_touch_mode_picks_touch_strings() -> bool:
	var was: bool = Game.touch_mode
	Game.lang = "ru"
	Game.touch_mode = false
	check(Loc.t("hint_move").contains("WASD"), "keyboard hint on desktop")
	Game.touch_mode = true
	check(not Loc.t("hint_move").contains("WASD"), "touch hint on a touchscreen")
	check(Loc.t("wave") == Loc.S["wave"]["ru"], "keys without a touch variant are unchanged")
	Game.touch_mode = was
	return true


# ---------- progress ----------

func test_records_only_go_up() -> bool:
	var saved_best: Dictionary = Game.best.duplicate()
	var saved_unlocked: int = Game.unlocked
	Game.best = {}
	Game.unlocked = 1
	check(Game.complete_level(1, 500) == true, "first win is a record")
	check(Game.complete_level(1, 300) == false, "lower score is not a record")
	check(Game.best_for(1) == 500, "best keeps the higher score")
	check(Game.complete_level(1, 650) == true, "higher score is a record")
	check(Game.best_for(1) == 650, "best updated")
	check(Game.unlocked == 2, "winning level 1 unlocks level 2")
	Game.complete_level(7, 10)
	check(Game.unlocked == 7, "unlocks never go past the last level")
	check(Game.total_best() == 660, "total sums the per-level bests")
	Game.best = saved_best
	Game.unlocked = saved_unlocked
	return true


# ---------- snow ----------

func _field() -> SnowField:
	var f := SnowField.new()
	f.setup(Vector2(320, 320), Color.BROWN, Color.BROWN, 1.0, 7)
	return f


func test_snow_take_and_add() -> bool:
	var f := _field()
	var p := Vector2(160, 160)
	f.add(p, 40.0, 1.0)
	check(near(f.snow_at(p), 1.0), "add fills a cell up to 1")
	var got := f.take(p, 30.0, 0.5)
	check(near(got, 0.5), "take returns exactly what was asked when enough snow")
	f.add(p, 40.0, 5.0)
	check(f.snow_at(p) <= 1.0, "depth never exceeds 1")
	var all := f.take(p, 30.0, 1000.0)
	check(all > 0.0 and f.snow_at(p) < 0.001, "taking everything empties the spot")
	check(f.snow_at(Vector2(-50, -50)) == 0.0, "outside the field there is no snow")
	f.free()
	return true


func test_candle_melt_refreezes_into_ice() -> bool:
	var f := _field()
	var p := Vector2(100, 100)
	f.add(p, 20.0, 1.0)
	f.melt(p, 20.0, 1.0)
	check(f.snow_at(p) < 0.001, "heat melts the snow")
	check(not f.is_ice(p), "fresh meltwater is not ice yet")
	for i in 30:
		f._simulate(0.2)
	check(f.is_ice(p), "water freezes into ice over time")
	f.add(p, 20.0, 1.0)
	check(f.snow_at(p) < 0.001, "snow does not pile up on ice")
	f.free()
	return true


# ---------- geometry ----------

func test_wall_pushes_circles_out() -> bool:
	var w := SnowWall.new()
	w.position = Vector2(200, 200)
	w.axis = Vector2.RIGHT
	var r := 16.0
	var inside := w.push_out(Vector2(210, 205), r)
	check(inside.distance_to(w.closest_point(inside)) >= r + SnowWall.THICKNESS - 0.01, "pushed clear of the wall")
	check(inside.y > 200.0, "pushed out on the side it came from")
	var far := Vector2(200, 300)
	check(w.push_out(far, r) == far, "far points are untouched")
	check(w.touches(Vector2(200 + SnowWall.HALF_LENGTH, 200 + r + SnowWall.THICKNESS), r), "touching at the end of the wall")
	check(not w.touches(Vector2(200 + SnowWall.HALF_LENGTH + 80, 200), r), "beyond the end it does not touch")
	w.free()
	return true


func test_stage_coordinates_round_trip() -> bool:
	for p in [Vector2.ZERO, Vector2(640, 360), Vector2(1280, 720), Vector2(-40, 900)]:
		check(Stage.to2d(Stage.to3d(p, 2.0)).is_equal_approx(p), "to2d(to3d(%s))" % p)
	check(near(Stage.to3d(Vector2(40, 80), 1.5).y, 1.5), "height goes to Y")
	check(near(Stage.yaw_for(Vector2(0, 1)), 0.0), "logic down faces +Z")
	check(near(Stage.yaw_for(Vector2(1, 0)), PI / 2.0), "logic right is a quarter turn")
	return true


# ---------- audio ----------

func test_music_loops_seamlessly() -> bool:
	var calm: AudioStreamWAV = Sfx._themes.get("calm")
	check(calm != null, "calm theme rendered at startup")
	if calm:
		check(calm.loop_mode == AudioStreamWAV.LOOP_FORWARD, "calm theme loops")
		check(calm.loop_end == calm.data.size() / 2, "loop covers the whole 16-bit sample")
	for name in ["throw", "hit", "build", "crumble", "wave", "win", "lose", "crown"]:
		check(Sfx._sounds.has(name), "sound %s exists" % name)
	return true


# ---------- integration: a real level ----------

func test_auto_aim_prefers_the_king_and_the_nearest() -> bool:
	var lvl := Level.new()
	lvl.setup(1)
	add_child(lvl)
	await get_tree().process_frame
	var near_mouse := _mouse(lvl, lvl.player.position + Vector2(120, 0))
	_mouse(lvl, lvl.player.position + Vector2(-300, 0))
	Game.touch_mode = true
	check(lvl.aim_point() == near_mouse.position, "touch aim picks the nearest mouse")
	var king := _mouse(lvl, lvl.player.position + Vector2(0, 170))
	king.is_king = true
	check(lvl.auto_aim() == king.position, "the King wins over a slightly closer mouse")
	for m in lvl.mice:
		m.position = lvl.player.position + Vector2(2000, 0)
	var ahead: Vector2 = lvl.auto_aim()
	check(ahead.distance_to(lvl.player.position) > 100.0, "with nobody in range, aim ahead")
	Game.touch_mode = false
	lvl.queue_free()
	await get_tree().process_frame
	return true


func _mouse(lvl: Level, at: Vector2) -> Mouse:
	var m := Mouse.new()
	m.level = lvl
	m.position = at
	lvl.mice.append(m)
	lvl._entities.add_child(m)
	return m


func test_touch_buttons_drive_the_player_inputs() -> bool:
	Game.touch_mode = true
	var tc := TouchControls.new()
	add_child(tc)
	await get_tree().process_frame
	tc.size = Vector2(1280, 720)
	tc._input(_touch(0, Vector2(200, 500), true))
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(200 + TouchControls.STICK_RADIUS * 2, 500)
	tc._input(drag)
	check(tc.move.is_equal_approx(Vector2.RIGHT), "dragging right past the rim gives full right")
	var fire_at: Vector2 = tc._buttons()["fire"][0]
	tc._input(_touch(1, fire_at, true))
	check(tc.fire, "holding the snowball button fires")
	check(tc.move.is_equal_approx(Vector2.RIGHT), "the stick keeps working while firing")
	tc._input(_touch(1, fire_at, false))
	tc._input(_touch(0, Vector2(380, 500), false))
	check(not tc.fire and tc.move == Vector2.ZERO, "releasing both fingers stops everything")
	var paused := [false]
	tc.pause_requested.connect(func(): paused[0] = true)
	tc._input(_touch(2, tc._buttons()["pause"][0], true))
	check(paused[0], "the pause button asks to pause")
	Game.touch_mode = false
	tc.queue_free()
	await get_tree().process_frame
	return true


func _touch(index: int, at: Vector2, pressed: bool) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = at
	e.pressed = pressed
	return e
