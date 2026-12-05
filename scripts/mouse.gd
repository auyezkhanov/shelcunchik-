class_name Mouse
extends Node2D
## A mouse soldier, or (is_king = true) the Mouse King himself.

signal defeated(mouse: Mouse)

enum State { CHASE, WINDUP, DASH, FLEE }

var level
var is_king := false
var hp := 2.0
var max_hp := 2.0
var speed := 95.0
var radius := 14.0
var crowns_left := 7  # king only: crowns still on his heads
var vel := Vector2.ZERO
var state := State.CHASE
var _flash := 0.0
var _t := 0.0
var _wobble := randf() * TAU
var _dash_timer := 3.0
var _state_t := 0.0
var _dash_dir := Vector2.ZERO
var _said_half := false
var has_candle := false

const MELT_RADIUS := 26.0
const MELT_RATE := 1.4


const DRAW_SCALE := 1.15

## Menu art: drawn only, no HP bar.
var portrait := false


func _ready() -> void:
	scale = Vector2.ONE * DRAW_SCALE
	if has_candle:
		var light := PointLight2D.new()
		light.texture = Fx.light_texture()
		light.texture_scale = 1.2
		light.energy = 0.6
		light.color = Color(1.0, 0.65, 0.3)
		light.position = Vector2(22, -26)
		add_child(light)


func setup_king(king_hp: float, crowns: int) -> void:
	is_king = true
	hp = king_hp
	max_hp = king_hp
	speed = 85.0
	radius = 30.0
	crowns_left = crowns


func _physics_process(delta: float) -> void:
	_t += delta
	_flash = maxf(0.0, _flash - delta * 6.0)
	var player = level.player
	if state == State.FLEE:
		_flee(delta)
		return
	if is_king:
		_king_logic(delta, player)
	else:
		_chase(delta, player)
	if has_candle:
		level.field.melt(position, MELT_RADIUS, MELT_RATE * delta)
	# separation from other mice
	for other in level.mice:
		if other == self:
			continue
		var d: Vector2 = position - other.position
		var min_d: float = radius + other.radius
		if d.length() < min_d and d.length() > 0.01:
			position += d.normalized() * (min_d - d.length()) * 0.5
	position += vel * delta
	position = level.clamp_to_arena(position, radius)
	if player.alive and position.distance_to(player.position) < radius + 14.0:
		player.hurt(position)
	queue_redraw()


func _chase(delta: float, player) -> void:
	var to: Vector2 = (player.position - position).normalized()
	var side := to.orthogonal() * sin(_t * 3.0 + _wobble) * 0.45
	var desired := (to + side).normalized() * speed
	var grip := 1.0 if level.field.is_ice(position) else 6.0  # mice slide on ice
	vel = vel.lerp(desired, clampf(grip * delta, 0.0, 1.0))


func _king_logic(delta: float, player) -> void:
	_state_t += delta
	match state:
		State.CHASE:
			_chase(delta, player)
			_dash_timer -= delta
			if _dash_timer <= 0.0:
				state = State.WINDUP
				_state_t = 0.0
				_dash_dir = (player.position - position).normalized()
				Sfx.play("roar", 0.05)
				level.hint_once("hint_charge")
		State.WINDUP:
			vel = vel.lerp(Vector2.ZERO, 8.0 * delta)
			_dash_dir = _dash_dir.lerp((player.position - position).normalized(), 3.0 * delta).normalized()
			if _state_t > 0.7:
				state = State.DASH
				_state_t = 0.0
				Sfx.play("dash")
				level.shake(5.0)
		State.DASH:
			vel = _dash_dir * 560.0
			if _state_t > 0.42:
				state = State.CHASE
				_state_t = 0.0
				_dash_timer = randf_range(2.4, 3.6)


func _flee(delta: float) -> void:
	vel = Vector2(0, -260)
	position += vel * delta
	if position.y < -80:
		queue_free()
	queue_redraw()


func hit(damage: float, dir: Vector2) -> void:
	if state == State.FLEE:
		return
	hp -= damage
	_flash = 1.0
	vel += dir * (120.0 if is_king else 260.0)
	if hp <= 0.0:
		_on_defeated()
		return
	Sfx.play("squeak" if not is_king else "hit", 0.15)
	if is_king and not _said_half and hp <= max_hp * 0.5:
		_said_half = true
		level.say(self, Loc.t("king_half"))


func _on_defeated() -> void:
	if is_king:
		state = State.FLEE
		crowns_left -= 1
		Sfx.play("roar", 0.0)
		level.shake(10.0)
		var line := Loc.t("king_flee_last") if crowns_left <= 0 else Loc.t("king_flee") % crowns_left
		level.say(self, line)
		defeated.emit(self)
		return
	Sfx.play("die", 0.1)
	Fx.burst(level.fx_layer, position + Vector2(0, -10), Color(0.75, 0.75, 0.8), 16)
	defeated.emit(self)
	queue_free()


