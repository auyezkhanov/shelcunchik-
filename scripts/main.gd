extends Node
## Screen flow: menu -> level -> result -> next / retry / menu. Pause overlay.

const GOLD := Color(1.0, 0.82, 0.35)

var _screen: Node
var _level: Level
var _pause_layer: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Sfx.start_music()
	var args := OS.get_cmdline_user_args()
	var idx := args.find("--level")
	if idx >= 0 and idx + 1 < args.size():
		start_level(int(args[idx + 1]))
	else:
		show_menu()


func _clear() -> void:
	get_tree().paused = false
	Sfx.play_music("calm")
	if _pause_layer:
		_pause_layer.queue_free()
		_pause_layer = null
	if _screen:
		_screen.queue_free()
		_screen = null
	_level = null


func _unhandled_input(event: InputEvent) -> void:
	if _level and event.is_action_pressed("pause"):
		_toggle_pause()
	# demo shortcut for mentor calls: F9 in the menu unlocks every level
	if _level == null and event is InputEventKey and event.pressed and event.keycode == KEY_F9:
		Game.unlocked = Game.LEVEL_COUNT
		Game.save()
		show_menu()


# ---------- menu ----------

func show_menu() -> void:
	_clear()
	var root := _backdrop()
	_screen = root
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(640, 0)
	box.add_theme_constant_override("separation", 14)
	_center(root).add_child(box)
	box.add_child(_heavy(_text(Loc.t("title"), 76, Color(1, 1, 1))))
	box.add_child(_heavy(_text(Loc.t("subtitle"), 40, GOLD)))
	box.add_child(_spacer(26))
	var play := _button(Loc.t("play"), 30)
	play.pressed.connect(func():
		if Game.seen_intro:
			start_level(clampi(Game.unlocked, 1, Game.LEVEL_COUNT))
		else:
			show_story())
	box.add_child(play)
	var levels_row := HBoxContainer.new()
	levels_row.alignment = BoxContainer.ALIGNMENT_CENTER
	levels_row.add_theme_constant_override("separation", 8)
	for i in range(1, Game.LEVEL_COUNT + 1):
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		var b := _button(str(i), 22)
		b.custom_minimum_size = Vector2(64, 52)
		b.disabled = i > Game.unlocked
		b.tooltip_text = Loc.t("level_%d" % i)
		var n := i
		b.pressed.connect(func(): start_level(n))
		cell.add_child(b)
		# the level's best score under its button
		var best_score := Game.best_for(i)
		cell.add_child(_text(str(best_score) if best_score > 0 else "·", 15, GOLD if best_score > 0 else Color(1, 1, 1, 0.35)))
		levels_row.add_child(cell)
	box.add_child(levels_row)
	var lang := _button("%s: %s" % [Loc.t("lang"), Loc.LANG_NAMES[Game.lang]], 22)
	lang.pressed.connect(func():
		Loc.next_lang()
		show_menu())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	lang.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lang)
	var snd := _sound_button(22)
	snd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(snd)
	if OS.has_feature("web"):
		var fs := _button(Loc.t("fullscreen"), 22)
		fs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fs.pressed.connect(func():
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN))
		row.add_child(fs)
	box.add_child(row)
	box.add_child(_spacer(10))
	box.add_child(_text("%s: %d" % [Loc.t("best"), Game.total_best()], 22, GOLD))
	box.add_child(_text(Loc.t("controls"), 18, Color(0.8, 0.85, 1.0)))
	play.grab_focus()


# ---------- level ----------

func start_level(n: int) -> void:
	_clear()
	Game.current_level = n
	_level = Level.new()
	_level.process_mode = Node.PROCESS_MODE_PAUSABLE
	_level.setup(n)
	_level.finished.connect(_on_level_finished)
	_level.pause_requested.connect(_toggle_pause)
	_screen = _level
	add_child(_level)


func _on_level_finished(win: bool, stats: Dictionary) -> void:
	if win:
		stats["record"] = Game.complete_level(stats["level"], stats["score"])
	show_result(win, stats)
	if OS.get_cmdline_user_args().has("--autoplay"):
		# bot test run: go on to the next level; quit when done (exit 1 if the bot lost)
		if win and stats["level"] < Game.LEVEL_COUNT:
			get_tree().create_timer(1.0).timeout.connect(func(): start_level(stats["level"] + 1))
		else:
			get_tree().create_timer(0.5).timeout.connect(func(): get_tree().quit(0 if win else 1))


