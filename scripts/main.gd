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
	_add_menu_art(root)
	box.add_child(_heavy(_text(Loc.t("title"), 76, Color(1, 1, 1))))
	box.add_child(_heavy(_text(Loc.t("subtitle"), 40, GOLD)))
	box.add_child(_spacer(26))
	var play := _button(Loc.t("play"), 30)
	play.pressed.connect(func(): start_level(clampi(Game.unlocked, 1, Game.LEVEL_COUNT)))
	box.add_child(play)
	var levels_row := HBoxContainer.new()
	levels_row.alignment = BoxContainer.ALIGNMENT_CENTER
	levels_row.add_theme_constant_override("separation", 8)
	for i in range(1, Game.LEVEL_COUNT + 1):
		var b := _button(str(i), 22)
		b.custom_minimum_size = Vector2(56, 48)
		b.disabled = i > Game.unlocked
		b.tooltip_text = Loc.t("level_%d" % i)
		var n := i
		b.pressed.connect(func(): start_level(n))
		levels_row.add_child(b)
	box.add_child(levels_row)
	var lang := _button("%s: %s" % [Loc.t("lang"), Loc.LANG_NAMES[Game.lang]], 22)
	lang.pressed.connect(func():
		Loc.next_lang()
		show_menu())
	box.add_child(lang)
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
	_screen = _level
	add_child(_level)


func _on_level_finished(win: bool, stats: Dictionary) -> void:
	if win:
		Game.complete_level(stats["level"], stats["score"])
	show_result(win, stats)
	if OS.get_cmdline_user_args().has("--autoplay") and stats["level"] < Game.LEVEL_COUNT:
		var next: int = stats["level"] + (1 if win else 0)
		get_tree().create_timer(1.0).timeout.connect(func(): start_level(next))


func show_result(win: bool, stats: Dictionary) -> void:
	var n: int = stats["level"]
	_clear()
	var root := _backdrop()
	_screen = root
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(660, 0)
	box.add_theme_constant_override("separation", 12)
	_center(root).add_child(box)
	var all_done := win and n >= Game.LEVEL_COUNT
	box.add_child(_heavy(_text(Loc.t("victory") if win else Loc.t("defeat"), 60, GOLD if win else Color(1, 0.6, 0.6))))
	box.add_child(_text(Loc.t("level_%d" % n), 26, Color(1, 1, 1)))
	if all_done:
		var fin := _text(Loc.t("final"), 24, Color(1, 1, 1))
		fin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(fin)
	box.add_child(_spacer(10))
	box.add_child(_text("%s: %d" % [Loc.t("score"), stats["score"]], 30, Color(1, 1, 1)))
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
		Sfx.play("crown", 0.0)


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
	var m := _button(Loc.t("menu"), 22)
	m.pressed.connect(show_menu)
	box.add_child(m)
	r.grab_focus()


# ---------- ui helpers ----------

func _center(parent: Control) -> CenterContainer:
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(c)
	return c


func _backdrop() -> Control:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.06, 0.08, 0.18)
	root.add_child(bg)
	var snow := CPUParticles2D.new()
	snow.position = Vector2(640, -20)
	snow.amount = 140
	snow.lifetime = 10.0
	snow.preprocess = 10.0
	snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	snow.emission_rect_extents = Vector2(800, 10)
	snow.direction = Vector2(0.1, 1)
	snow.gravity = Vector2(0, 6)
	snow.initial_velocity_min = 30.0
	snow.initial_velocity_max = 70.0
	snow.scale_amount_min = 1.5
	snow.scale_amount_max = 4.0
	snow.color = Color(1, 1, 1, 0.7)
	root.add_child(snow)
	var hills := Polygon2D.new()
	hills.color = Color(0.85, 0.9, 1.0, 0.12)
	hills.polygon = PackedVector2Array([Vector2(-1200, 720), Vector2(-1200, 590), Vector2(-500, 610), Vector2(200, 560), Vector2(600, 610), Vector2(1000, 570), Vector2(1700, 615), Vector2(2500, 580), Vector2(2500, 720)])
	root.add_child(hills)
	# keep the layer alive with the root: freeing root's parent layer when the screen changes
	root.tree_exiting.connect(layer.queue_free)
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


## The two heroes face each other on the sides of the menu: drawn by their own game code.
func _add_menu_art(root: Control) -> void:
	var w := get_viewport().get_visible_rect().size.x
	var hero := Player.new()
	hero.process_mode = Node.PROCESS_MODE_DISABLED
	hero.position = Vector2(w * 0.5 - 470, 560)
	root.add_child(hero)
	hero.scale = Vector2.ONE * 3.6
	var king := Mouse.new()
	king.setup_king(1.0, Game.LEVEL_COUNT + 1 - Game.unlocked)
	king.portrait = true
	king.process_mode = Node.PROCESS_MODE_DISABLED
	king.position = Vector2(w * 0.5 + 420, 560)
	root.add_child(king)
	king.scale = Vector2(-1.6, 1.6)  # facing the nutcracker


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
