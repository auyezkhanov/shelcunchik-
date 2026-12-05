class_name Hud
extends Control
## In-level UI: hearts, snow meter, crowns, objective, mentor hints, speech bubbles, banners.
## Icons are the game's own 3D models rendered to textures (see Icons); the panels are
## navy glass with a thin gold frame, like the lid of a toy box.

const GOLD := Color(1.0, 0.82, 0.35)
const GOLD_DARK := Color(0.62, 0.42, 0.12)
const NAVY := Color(0.05, 0.07, 0.18, 0.78)
const INK := Color(0.04, 0.04, 0.1)
const HINT_TIME := 5.5
const SAY_TIME := 2.6
const TYPE_SPEED := 55.0  # characters per second in mentor hints
const HEART := 38.0
const MAX_HP := 5

var level
var _hp := MAX_HP
var _hp_hit := 0.0      # 1 right after losing a heart, fades out
var _snow := 0.0
var _snow_max := 1.0
var _time := 0.0
var _t := 0.0
var _extra_crown := false
var _objective_icon := ""
var _objective_text := ""
var _objective_pop := 0.0
var _title: Control
var _title_name: Label
var _title_num: Label
var _banner: PanelContainer
var _banner_text: Label
var _hint_panel: Control
var _hint_text: Label
var _hint_tween: Tween
var _bubbles: Array = []  # [panel, node, ttl]
var _panel_box: StyleBoxFlat


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_box = panel_style()
	_build_title()
	_build_banner()
	_build_hint_panel()


## The shared look of HUD panels: navy glass, thin gold frame, soft shadow.
static func panel_style(radius: int = 16) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = NAVY
	sb.border_color = Color(GOLD.r, GOLD.g, GOLD.b, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0, 0, 0.05, 0.45)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	sb.anti_aliasing = true
	return sb


func _label(size: int, color: Color, outline: int = 8) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", outline)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0.1, 0.5))
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# ---------- level title, banners ----------

func _build_title() -> void:
	_title = VBoxContainer.new()
	_title.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_title.offset_left = -400
	_title.offset_right = 400
	_title.offset_top = -170
	_title.offset_bottom = -40
	_title.alignment = BoxContainer.ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	_title_num = _label(22, GOLD, 6)
	_title_num.add_theme_font_override("font", Game.font_heavy)
	_title.add_child(_title_num)
	_title_name = _label(58, Color(1, 1, 1), 10)
	_title_name.add_theme_font_override("font", Game.font_heavy)
	_title.add_child(_title_name)
	_title.modulate.a = 0.0


func show_title(text: String, num: int) -> void:
	_title_num.text = Loc.t("chapter") % [num, 7]
	_title_name.text = text
	_title.modulate.a = 0.0
	_title.scale = Vector2.ONE * 0.92
	_title.pivot_offset = _title.size / 2.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_title, "modulate:a", 1.0, 0.45)
	tw.tween_property(_title, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(1.3)
	tw.chain().tween_property(_title, "modulate:a", 0.0, 0.5)


func _build_banner() -> void:
	_banner = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.72, 0.07, 0.16, 0.95)
	sb.border_color = GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 36
	sb.content_margin_right = 36
	sb.content_margin_top = 4
	sb.content_margin_bottom = 6
	sb.shadow_color = Color(0, 0, 0.05, 0.5)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	_banner.add_theme_stylebox_override("panel", sb)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner)
	_banner_text = _label(30, Color(1, 0.96, 0.86), 6)
	_banner_text.add_theme_font_override("font", Game.font_heavy)
	_banner.add_child(_banner_text)
	_banner.modulate.a = 0.0


