class_name Mode
extends Node
## The rules of one mini-game. Level owns the shared world (snow field, 3D stage, the
## Nutcracker, HUD, effects); a Mode decides what the mice want, what a snowball does
## when it lands, what counts as winning, what the HUD objective says, and how the
## autoplay bot plays it. Override only what differs from the snowball battle.

var level  # Level (untyped: Level refers to Mode)


## Called right after the snow field is generated, before the 3D terrain is built from it.
func prepare_field(_field: SnowField) -> void:
	pass


## Called once the Nutcracker exists (disable abilities, move him, give him a sled...).
func setup_player(_player: Player) -> void:
	pass


## Called when the level intro is over and play begins.
func start() -> void:
	pass


func tick(_delta: float) -> void:
	pass


func intro_hint() -> String:
	return "hint_move"


## Where a mouse is heading. Default: the Nutcracker.
func mouse_target(_m: Mouse) -> Vector2:
	return level.player.position


## A mouse touches the Nutcracker. Default: it bites (one heart).
func on_mouse_touch(m: Mouse) -> void:
	level.player.hurt(m.position)
	if m.is_king and m.state == Mouse.State.CHASE:
		# the King recoils from his own blow instead of standing on the Nutcracker
		m.vel = (m.position - level.player.position).normalized() * 220.0
		m._dash_timer = maxf(m._dash_timer, 1.4)


func on_mouse_defeated(_m: Mouse) -> void:
	pass


## The Nutcracker starts rolling a big snowball.
func on_big_ball(_b: BigBall) -> void:
	pass


## A thrown snowball comes down at `pos` (hit = it struck a mouse). Default: a bit of snow.
func on_snowball_landed(pos: Vector2, _hit: bool) -> void:
	level.field.add(pos, 10.0, 0.25)


## Camera focus, or null to use the default (player, looking toward the aim).
func camera_focus() -> Variant:
	return null


## Score for the result screen.
func score(win: bool) -> int:
	var time_bonus := maxi(0, 240 - int(level.elapsed)) * 2
	return level.kills * 10 + (150 + time_bonus + level.player.hp * 40 if win else 0)


## Autoplay: steer the bot (set player._bot_move/_bot_aim/_bot_fire/_bot_roll).
## Return false to use the default snowball-battle bot.
func bot_think(_player: Player, _delta: float) -> bool:
	return false


# ---------- helpers for the mini-games ----------

## Water is deadly in some mini-games: the Nutcracker loses a heart and comes back at
## `respawn`; a mouse falls in and is gone. Call from tick().
func drown_check(respawn: Vector2) -> void:
	var p: Player = level.player
	if p.alive and level.field.is_water(p.position):
		# back to the shore every time; a heart only when not already blinking from a hit
		level.splash(p.position)
		level.log_bot("fell into water at %s" % p.position.round())
		if p._invuln <= 0.0:
			p.hurt(p.position)
		if p.alive:
			p.position = respawn
			p.vel = Vector2.ZERO
	for m in level.mice.duplicate():
		if is_instance_valid(m) and m.state != Mouse.State.FLEE and level.field.is_water(m.position):
			level.splash(m.position)
			m.drown()


func fmt_time(seconds: float) -> String:
	var s := maxi(0, ceili(seconds))
	return "%d:%02d" % [s / 60, s % 60]
