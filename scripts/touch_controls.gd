class_name TouchControls
extends Control
## On-screen controls for phones and tablets: a floating joystick on the left half of the
## screen, snowball / big ball / wall buttons on the right, and a pause button.
## Shown only while Game.touch_mode is on; the Player reads `move`, `fire`, `roll`, `build`.

signal pause_requested

const STICK_RADIUS := 90.0
const STICK_KNOB := 38.0
const FIRE_R := 78.0
const ROLL_R := 56.0
const BUILD_R := 52.0
const PAUSE_R := 32.0
const BASE := Color(1, 1, 1, 0.16)
const RING := Color(1, 1, 1, 0.5)
const ACTIVE := Color(1.0, 0.85, 0.45, 0.45)

var move := Vector2.ZERO
var fire := false
var roll := false
var build := false

var _stick_finger := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _fingers := {}  # touch index -> "fire" / "roll" / "build"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = Game.touch_mode
	Game.touch_mode_changed.connect(_on_touch_mode)


func _on_touch_mode(on: bool) -> void:
	visible = on
	_release_all()


func _notification(what: int) -> void:
	# fingers lifted while paused never send their release here
	if what == NOTIFICATION_PAUSED:
		_release_all()


func _release_all() -> void:
	_stick_finger = -1
	_fingers.clear()
	_sync()


func _buttons() -> Dictionary:
	var s := size
	return {
		"fire": [Vector2(s.x - 140, s.y - 150), FIRE_R],
		"roll": [Vector2(s.x - 300, s.y - 230), ROLL_R],
		"build": [Vector2(s.x - 130, s.y - 340), BUILD_R],
		"pause": [Vector2(s.x - 52, 100), PAUSE_R],
	}


func _button_at(p: Vector2) -> String:
	var b := _buttons()
	for name in b:
		# a slightly larger hit area than the drawn circle: thumbs are imprecise
		if p.distance_to(b[name][0]) <= b[name][1] * 1.25:
			return name
	return ""


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		_on_touch(event)
	elif event is InputEventScreenDrag and event.index == _stick_finger:
		_stick_pos = event.position
		_sync()


func _on_touch(e: InputEventScreenTouch) -> void:
	if not e.pressed:
		if e.index == _stick_finger:
			_stick_finger = -1
		_fingers.erase(e.index)
		_sync()
		return
	var name := _button_at(e.position)
	if name == "pause":
		pause_requested.emit()
	elif name != "":
		_fingers[e.index] = name
	elif e.position.x < size.x * 0.5 and _stick_finger == -1:
		_stick_finger = e.index
		_stick_origin = e.position
		_stick_pos = e.position
	_sync()


func _sync() -> void:
	move = Vector2.ZERO
	if _stick_finger != -1:
		move = ((_stick_pos - _stick_origin) / STICK_RADIUS).limit_length(1.0)
	var held: Array = _fingers.values()
	fire = held.has("fire")
	roll = held.has("roll")
	build = held.has("build")
	queue_redraw()


func _draw() -> void:
	if _stick_finger != -1:
		draw_circle(_stick_origin, STICK_RADIUS, BASE)
		draw_arc(_stick_origin, STICK_RADIUS, 0, TAU, 48, RING, 3.0, true)
		draw_circle(_stick_origin + move * STICK_RADIUS, STICK_KNOB, Color(1, 1, 1, 0.55))
	else:
		# a faint hint of where the stick lives
		var home := Vector2(150, size.y - 210)
		draw_arc(home, STICK_RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.18), 3.0, true)
		draw_circle(home, STICK_KNOB, Color(1, 1, 1, 0.12))
	var b := _buttons()
	for name in b:
		var c: Vector2 = b[name][0]
		var r: float = b[name][1]
		var on: bool = (name == "fire" and fire) or (name == "roll" and roll) or (name == "build" and build)
		draw_circle(c, r, ACTIVE if on else BASE)
		draw_arc(c, r, 0, TAU, 48, RING, 3.0, true)
		_icon(name, c, r)


func _icon(name: String, c: Vector2, r: float) -> void:
	var white := Color(1, 1, 1, 0.9)
	match name:
		"fire":  # a snowball with a motion streak
			draw_circle(c + Vector2(8, -4), r * 0.3, white)
			for i in 3:
				var y := -14.0 + i * 10.0
				draw_line(c + Vector2(-r * 0.55, y), c + Vector2(-r * 0.15, y), Color(1, 1, 1, 0.6), 4.0, true)
		"roll":  # a big lumpy ball
			draw_circle(c, r * 0.48, white)
			draw_circle(c + Vector2(-r * 0.2, -r * 0.18), r * 0.12, Color(0.8, 0.86, 1.0))
		"build":  # three snow bricks
			var w := r * 0.42
			var h := r * 0.26
			for row in 2:
				var n := 2 - row
				for i in n:
					var x := c.x - (n * w) / 2.0 + i * w
					var y := c.y + 4 - row * (h + 3)
					draw_rect(Rect2(x + 2, y, w - 4, h), white)
		"pause":
			draw_rect(Rect2(c.x - 10, c.y - 12, 7, 24), white)
			draw_rect(Rect2(c.x + 3, c.y - 12, 7, 24), white)
