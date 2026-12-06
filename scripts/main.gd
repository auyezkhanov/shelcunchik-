extends Node
## Screen flow: menu -> level -> result -> next / retry / menu. Pause overlay.

const GOLD := Color(1.0, 0.82, 0.35)
const INK := Color(0.04, 0.04, 0.1)

var _screen: Node
var _level: Level
var _pause_layer: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Sfx.start_music()
	var args := OS.get_cmdline_user_args()
	if args.has("--showcase"):  # dev: model studio for close-up captures
		add_child(Showcase.new())
		return
	# dev: `-- --chapter N` and `-- --finale BEAT` open the story screens directly
	var dev_at := args.find("--chapter")
	if dev_at >= 0 and dev_at + 1 < args.size():
		show_chapter(int(args[dev_at + 1]))
		return
	dev_at = args.find("--finale")
	if dev_at >= 0 and dev_at + 1 < args.size():
		var dev_stats := {"level": Game.LEVEL_COUNT, "score": 777, "time": 60.0, "kills": 7}
		show_finale(dev_stats)
		for beat in range(1, int(args[dev_at + 1]) + 1):
			show_finale(dev_stats, beat)
		return
	var idx := args.find("--level")
	if idx >= 0 and idx + 1 < args.size():
		start_level(int(args[idx + 1]))
	else:
		show_menu()


var _rotate_layer: CanvasLayer
var _rotate_paused := false


## The game is laid out for a wide screen: a phone held upright gets a "turn it" card
## (and a pause) instead of a cramped picture.
func _process(_delta: float) -> void:
	var view := get_viewport().get_visible_rect().size
	var upright := view.x < view.y * 0.9
	if upright == (_rotate_layer != null):
		return
	if not upright:
		_rotate_layer.queue_free()
		_rotate_layer = null
		if _rotate_paused:
			get_tree().paused = false
		_rotate_paused = false
		return
	_rotate_layer = CanvasLayer.new()
	_rotate_layer.layer = 100
	var dark := ColorRect.new()
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.color = Color(0.03, 0.04, 0.12)
	_rotate_layer.add_child(dark)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER)
	col.grow_horizontal = Control.GROW_DIRECTION_BOTH
	col.grow_vertical = Control.GROW_DIRECTION_BOTH
	col.add_theme_constant_override("separation", 18)
	var pic := _icon("crown", 140)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(pic)
	var label := _heavy(_text(Loc.t("rotate"), 44, GOLD))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(minf(view.x - 60.0, 560.0), 0)
	col.add_child(label)
	_rotate_layer.add_child(col)
	add_child(_rotate_layer)
	if _level != null and not get_tree().paused:
		get_tree().paused = true
		_rotate_paused = true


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
	var root := _backdrop(false, true)
	_screen = root
	# title, Play and the options at the top; the seven mini-games along the bottom; the
	# Nutcracker and the Mouse King stay in view on either side
	var top := VBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	root.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 22)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.add_child(_heavy(_text(Loc.t("title"), 84, Color(1, 1, 1))))
	top.add_child(_heavy(_text(Loc.t("subtitle"), 34, GOLD)))
	top.add_child(_spacer(14))
	var play := _button(Loc.t("play"), 32)
	play.custom_minimum_size = Vector2(340, 66)
	play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play.pressed.connect(func():
		if Game.seen_intro:
			show_chapter(clampi(Game.unlocked, 1, Game.LEVEL_COUNT))
		else:
			show_story())
	top.add_child(play)
	top.add_child(_spacer(6))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	var lang := _button("%s: %s" % [Loc.t("lang"), Loc.LANG_NAMES[Game.lang]], 18, false)
	lang.pressed.connect(func():
		Loc.next_lang()
		show_menu())
	row.add_child(lang)
	row.add_child(_sound_button(18, false))
	if OS.has_feature("web"):
		var fs := _button(Loc.t("fullscreen"), 18, false)
		fs.pressed.connect(func():
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN))
		row.add_child(fs)
	if Coop.available():
		var together := _button(Loc.t("coop_btn"), 18, false)
		together.pressed.connect(show_coop)
		row.add_child(together)
	top.add_child(row)
	if Game.total_best() > 0:
		top.add_child(_text("%s: %d" % [Loc.t("best"), Game.total_best()], 20, GOLD))
	var bottom := VBoxContainer.new()
	bottom.add_theme_constant_override("separation", 8)
	root.add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 8)
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var cards := HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 10)
	for i in range(1, Game.LEVEL_COUNT + 1):
		cards.add_child(_level_card(i))
	bottom.add_child(cards)
	bottom.add_child(_text(Loc.t("controls"), 15, Color(0.85, 0.9, 1.0)))
	play.grab_focus()