func show_banner(text: String) -> void:
	_banner_text.text = text
	_banner.reset_size()
	var w := get_viewport_rect().size.x
	_banner.position = Vector2((w - _banner.size.x) / 2.0, 138)
	_banner.pivot_offset = _banner.size / 2.0
	_banner.scale = Vector2(0.6, 0.6)
	var tw := create_tween().set_parallel()
	tw.tween_property(_banner, "modulate:a", 1.0, 0.2)
	tw.tween_property(_banner, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(1.5)
	tw.chain().tween_property(_banner, "modulate:a", 0.0, 0.4)


# ---------- mentor hints ----------

func _build_hint_panel() -> void:
	_hint_panel = Control.new()
	_hint_panel.anchor_left = 0.5
	_hint_panel.anchor_right = 0.5
	_hint_panel.anchor_top = 1.0
	_hint_panel.anchor_bottom = 1.0
	_hint_panel.offset_left = -400
	_hint_panel.offset_right = 420
	_hint_panel.offset_top = -136
	_hint_panel.offset_bottom = -22
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint_panel)
	var box := PanelContainer.new()
	var sb := panel_style(18)
	sb.bg_color = Color(0.05, 0.07, 0.18, 0.9)
	sb.content_margin_left = 112
	sb.content_margin_right = 24
	sb.content_margin_top = 12
	sb.content_margin_bottom = 14
	box.add_theme_stylebox_override("panel", sb)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 30
	box.offset_top = 18
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_panel.add_child(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	box.add_child(col)
	var name_l := Label.new()
	name_l.text = Loc.t("mentor")
	name_l.add_theme_font_override("font", Game.font_heavy)
	name_l.add_theme_color_override("font_color", GOLD)
	name_l.add_theme_font_size_override("font_size", 17)
	col.add_child(name_l)
	_hint_text = Label.new()
	_hint_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_text.custom_minimum_size = Vector2(640, 0)
	_hint_text.add_theme_font_size_override("font_size", 20)
	_hint_text.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0))
	col.add_child(_hint_text)
	# the portrait medallion overlaps the panel's left edge
	var medal := Medallion.new()
	medal.icon = "mentor"
	medal.position = Vector2(0, 0)
	medal.size = Vector2(124, 124)
	_hint_panel.add_child(medal)
	_hint_panel.modulate.a = 0.0


func show_hint(text: String) -> void:
	_hint_text.text = text
	_hint_text.visible_characters = 0
	if _hint_tween:
		_hint_tween.kill()
	_hint_tween = create_tween()
	_hint_tween.tween_property(_hint_panel, "modulate:a", 1.0, 0.25)
	_hint_tween.parallel().tween_property(_hint_text, "visible_characters", text.length(), text.length() / TYPE_SPEED)
	_hint_tween.tween_interval(HINT_TIME)
	_hint_tween.tween_property(_hint_panel, "modulate:a", 0.0, 0.5)


# ---------- speech bubbles ----------

func say(who: Node2D, text: String) -> void:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.99, 0.96, 0.96)
	sb.border_color = Color(0.2, 0.2, 0.35)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 8
	sb.shadow_color = Color(0, 0, 0.1, 0.35)
	sb.shadow_size = 6
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Game.font_heavy)
	l.add_theme_font_size_override("font_size", 19)
	l.add_theme_color_override("font_color", Color(0.12, 0.1, 0.2))
	p.add_child(l)
	add_child(p)
	p.reset_size()
	p.pivot_offset = Vector2(p.size.x / 2.0, p.size.y)
	p.scale = Vector2(0.5, 0.5)
	p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_bubbles.append([p, who, SAY_TIME])
	_place_bubble(p, who)


func _place_bubble(p: Control, who) -> void:
	# `who` may already be freed (the king runs off-screen), so keep it untyped and check.
	if not is_instance_valid(who):
		return
	var at: Vector2 = level.screen_pos(who)
	p.position = at + Vector2(-p.size.x / 2.0, -p.size.y - 12)
	p.position.y = maxf(p.position.y, 132.0)  # stay clear of the boss bar and banner


# ---------- state from the level ----------

func on_snow(v: float, m: float) -> void:
	_snow = v
	_snow_max = m


func on_hp(v: int) -> void:
	if v < _hp:
		_hp_hit = 1.0
	_hp = v


func add_crown() -> void:
	_extra_crown = true


func set_time(t: float) -> void:
	_time = t


## The goal of the current mini-game, shown top centre: an icon (see Icons) and a short
## text such as "3 / 12" or "0:45". Empty text hides it.
func set_objective(icon: String, text: String) -> void:
	if text != _objective_text:
		_objective_pop = 1.0
	_objective_icon = icon
	_objective_text = text


func _process(delta: float) -> void:
	_t += delta
	_hp_hit = maxf(0.0, _hp_hit - delta * 2.0)
	_objective_pop = maxf(0.0, _objective_pop - delta * 4.0)
	for b in _bubbles.duplicate():
		b[2] -= delta
		_place_bubble(b[0], b[1])
		b[0].modulate.a = clampf(b[2] * 3.0, 0.0, 1.0)
		if b[2] <= 0.0:
			b[0].queue_free()
			_bubbles.erase(b)
	queue_redraw()