func show_result(win: bool, stats: Dictionary) -> void:
	var n: int = stats["level"]
	_clear()
	var all_done := win and n >= Game.LEVEL_COUNT
	var root := _backdrop(all_done)
	_screen = root
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(660, 0)
	box.add_theme_constant_override("separation", 12)
	_center(root).add_child(box)
	box.add_child(_heavy(_text(Loc.t("victory") if win else Loc.t("defeat"), 60, GOLD if win else Color(1, 0.6, 0.6))))
	box.add_child(_text(Loc.t("level_%d" % n), 26, Color(1, 1, 1)))
	if all_done:
		for key in ["final", "finale_marie", "finale_thanks"]:
			var fin := _text(Loc.t(key), 24, GOLD if key == "finale_thanks" else Color(1, 1, 1))
			fin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(fin)
	box.add_child(_spacer(10))
	box.add_child(_text("%s: %d" % [Loc.t("score"), stats["score"]], 30, Color(1, 1, 1)))
	if stats.get("record", false):
		var rec := _heavy(_text(Loc.t("new_record"), 26, GOLD))
		box.add_child(rec)
		rec.pivot_offset = Vector2(330, 18)
		var pulse := func():
			var tw := rec.create_tween().set_loops(3)
			tw.tween_property(rec, "scale", Vector2.ONE * 1.12, 0.25).set_trans(Tween.TRANS_SINE)
			tw.tween_property(rec, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_SINE)
		if rec.is_inside_tree():
			pulse.call()
		else:
			rec.ready.connect(pulse)
	elif Game.best_for(n) > 0:
		box.add_child(_text("%s: %d" % [Loc.t("level_best"), Game.best_for(n)], 20, GOLD))
	box.add_child(_text("%s: %d:%02d   ·   %s: %d" % [Loc.t("time"), int(stats["time"]) / 60, int(stats["time"]) % 60, Loc.t("mice"), stats["kills"]], 22, Color(0.8, 0.85, 1.0)))
	box.add_child(_spacer(16))
	if win and n < Game.LEVEL_COUNT:
		var nb := _button(Loc.t("next"), 28)
		nb.pressed.connect(func(): start_level(n + 1))
		box.add_child(nb)
		nb.grab_focus()
	var rb := _button(Loc.t("retry"), 24)
	rb.pressed.connect(func(): start_level(n))
	box.add_child(rb)
	var mb := _button(Loc.t("menu"), 24)
	mb.pressed.connect(show_menu)
	box.add_child(mb)
	if not win:
		rb.grab_focus()
	if win:
		Sfx.play("win", 0.0)


# ---------- story ----------

const STORY_CARDS := ["story_1", "story_2", "story_3"]


## Intro cards before the first level: who, what happened, and the 7-crown goal.
func show_story(card: int = 0) -> void:
	_clear()
	var root := _backdrop()
	_screen = root
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(760, 0)
	box.add_theme_constant_override("separation", 18)
	_center(root).add_child(box)
	box.add_child(_heavy(_text("%d / %d" % [card + 1, STORY_CARDS.size()], 28, GOLD)))
	var text := _text(Loc.t(STORY_CARDS[card]), 30, Color(1, 1, 1))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.modulate.a = 0.0
	box.add_child(text)
	text.create_tween().tween_property(text, "modulate:a", 1.0, 0.5)
	box.add_child(_spacer(16))
	var last := card + 1 >= STORY_CARDS.size()
	var next := _button(Loc.t("story_go") if last else Loc.t("story_next"), 28)
	next.pressed.connect(func():
		if last:
			_finish_story()
		else:
			show_story(card + 1))
	box.add_child(next)
	if not last:
		var skip := _button(Loc.t("story_skip"), 20)
		skip.pressed.connect(_finish_story)
		box.add_child(skip)
	next.grab_focus()


func _finish_story() -> void:
	Game.seen_intro = true
	Game.save()
	start_level(1)


func _toggle_pause() -> void:
	if _pause_layer:
		_pause_layer.queue_free()
		_pause_layer = null
		get_tree().paused = false
		return
	get_tree().paused = true
	_level.process_mode = Node.PROCESS_MODE_PAUSABLE
	_pause_layer = CanvasLayer.new()
	_pause_layer.layer = 10
	add_child(_pause_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.1, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_layer.add_child(dim)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(400, 0)
	box.add_theme_constant_override("separation", 12)
	_center(dim).add_child(box)
	box.add_child(_text(Loc.t("paused"), 48, GOLD))
	var r := _button(Loc.t("resume"), 26)
	r.pressed.connect(_toggle_pause)
	box.add_child(r)
	box.add_child(_sound_button(22))
	var m := _button(Loc.t("menu"), 22)
	m.pressed.connect(show_menu)
	box.add_child(m)
	r.grab_focus()


func _sound_button(font_size: int) -> Button:
	var b := _button(Loc.t("sound_off") if Game.muted else Loc.t("sound_on"), font_size)
	b.pressed.connect(func():
		Game.toggle_mute()
		b.text = Loc.t("sound_off") if Game.muted else Loc.t("sound_on"))
	return b


# ---------- ui helpers ----------

func _center(parent: Control) -> CenterContainer:
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(c)
	return c


func _backdrop(finale: bool = false) -> Control:
	var diorama := Diorama.new()
	diorama.crowns = Game.LEVEL_COUNT + 1 - Game.unlocked
	diorama.finale = finale
	add_child(diorama)
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	# soft dark column behind the menu so text stays readable over the 3D scene
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	float d = abs(UV.x - 0.5) * 2.0;
	COLOR = vec4(0.02, 0.03, 0.09, 0.62 * (1.0 - smoothstep(0.25, 0.75, d)));
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	shade.material = mat
	root.add_child(shade)
	# free the layer and the 3D scene together with the root when the screen changes
	root.tree_exiting.connect(layer.queue_free)
	root.tree_exiting.connect(diorama.queue_free)
	return root


func _text(s: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = s
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.1))
	l.add_theme_constant_override("outline_size", 6)
	return l


func _heavy(l: Label) -> Label:
	l.add_theme_font_override("font", Game.font_heavy)
	l.add_theme_constant_override("outline_size", 10)
	return l


func _spacer(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


func _button(s: String, size: int) -> Button:
	var b := Button.new()
	b.text = s
	b.custom_minimum_size = Vector2(0, 54)
	b.add_theme_font_size_override("font_size", size)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.7, 0.1, 0.16)
	normal.set_corner_radius_all(12)
	normal.border_color = GOLD
	normal.set_border_width_all(2)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.85, 0.16, 0.22)
	var disabled := normal.duplicate()
	disabled.bg_color = Color(0.25, 0.25, 0.32)
	disabled.border_color = Color(0.4, 0.4, 0.5)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	b.pressed.connect(func(): Sfx.play("click", 0.0))
	return b