const CARD := Vector2(128, 184)
const GAME_ICONS := ["snowball", "mouse", "flake", "rink", "tree", "sled", "king"]


## One crown of the seven: the mini-game's icon, its name and the best score. Every level
## can be played at once (the jury has ten minutes); the ones past the story's progress
## stay dimmed, the next one to play glows.
func _level_card(n: int) -> Button:
	var ahead := n > Game.unlocked
	var is_next := n == clampi(Game.unlocked, 1, Game.LEVEL_COUNT)
	var b := Button.new()
	b.custom_minimum_size = CARD
	b.tooltip_text = Loc.t("level_%d" % n)
	var normal := Hud.panel_style(14)
	if is_next:
		normal.set_border_width_all(3)
		normal.border_color = GOLD
		normal.shadow_color = Color(1.0, 0.7, 0.25, 0.35)
		normal.shadow_size = 14
		normal.shadow_offset = Vector2.ZERO
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.12, 0.15, 0.34, 0.92)
	hover.border_color = Color(1.0, 0.92, 0.6)
	var off := normal.duplicate() as StyleBoxFlat
	off.bg_color = Color(0.04, 0.05, 0.12, 0.7)
	off.border_color = Color(0.45, 0.45, 0.6, 0.5)
	b.add_theme_stylebox_override("normal", off if ahead else normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.pressed.connect(func():
		Sfx.play("click", 0.0)
		start_level(n))
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_top = 8
	col.offset_bottom = -8
	col.add_theme_constant_override("separation", 2)
	b.add_child(col)
	var num := _heavy(_text(str(n), 18, GOLD if not ahead else Color(0.6, 0.6, 0.75)))
	num.add_theme_constant_override("outline_size", 6)
	col.add_child(num)
	var pic := _icon(GAME_ICONS[n - 1], 76)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if ahead:
		pic.modulate = Color(0.3, 0.34, 0.56)
	col.add_child(pic)
	var title := _text(Loc.t("game_%d" % n), 15, Color(1, 1, 1) if not ahead else Color(0.6, 0.62, 0.75))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size = Vector2(CARD.x - 12, 0)
	title.add_theme_constant_override("outline_size", 4)
	title.add_theme_constant_override("line_spacing", -4)
	col.add_child(title)
	var best_score := Game.best_for(n)
	if best_score > 0:
		var best := HBoxContainer.new()
		best.alignment = BoxContainer.ALIGNMENT_CENTER
		best.add_theme_constant_override("separation", 3)
		best.add_child(_icon("crown", 16))
		best.add_child(_text(str(best_score), 14, GOLD))
		col.add_child(best)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in col.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_next:
		b.pivot_offset = CARD / 2.0
		var tw := b.create_tween().set_loops()
		tw.tween_property(b, "scale", Vector2.ONE * 1.05, 0.7).set_trans(Tween.TRANS_SINE)
		tw.tween_property(b, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)
	return b


## A baked 3D icon; the icons are rendered just after start-up, so wait for it if needed.
func _icon(icon: String, px: int) -> TextureRect:
	var r := TextureRect.new()
	r.custom_minimum_size = Vector2(px, px)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture = Icons.get_tex(icon)
	if r.texture == null:
		r.ready.connect(func(): _wait_icon(r, icon))
	return r


func _wait_icon(r: TextureRect, icon: String) -> void:
	while is_instance_valid(r) and r.is_inside_tree() and r.texture == null:
		await get_tree().process_frame
		if is_instance_valid(r):
			r.texture = Icons.get_tex(icon)


# ---------- level ----------

var _starting := false


## Building a level and compiling its shaders takes a moment in the browser, so draw a dark
## curtain first: the pause then reads as a scene change, not as a freeze.
func start_level(n: int) -> void:
	if _starting:
		return
	_starting = true
	var curtain := _curtain(n)
	add_child(curtain)
	# two process frames = the curtain has been drawn once (frame_post_draw never fires headless)
	await get_tree().process_frame
	await get_tree().process_frame
	_starting = false
	curtain.queue_free()
	_clear()
	Game.current_level = n
	_level = Level.new()
	_level.process_mode = Node.PROCESS_MODE_PAUSABLE
	_level.setup(n)
	_level.finished.connect(_on_level_finished)
	_level.pause_requested.connect(_toggle_pause)
	_screen = _level
	add_child(_level)


## Same colour as the level's own fade-in, so one runs into the other.
func _curtain(n: int) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 50
	var dark := ColorRect.new()
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.color = Color(0.02, 0.02, 0.06)
	layer.add_child(dark)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER)
	col.grow_horizontal = Control.GROW_DIRECTION_BOTH
	col.grow_vertical = Control.GROW_DIRECTION_BOTH
	col.add_theme_constant_override("separation", 10)
	var pic := _icon(GAME_ICONS[n - 1], 110)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(pic)
	col.add_child(_heavy(_text(Loc.t("game_%d" % n), 38, GOLD)))
	layer.add_child(col)
	return layer


