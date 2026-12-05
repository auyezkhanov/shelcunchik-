class_name Hud
extends Control
## In-level UI: hearts, snow meter, crowns, mentor hints, speech bubbles, banners.

const GOLD := Color(1.0, 0.82, 0.35)
const HINT_TIME := 5.5
const SAY_TIME := 2.6

var level
var _hp := 5
var _snow := 0.0
var _snow_max := 1.0
var _time := 0.0
var _extra_crown := false
var _title: Label
var _banner: Label
var _hint_panel: PanelContainer
var _hint_text: Label
var _hint_tween: Tween
var _bubbles: Array = []  # [label, node, ttl]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = _label(46, Color(1, 1, 1))
	_stretch_h(_title, 0.38, -80, 80)
	_banner = _label(30, GOLD)
	_stretch_h(_banner, 0.0, 84, 130)
	_banner.modulate.a = 0.0
	_build_hint_panel()


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.12))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _stretch_h(c: Control, anchor_y: float, top: float, bottom: float) -> void:
	c.anchor_left = 0.0
	c.anchor_right = 1.0
	c.anchor_top = anchor_y
	c.anchor_bottom = anchor_y
	c.offset_left = 0
	c.offset_right = 0
	c.offset_top = top
	c.offset_bottom = bottom


func _build_hint_panel() -> void:
	_hint_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.18, 0.88)
	sb.border_color = GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 16
	sb.content_margin_right = 20
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	_hint_panel.add_theme_stylebox_override("panel", sb)
	_hint_panel.anchor_left = 0.5
	_hint_panel.anchor_right = 0.5
	_hint_panel.anchor_top = 1.0
	_hint_panel.anchor_bottom = 1.0
	_hint_panel.offset_left = -390
	_hint_panel.offset_right = 390
	_hint_panel.offset_top = -124
	_hint_panel.offset_bottom = -24
	_hint_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_hint_panel.add_child(row)
	var portrait := MentorPortrait.new()
	portrait.custom_minimum_size = Vector2(64, 64)
	row.add_child(portrait)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var name_l := Label.new()
	name_l.text = Loc.t("mentor")
	name_l.add_theme_color_override("font_color", GOLD)
	name_l.add_theme_font_size_override("font_size", 17)
	col.add_child(name_l)
	_hint_text = Label.new()
	_hint_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_text.custom_minimum_size = Vector2(660, 0)
	_hint_text.add_theme_font_size_override("font_size", 20)
	col.add_child(_hint_text)
	_hint_panel.modulate.a = 0.0


func show_title(text: String, num: int) -> void:
	_title.text = "%d / 7\n%s" % [num, text]
	_title.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_title, "modulate:a", 1.0, 0.4)
	tw.tween_interval(1.4)
	tw.tween_property(_title, "modulate:a", 0.0, 0.5)


func show_banner(text: String) -> void:
	_banner.text = text
	var tw := create_tween()
	tw.tween_property(_banner, "modulate:a", 1.0, 0.25)
	tw.tween_interval(1.5)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.4)


func show_hint(text: String) -> void:
	_hint_text.text = text
	if _hint_tween:
		_hint_tween.kill()
	_hint_tween = create_tween()
	_hint_tween.tween_property(_hint_panel, "modulate:a", 1.0, 0.25)
	_hint_tween.tween_interval(HINT_TIME)
	_hint_tween.tween_property(_hint_panel, "modulate:a", 0.0, 0.5)


func say(who: Node2D, text: String) -> void:
	var l := _label(22, Color(1, 1, 1))
	l.text = text
	l.size = Vector2(420, 40)
	_bubbles.append([l, who, SAY_TIME])
	_place_bubble(l, who)


func _place_bubble(l: Label, who) -> void:
	# `who` may already be freed (the king runs off-screen), so keep it untyped and check.
	if not is_instance_valid(who):
		return
	var p: Vector2 = level.screen_pos(who)
	l.position = p + Vector2(-210, -44)
	l.position.y = maxf(l.position.y, 128.0)  # stay clear of the boss bar and banner


func on_snow(v: float, m: float) -> void:
	_snow = v
	_snow_max = m
	queue_redraw()


func on_hp(v: int) -> void:
	_hp = v
	queue_redraw()


func add_crown() -> void:
	_extra_crown = true
	queue_redraw()


func set_time(t: float) -> void:
	_time = t