# ---------- drawing ----------

func _draw() -> void:
	var w := get_viewport_rect().size.x
	_draw_vitals()
	_draw_crowns(w)
	_draw_objective(w)
	_draw_boss_bar(w)


func _icon(icon: String, center: Vector2, size: float, tint := Color.WHITE) -> void:
	var tex := Icons.get_tex(icon)
	if tex:
		draw_texture_rect(tex, Rect2(center - Vector2.ONE * size / 2.0, Vector2.ONE * size), false, tint)
	else:
		draw_circle(center, size * 0.3, tint * Color(0.9, 0.9, 1.0))


func _draw_vitals() -> void:
	draw_style_box(_panel_box, Rect2(12, 10, 254, 92))
	# hearts: full ones bob gently; a lost heart shakes and fades
	for i in MAX_HP:
		var c := Vector2(40 + i * (HEART + 7), 36)
		if i < _hp:
			c.y += sin(_t * 3.0 + i * 0.7) * 1.2
			var s := HEART * (1.0 + (0.12 * sin(_t * 9.0) if _hp == 1 else 0.0))
			_icon("heart", c, s)
		else:
			var lost := i == _hp and _hp_hit > 0.0
			if lost:
				c.x += sin(_t * 60.0) * 4.0 * _hp_hit
			_icon("heart", c, HEART * 0.9, Color(0.32, 0.3, 0.45, 0.55 + (0.45 * _hp_hit if lost else 0.0)))
	# snow: a frosted glass tube that fills with snow
	var frac := clampf(_snow / _snow_max, 0.0, 1.0)
	_icon("snowball", Vector2(40, 76), 34)
	var tube := Rect2(64, 67, 186, 18)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.02, 0.03, 0.1, 0.9)
	back.set_corner_radius_all(9)
	back.border_color = Color(0.55, 0.65, 0.95, 0.5)
	back.set_border_width_all(1)
	draw_style_box(back, tube)
	if frac > 0.0:
		var low := frac < 0.15
		var fill := Rect2(tube.position + Vector2(2, 2), Vector2(maxf(14.0, (tube.size.x - 4) * frac), tube.size.y - 4))
		var a := Color(0.55, 0.75, 1.0) if not low else Color(1.0, 0.35, 0.4).lerp(Color(1, 0.7, 0.7), 0.5 + 0.5 * sin(_t * 10.0))
		var b := Color(0.97, 0.99, 1.0) if not low else Color(1.0, 0.6, 0.6)
		var r := fill
		draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]),
				PackedColorArray([a, b, b, a]))
		var shine := StyleBoxFlat.new()
		shine.bg_color = Color(1, 1, 1, 0.45)
		shine.set_corner_radius_all(3)
		draw_style_box(shine, Rect2(r.position + Vector2(4, 2), Vector2(maxf(0.0, r.size.x - 8), 3)))
		# a few glints drifting along the snow
		for k in 3:
			var gx := fposmod(_t * 30.0 + k * 61.0, maxf(r.size.x - 6, 1.0))
			draw_circle(r.position + Vector2(3 + gx, r.size.y * 0.55), 1.3, Color(1, 1, 1, 0.8))


func _draw_crowns(w: float) -> void:
	var taken: int = (level.level_num - 1) + (1 if _extra_crown else 0)
	var cw := 36.0
	var box := Rect2(w - 22 - cw * 7 - 14, 10, cw * 7 + 22, 52)
	draw_style_box(_panel_box, box)
	for i in 7:
		var c := Vector2(box.position.x + 18 + cw * 0.5 + i * cw - 4, 36)
		if i < taken:
			_icon("crown", c + Vector2(0, sin(_t * 2.5 + i) * 1.0), 38)
		elif i == level.level_num - 1:
			# the crown at stake in this level: dim, with a slow golden pulse
			var p := 0.5 + 0.5 * sin(_t * 3.0)
			draw_circle(c, 15 + p * 2, Color(GOLD.r, GOLD.g, GOLD.b, 0.12 + 0.1 * p))
			_icon("crown", c, 34, Color(0.6, 0.55, 0.5, 0.75))
		else:
			_icon("crown", c, 32, Color(0.45, 0.48, 0.66, 0.8))


