extends Node
## Global state: input map, progress, save file.

const SAVE_PATH := "user://save.json"
const LEVEL_COUNT := 7

var lang: String = "ru"
var unlocked: int = 1
var best: Dictionary = {}  # "1" -> best score
var current_level: int = 1
var seen_intro := false
var muted := false
## On-screen stick and buttons instead of mouse aiming. Turns on with the first touch and
## off again when a real mouse moves, so touchscreen laptops keep working with the mouse.
var touch_mode := false
## Tests switch this off so they never overwrite the player's save file.
var persist := true

signal touch_mode_changed(on: bool)

var _force_touch := false


var font_ui: FontVariation
var font_heavy: FontVariation


func _ready() -> void:
	_setup_input()
	_load()
	_setup_fonts()
	add_child(Icons.new())  # renders the 3D UI icons once, in the background
	AudioServer.set_bus_mute(0, muted)  # Master; Sfx may not be in the tree yet
	touch_mode = OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	# dev: preview the touch layout on desktop (a real mouse will not switch it off)
	_force_touch = OS.get_cmdline_user_args().has("--touch")
	touch_mode = touch_mode or _force_touch


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not touch_mode:
		_set_touch_mode(true)
	elif event is InputEventMouseMotion and touch_mode and not _force_touch and event.device != InputEvent.DEVICE_ID_EMULATION:
		_set_touch_mode(false)
	if event.is_action_pressed("mute"):
		toggle_mute()


func _set_touch_mode(on: bool) -> void:
	touch_mode = on
	touch_mode_changed.emit(on)


func toggle_mute() -> void:
	muted = not muted
	AudioServer.set_bus_mute(0, muted)
	save()


func _setup_fonts() -> void:
	var base: FontFile = load("res://assets/fonts/Nunito.ttf")
	font_ui = _weighted(base, 700)
	font_heavy = _weighted(base, 900)
	# UI lives in CanvasLayers, which do not inherit the window theme, so patch the
	# default theme itself. The project custom font fills the per-type font slots.
	var theme := ThemeDB.get_default_theme()
	theme.default_font = font_ui
	for type_name in ["Label", "Button", "RichTextLabel", "LineEdit", "TooltipLabel"]:
		theme.set_font("font", type_name, font_ui)


## Nunito.ttf is variable; its default instance is ExtraLight, so pick weight on the wght axis.
func _weighted(base: Font, weight: int) -> FontVariation:
	var fv := FontVariation.new()
	fv.base_font = base
	var ts := TextServerManager.get_primary_interface()
	fv.variation_opentype = {ts.name_to_tag("weight"): weight}
	return fv


func _setup_input() -> void:
	_add_keys("move_left", [KEY_A, KEY_LEFT])
	_add_keys("move_right", [KEY_D, KEY_RIGHT])
	_add_keys("move_up", [KEY_W, KEY_UP])
	_add_keys("move_down", [KEY_S, KEY_DOWN])
	_add_keys("pause", [KEY_ESCAPE, KEY_P])
	_add_keys("build", [KEY_SPACE, KEY_E])
	_add_keys("mute", [KEY_M])


func _add_keys(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for key in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key  # physical: works on any keyboard layout
		InputMap.action_add_event(action, ev)


## Records a win. Returns true when `score` beats the level's previous best.
func complete_level(level: int, score: int) -> bool:
	var key := str(level)
	var record := score > best_for(level)
	if record:
		best[key] = score
	unlocked = clampi(maxi(unlocked, level + 1), 1, LEVEL_COUNT)
	save()
	return record


func best_for(level: int) -> int:
	return int(best.get(str(level), 0))


func total_best() -> int:
	var total := 0
	for v in best.values():
		total += int(v)
	return total


func save() -> void:
	if not persist or OS.get_cmdline_user_args().has("--autoplay"):
		return  # never touch the player's real progress during bot test runs
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Cannot write save: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify({"lang": lang, "unlocked": unlocked, "best": best, "seen_intro": seen_intro, "muted": muted}))


func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("Save file is corrupted, ignoring it")
		return
	var l := str(data.get("lang", "ru"))
	lang = l if l in ["ru", "kk", "en"] else "ru"
	unlocked = clampi(int(data.get("unlocked", 1)), 1, LEVEL_COUNT)
	var b = data.get("best", {})
	best = b if typeof(b) == TYPE_DICTIONARY else {}
	seen_intro = data.get("seen_intro", false) == true
	muted = data.get("muted", false) == true