func _process(delta: float) -> void:
	for b in _bubbles.duplicate():
		b[2] -= delta
		_place_bubble(b[0], b[1])
		b[0].modulate.a = clampf(b[2] * 2.0, 0.0, 1.0)
		if b[2] <= 0.0:
			b[0].queue_free()
			_bubbles.erase(b)
	queue_redraw()


func _draw() -> void:
	# hearts
	for i in 5:
		var c := Color(0.9, 0.15, 0.25) if i < _hp else Color(0.3, 0.3, 0.4, 0.7)
		_heart(Vector2(36 + i * 38, 34), c)
	# snow meter
	var x0 := 230.0
	draw_circle(Vector2(x0, 34), 13, Color(0.95, 0.97, 1.0))
	draw_circle(Vector2(x0 - 3, 31), 5, Color(1, 1, 1))
	draw_rect(Rect2(x0 + 22, 24, 200, 20), Color(0.05, 0.07, 0.16, 0.8))
	var frac := clampf(_snow / _snow_max, 0.0, 1.0)
	var bar_c := Color(0.85, 0.92, 1.0) if frac > 0.15 else Color(1.0, 0.45, 0.45)
	draw_rect(Rect2(x0 + 24, 26, 196 * frac, 16), bar_c)
	# crowns taken so far (levels completed + this one if just won)
	var w := get_viewport_rect().size.x
	var taken: int = (level.level_num - 1) + (1 if _extra_crown else 0)
	for i in 7:
		var cx := w - 40 - (6 - i) * 34
		_crown(Vector2(cx, 40), GOLD if i < taken else Color(0.35, 0.35, 0.45, 0.6))
	_draw_boss_bar(w)


func _draw_boss_bar(w: float) -> void:
	var k = level.king
	if k == null or not is_instance_valid(k) or k.state == Mouse.State.FLEE:
		return
	var bw := 420.0
	var x := (w - bw) / 2.0
	var frac := clampf(k.hp / k.max_hp, 0.0, 1.0)
	draw_rect(Rect2(x - 3, 23, bw + 6, 22), Color(0.05, 0.03, 0.1, 0.85))
	draw_rect(Rect2(x, 26, bw * frac, 16), Color(0.85, 0.15, 0.3))
	draw_rect(Rect2(x, 26, bw * frac, 6), Color(1.0, 0.45, 0.55))
	var f: Font = Game.font_heavy
	draw_string_outline(f, Vector2(x, 70), Loc.t("king"), HORIZONTAL_ALIGNMENT_CENTER, bw, 20, 6, Color(0.05, 0.03, 0.1))
	draw_string(f, Vector2(x, 70), Loc.t("king"), HORIZONTAL_ALIGNMENT_CENTER, bw, 20, Color(1, 0.85, 0.85))


func _heart(c: Vector2, col: Color) -> void:
	draw_circle(c + Vector2(-7, -4), 9, col)
	draw_circle(c + Vector2(7, -4), 9, col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-15.5, 0), c + Vector2(15.5, 0), c + Vector2(0, 16)]), col)


func _crown(b: Vector2, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		b + Vector2(-13, 0), b + Vector2(-13, -16), b + Vector2(-6, -8), b + Vector2(0, -20),
		b + Vector2(6, -8), b + Vector2(13, -16), b + Vector2(13, 0)]), col)


class MentorPortrait:
	extends Control
	## Drosselmeier: old clockmaker with a black eye patch and a white wig.

	func _draw() -> void:
		var c := size / 2
		draw_circle(c, 30, Color(0.2, 0.24, 0.4))
		draw_circle(c + Vector2(0, 4), 19, Color(0.96, 0.84, 0.72))
		draw_circle(c + Vector2(-16, -2), 9, Color(0.95, 0.95, 0.98))
		draw_circle(c + Vector2(16, -2), 9, Color(0.95, 0.95, 0.98))
		draw_rect(Rect2(c + Vector2(-18, -20), Vector2(36, 10)), Color(0.95, 0.95, 0.98))
		draw_circle(c + Vector2(-7, 0), 5.5, Color(0.05, 0.05, 0.08))
		draw_line(c + Vector2(-19, -8), c + Vector2(17, -4), Color(0.05, 0.05, 0.08), 2.0)
		draw_circle(c + Vector2(7, 0), 2.2, Color(0.1, 0.1, 0.15))
		draw_arc(c + Vector2(0, 10), 6, 0.3, PI - 0.3, 10, Color(0.5, 0.2, 0.2), 2.0)