func _draw_objective(w: float) -> void:
	if _objective_text == "":
		return
	var f: Font = Game.font_heavy
	var fs := 26
	var tw := f.get_string_size(_objective_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var bw := tw + 76.0
	var k := 1.0 + _objective_pop * 0.12
	var r := Rect2((w - bw * k) / 2.0, 12, bw * k, 46 * k)
	draw_style_box(_panel_box, r)
	_icon(_objective_icon, r.position + Vector2(28, r.size.y / 2.0), 36 * k)
	var base := r.position + Vector2(52, r.size.y / 2.0 + fs * 0.36)
	draw_string_outline(f, base, _objective_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, INK)
	draw_string(f, base, _objective_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.97, 0.9))


func _draw_boss_bar(w: float) -> void:
	var k = level.king
	if k == null or not is_instance_valid(k) or k.state == Mouse.State.FLEE:
		return
	var bw := 460.0
	var x := (w - bw) / 2.0
	var y := 70.0
	var frac := clampf(k.hp / k.max_hp, 0.0, 1.0)
	draw_style_box(_panel_box, Rect2(x - 46, y - 6, bw + 56, 34))
	var back := Rect2(x, y + 2, bw, 18)
	draw_rect(back, Color(0.08, 0.02, 0.08, 0.9))
	var fill := Rect2(back.position, Vector2(bw * frac, back.size.y))
	var a := Color(0.6, 0.04, 0.2)
	var b := Color(0.95, 0.25, 0.4)
	draw_polygon(PackedVector2Array([fill.position, fill.position + Vector2(fill.size.x, 0), fill.end, fill.position + Vector2(0, fill.size.y)]),
			PackedColorArray([a, b, b, a]))
	draw_rect(Rect2(fill.position + Vector2(0, 2), Vector2(fill.size.x, 4)), Color(1, 0.7, 0.75, 0.45))
	_icon("mouse", Vector2(x - 22, y + 11), 40)
	var f: Font = Game.font_heavy
	draw_string_outline(f, Vector2(x, y + 50), Loc.t("king"), HORIZONTAL_ALIGNMENT_CENTER, bw, 20, 6, INK)
	draw_string(f, Vector2(x, y + 50), Loc.t("king"), HORIZONTAL_ALIGNMENT_CENTER, bw, 20, Color(1, 0.85, 0.85))


## A round portrait in a gold frame, with the icon masked to the circle.
class Medallion:
	extends Control

	var icon := "mentor"
	var _mask: ShaderMaterial

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sh := Shader.new()
		sh.code = """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float d = length(UV - 0.5);
	c.a *= smoothstep(0.5, 0.48, d);
	COLOR = c * COLOR;
}
"""
		_mask = ShaderMaterial.new()
		_mask.shader = sh
		var pic := TextureRect.new()
		pic.material = _mask
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_SCALE
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pic.offset_left = 8
		pic.offset_top = 8
		pic.offset_right = -8
		pic.offset_bottom = -8
		add_child(pic)
		var ring := Ring.new()
		ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(ring)
		set_process(true)

	func _process(_delta: float) -> void:
		var pic := get_child(0) as TextureRect
		if pic.texture == null and Icons.get_tex(icon) != null:
			pic.texture = Icons.get_tex(icon)
		if pic.texture != null:
			set_process(false)

	func _draw() -> void:
		var c := size / 2.0
		var r := size.x / 2.0
		draw_circle(c + Vector2(0, 4), r, Color(0, 0, 0.05, 0.4))
		draw_circle(c, r - 4, Color(0.16, 0.22, 0.45))
		draw_circle(c + Vector2(-r * 0.2, -r * 0.25), r * 0.55, Color(0.26, 0.34, 0.62, 0.7))

	class Ring:
		extends Control

		func _ready() -> void:
			mouse_filter = Control.MOUSE_FILTER_IGNORE

		func _draw() -> void:
			var c := size / 2.0
			var r := size.x / 2.0
			draw_arc(c, r - 5, 0, TAU, 64, Hud.GOLD_DARK, 7.0, true)
			draw_arc(c, r - 5, PI * 1.05, PI * 1.75, 24, Color(1, 0.93, 0.6), 2.5, true)
			draw_arc(c, r - 5, 0, TAU, 64, Hud.GOLD, 3.0, true)