func _draw() -> void:
	var s := 2.1 if is_king else 1.0
	var flash := Color(1, 1, 1, _flash)
	var dir := signf(vel.x) if absf(vel.x) > 5.0 else 1.0
	var hop := absf(sin(_t * 12.0)) * 3.0 * s if vel.length() > 20.0 else 0.0
	if state == State.WINDUP:
		hop = sin(_t * 60.0) * 2.0
		draw_line(Vector2.ZERO, _dash_dir * 140.0, Color(1, 0.2, 0.2, 0.45), 6.0)
	draw_colored_polygon(Fx.ellipse(Vector2(0, 2), 17 * s, 6.5 * s), Color(0.05, 0.02, 0.1, 0.4))
	draw_set_transform(Vector2(0, -hop), 0.0, Vector2(dir, 1.0))
	var fur := Color(0.55, 0.53, 0.6) if not is_king else Color(0.42, 0.38, 0.48)
	# tail
	var tail := PackedVector2Array()
	for i in 8:
		var k := i / 7.0
		tail.append(Vector2(-12 * s - k * 16 * s, -6 * s + sin(_t * 8.0 + k * 3.0) * 4 * s))
	draw_polyline(tail, Color(0.9, 0.6, 0.65), 2.0 * s)
	# king cape
	if is_king:
		draw_colored_polygon(PackedVector2Array([Vector2(-16 * s, -24 * s), Vector2(10 * s, -26 * s), Vector2(14 * s, -2 * s), Vector2(-20 * s, -2 * s)]), Color(0.45, 0.08, 0.35))
	# body
	draw_colored_polygon(Fx.ellipse(Vector2(0, -10 * s), 15 * s, 11 * s), fur)
	draw_colored_polygon(Fx.ellipse(Vector2(2 * s, -7 * s), 8 * s, 6 * s), fur.lightened(0.25))
	# head
	draw_colored_polygon(Fx.ellipse(Vector2(12 * s, -20 * s), 9 * s, 8 * s), fur)
	draw_colored_polygon(Fx.ellipse(Vector2(20 * s, -18 * s), 5 * s, 3.5 * s), fur)
	draw_circle(Vector2(25 * s, -18 * s), 2.2 * s, Color(0.15, 0.08, 0.1))
	# ears
	draw_circle(Vector2(8 * s, -29 * s), 5 * s, fur)
	draw_circle(Vector2(8 * s, -29 * s), 3 * s, Color(0.95, 0.65, 0.7))
	draw_circle(Vector2(15 * s, -28 * s), 4.5 * s, fur)
	draw_circle(Vector2(15 * s, -28 * s), 2.6 * s, Color(0.95, 0.65, 0.7))
	# eye
	draw_circle(Vector2(16 * s, -21 * s), 1.8 * s, Color(0.85, 0.1, 0.1) if is_king else Color(0.05, 0.05, 0.08))
	# whiskers
	draw_line(Vector2(22 * s, -17 * s), Vector2(30 * s, -20 * s), Color(0.2, 0.2, 0.2), 1.0)
	draw_line(Vector2(22 * s, -16 * s), Vector2(30 * s, -14 * s), Color(0.2, 0.2, 0.2), 1.0)
	if has_candle:
		draw_rect(Rect2(19, -30, 5, 14), Color(0.98, 0.95, 0.85))
		var fl := 1.0 + sin(_t * 25.0) * 0.15
		draw_colored_polygon(Fx.ellipse(Vector2(21.5, -35), 3.5 * fl, 6 * fl), Color(1.0, 0.7, 0.2))
		draw_colored_polygon(Fx.ellipse(Vector2(21.5, -34), 1.8, 3.2), Color(1.0, 0.95, 0.7))
	if is_king:
		_draw_crowns(s)
	if _flash > 0.0:
		draw_colored_polygon(Fx.ellipse(Vector2(4 * s, -12 * s), 20 * s, 14 * s), flash * Color(1, 1, 1, 0.7))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if is_king and state != State.FLEE and not portrait:
		_draw_hp_bar()


func _draw_crowns(s: float) -> void:
	var n := maxi(crowns_left, 0)
	for i in n:
		var x := (i - (n - 1) / 2.0) * 7.0 + 10.0
		var base := Vector2(x * s * 0.55 + 4 * s, -36 * s)
		var w := 6.0
		draw_colored_polygon(PackedVector2Array([
			base + Vector2(-w, 0), base + Vector2(-w, -8), base + Vector2(-w * 0.5, -4),
			base + Vector2(0, -10), base + Vector2(w * 0.5, -4), base + Vector2(w, -8), base + Vector2(w, 0)
		]), Color(1.0, 0.8, 0.25))


func _draw_hp_bar() -> void:
	var w := 90.0
	var y := -110.0
	draw_rect(Rect2(-w / 2 - 2, y - 2, w + 4, 10), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(-w / 2, y, w * clampf(hp / max_hp, 0.0, 1.0), 6), Color(0.9, 0.2, 0.3))