func _on_level_finished(win: bool, stats: Dictionary) -> void:
	if win:
		stats["record"] = Game.complete_level(stats["level"], stats["score"])
	var bot_run := OS.get_cmdline_user_args().has("--autoplay")
	if win and stats["level"] >= Game.LEVEL_COUNT and not bot_run:
		show_finale(stats)
	else:
		show_result(win, stats)
	if bot_run:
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
	var panel := PanelContainer.new()
	var ps := Hud.panel_style(22)
	ps.content_margin_left = 40
	ps.content_margin_right = 40
	ps.content_margin_top = 26
	ps.content_margin_bottom = 30
	ps.bg_color = Color(0.05, 0.07, 0.18, 0.86)
	panel.add_theme_stylebox_override("panel", ps)
	_center(root).add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(560, 0)
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var badge := _icon("crown" if win else "mouse", 120)
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(badge)
	if win:
		badge.pivot_offset = Vector2(60, 60)
		badge.scale = Vector2.ONE * 0.2
		badge.create_tween().tween_property(badge, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	box.add_child(_heavy(_text(Loc.t("victory") if win else Loc.t("defeat"), 56, GOLD if win else Color(1, 0.6, 0.6))))
	box.add_child(_text("%s  ·  %s" % [Loc.t("level_%d" % n), Loc.t("game_%d" % n)], 24, Color(1, 1, 1)))
	if all_done:
		var fin := _text(Loc.t("finale_thanks"), 24, GOLD)
		fin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(fin)
	box.add_child(_spacer(10))
	box.add_child(_heavy(_text("%s: %d" % [Loc.t("score"), stats["score"]], 34, Color(1, 1, 1))))
	if stats.get("record", false):
		var rec := _heavy(_text(Loc.t("new_record"), 26, GOLD))
		box.add_child(rec)
		rec.pivot_offset = Vector2(280, 18)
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
	var facts := HBoxContainer.new()
	facts.alignment = BoxContainer.ALIGNMENT_CENTER
	facts.add_theme_constant_override("separation", 8)
	facts.add_child(_icon("clock", 34))
	facts.add_child(_text("%d:%02d" % [int(stats["time"]) / 60, int(stats["time"]) % 60], 24, Color(0.85, 0.9, 1.0)))
	facts.add_child(_spacer_w(26))
	facts.add_child(_icon("mouse", 34))
	facts.add_child(_text(str(stats["kills"]), 24, Color(0.85, 0.9, 1.0)))
	box.add_child(facts)
	box.add_child(_spacer(16))
	if win and n < Game.LEVEL_COUNT:
		var nb := _button(Loc.t("next"), 28)
		nb.pressed.connect(func(): show_chapter(n + 1))
		box.add_child(nb)
		nb.grab_focus()
	var rb := _button(Loc.t("retry"), 22, not win)
	rb.pressed.connect(func(): start_level(n))
	box.add_child(rb)
	var mb := _button(Loc.t("menu"), 22, false)
	mb.pressed.connect(show_menu)
	box.add_child(mb)
	if not win:
		rb.grab_focus()
	if win:
		Sfx.play("win", 0.0)


# ---------- story ----------

var _diorama: Diorama
var _finale_wooden := false
const FINALE_BEATS := ["finale_1", "finale_2", "finale_3", "finale_4"]
## The beat on which the spell breaks and the Nutcracker becomes the young Drosselmeier.
const FINALE_TRANSFORM_BEAT := 2


## Co-op lobby: the room code and its QR, the connection status, and on to the game.
func show_coop() -> void:
	_clear()
	Coop.host()
	var root := _backdrop()
	_screen = root
	var panel := PanelContainer.new()
	var style := Hud.panel_style(22)
	style.set_content_margin_all(26)
	style.bg_color = Color(0.05, 0.07, 0.18, 0.9)
	panel.add_theme_stylebox_override("panel", style)
	_center(root).add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(_heavy(_text(Loc.t("coop_btn"), 40, GOLD)))
	var code := Coop.qr()
	if code["size"] > 0:
		var pic := Control.new()
		pic.custom_minimum_size = Vector2(COOP_QR_PX, COOP_QR_PX)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pic.draw.connect(func(): _draw_qr(pic, code))
		box.add_child(pic)
		box.add_child(_heavy(_text(Loc.t("coop_code") % Coop.code, 44, Color(1, 1, 1))))
		box.add_child(_text(Coop.join_url(), 16, Color(0.7, 0.8, 1.0)))
	var status_key := "coop_error" if Coop.status.begins_with("error") else "coop_" + Coop.status
	box.add_child(_heavy(_text(Loc.t(status_key), 24, Color(0.6, 1.0, 0.7) if Coop.connected else Color(1, 1, 1))))
	var hint := _text(Loc.t("coop_hint"), 18, Color(0.85, 0.9, 1.0))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(560, 0)
	box.add_child(hint)
	var play := _button(Loc.t("play"), 28)
	play.pressed.connect(func(): show_chapter(clampi(Game.unlocked, 1, Game.LEVEL_COUNT)))
	box.add_child(play)
	var back := _button(Loc.t("back"), 20, false)
	back.pressed.connect(func():
		Coop.stop()
		show_menu())
	box.add_child(back)
	play.grab_focus()
	# redraw when the room opens or the partner arrives, while this screen is still up
	Coop.status_changed.connect(func(_s: String):
		if _screen == root:
			show_coop(), CONNECT_ONE_SHOT)


const COOP_QR_PX := 196.0


func _draw_qr(pic: Control, code: Dictionary) -> void:
	var n: int = code["size"]
	var dark: PackedByteArray = code["dark"]
	var quiet := 2  # light margin, in modules, that scanners need around the code
	var cell := COOP_QR_PX / float(n + quiet * 2)
	pic.draw_rect(Rect2(Vector2.ZERO, Vector2(COOP_QR_PX, COOP_QR_PX)), Color(1, 1, 1))
	for i in dark.size():
		if dark[i] == 1:
			pic.draw_rect(Rect2(Vector2((i % n) + quiet, (i / n) + quiet) * cell, Vector2(cell, cell) * 1.02), Color(0.03, 0.03, 0.1))


## A page of the storybook before a level: the road through the Doll Kingdom with the
## crowns already won, and what the tale says about the place ahead.
func show_chapter(n: int) -> void:
	_clear()
	var root := _backdrop(false, true)
	_screen = root
	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.offset_top = 26
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.add_child(_heavy(_text(Loc.t("chapter_of") % [n, Game.LEVEL_COUNT], 26, GOLD)))
	top.add_child(_heavy(_text(Loc.t("level_%d" % n), 64, Color(1, 1, 1))))
	root.add_child(top)
	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.offset_bottom = -22
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.add_theme_constant_override("separation", 14)
	root.add_child(bottom)
	bottom.add_child(_route(n))
	bottom.add_child(_story_panel(Loc.t("chapter_%d" % n), 860))
	var go := _button(Loc.t("chapter_go"), 28)
	go.custom_minimum_size = Vector2(300, 60)
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(func(): start_level(n))
	bottom.add_child(go)
	go.grab_focus()
	root.modulate.a = 0.0
	root.create_tween().tween_property(root, "modulate:a", 1.0, 0.45)


## Seven stops in a row: crowns on the ones behind, the next one lit, the rest in the dark.
func _route(current: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 0)
	for i in range(1, Game.LEVEL_COUNT + 1):
		if i > 1:
			var link := ColorRect.new()
			link.custom_minimum_size = Vector2(38, 5)
			link.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			link.color = GOLD if i <= current else Color(0.45, 0.48, 0.7, 0.5)
			row.add_child(link)
		var stop := PanelContainer.new()
		var style := Hud.panel_style(36)
		style.set_content_margin_all(8)
		if i == current:
			style.border_color = GOLD
			style.set_border_width_all(3)
			style.shadow_color = Color(1.0, 0.7, 0.25, 0.4)
			style.shadow_size = 12
		stop.add_theme_stylebox_override("panel", style)
		var pic := _icon("crown" if i < current else GAME_ICONS[i - 1], 56)
		if i > current:
			pic.modulate = Color(0.3, 0.34, 0.56)
		stop.add_child(pic)
		row.add_child(stop)
		if i == current:
			stop.pivot_offset = Vector2(36, 36)
			var tw := stop.create_tween().set_loops()
			tw.tween_property(stop, "scale", Vector2.ONE * 1.12, 0.6).set_trans(Tween.TRANS_SINE)
			tw.tween_property(stop, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)
	return row


func _story_panel(text: String, width: int) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := Hud.panel_style(18)
	style.set_content_margin_all(18)
	style.bg_color = Color(0.05, 0.07, 0.18, 0.86)
	panel.add_theme_stylebox_override("panel", style)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var label := _text(text, 24, Color(1, 1, 1))
	label.name = "Text"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(width, 0)
	panel.add_child(label)
	return panel


## The ending as the book tells it: seven crowns at Marie's feet, her promise, the spell
## broken, the Doll Kingdom. One beat per press, then the final score.
func show_finale(stats: Dictionary, beat: int = 0) -> void:
	if beat == 0:
		_clear()
		_finale_wooden = true
		var root := _backdrop(true, true)
		_finale_wooden = false
		_screen = root
		var bottom := VBoxContainer.new()
		bottom.name = "Bottom"
		bottom.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		bottom.offset_bottom = -26
		bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
		bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
		bottom.add_theme_constant_override("separation", 14)
		root.add_child(bottom)
		var panel := _story_panel("", 900)
		panel.name = "Panel"
		bottom.add_child(panel)
		var next := _button(Loc.t("story_next"), 26)
		next.name = "Next"
		next.custom_minimum_size = Vector2(260, 56)
		next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		bottom.add_child(next)
		next.grab_focus()
		var state := {"beat": 0}
		next.pressed.connect(func():
			state["beat"] += 1
			if state["beat"] >= FINALE_BEATS.size():
				show_result(true, stats)
			else:
				show_finale(stats, state["beat"]))
		Sfx.play("win", 0.0)
	var label: Label = _screen.get_node("Bottom/Panel/Text")
	label.text = Loc.t(FINALE_BEATS[beat])
	label.modulate.a = 0.0
	label.create_tween().tween_property(label, "modulate:a", 1.0, 0.5)
	if beat == FINALE_TRANSFORM_BEAT and is_instance_valid(_diorama):
		_diorama.transform()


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
	show_chapter(1)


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


func _sound_button(font_size: int, primary: bool = true) -> Button:
	var b := _button(Loc.t("sound_off") if Game.muted else Loc.t("sound_on"), font_size, primary)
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


## The living 3D scene behind a screen, with a shade for readability: a dark column down
## the middle (story, results) or, for the menu, bands along the top and bottom only.
func _backdrop(finale: bool = false, menu: bool = false) -> Control:
	var diorama := Diorama.new()
	diorama.crowns = Game.LEVEL_COUNT + 1 - Game.unlocked
	diorama.finale = finale
	diorama.spell_broken = not _finale_wooden
	add_child(diorama)
	_diorama = diorama
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform bool bands = false;
void fragment() {
	float d = abs(UV.x - 0.5) * 2.0;
	float a = 0.62 * (1.0 - smoothstep(0.25, 0.75, d));
	if (bands) {
		a = 0.5 * (1.0 - smoothstep(0.0, 0.42, UV.y)) * (1.0 - smoothstep(0.3, 0.9, d))
				+ 0.72 * smoothstep(0.62, 0.8, UV.y);
	}
	COLOR = vec4(0.02, 0.03, 0.09, a);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("bands", menu)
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


func _spacer_w(w: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, 0)
	return c


func _spacer(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


## A lacquered red button (primary) or a navy glass one; a darker lip at the bottom
## gives it depth, and it sinks onto the lip when pressed.
func _button(s: String, size: int, primary: bool = true) -> Button:
	var b := Button.new()
	b.text = s
	b.custom_minimum_size = Vector2(0, 54 if primary else 44)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_font_override("font", Game.font_heavy)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.78, 0.1, 0.17) if primary else Color(0.07, 0.09, 0.22, 0.85)
	normal.set_corner_radius_all(16 if primary else 22)
	normal.border_color = Color(0.45, 0.03, 0.08) if primary else Color(GOLD.r, GOLD.g, GOLD.b, 0.6)
	normal.set_border_width_all(2)
	normal.border_width_bottom = 6 if primary else 4
	normal.content_margin_left = 26
	normal.content_margin_right = 26
	normal.shadow_color = Color(0, 0, 0.05, 0.4)
	normal.shadow_size = 6
	normal.shadow_offset = Vector2(0, 3)
	normal.anti_aliasing = true
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.9, 0.17, 0.24) if primary else Color(0.12, 0.16, 0.36, 0.92)
	if not primary:
		hover.border_color = Color(1.0, 0.85, 0.45)
	var pressed := hover.duplicate() as StyleBoxFlat
	pressed.border_width_bottom = 2
	pressed.content_margin_top = 4
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.25, 0.25, 0.32)
	disabled.border_color = Color(0.4, 0.4, 0.5)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	b.add_theme_color_override("font_outline_color", Color(0.3, 0.02, 0.06) if primary else INK)
	b.add_theme_constant_override("outline_size", 6)
	b.pressed.connect(func(): Sfx.play("click", 0.0))
	return b
