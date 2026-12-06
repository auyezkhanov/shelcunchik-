extends Node
## Co-op over the browser (web build only): this game is the host. A partner opens
## join.html with the 4-digit code (or scans the QR), watches the host's picture as a
## video stream and steers a second Nutcracker. See web_extra/mp_host.js for the JS side.

signal status_changed(status: String)

const SCRIPTS := ["peerjs.min.js", "qrcode.js", "mp_host.js"]

## "off", "loading", "waiting", "connected" or "error:<kind>".
var status := "off"
var code := ""
var connected: bool:
	get: return status == "connected"
## The partner's inputs, refreshed every frame while connected.
var move := Vector2.ZERO
var fire := false
var roll := false
var build := false


func available() -> bool:
	return OS.has_feature("web")


## Opens a room under a fresh code; the partner may join at any moment afterwards.
func host() -> void:
	if not available() or status != "off":
		return
	code = "%04d" % (randi() % 10000)
	_set_status("loading")
	for src in SCRIPTS:
		JavaScriptBridge.eval("if (!document.querySelector('script[data-nut=\"%s\"]')) { var s = document.createElement('script'); s.src = '%s'; s.async = false; s.dataset.nut = '%s'; document.head.appendChild(s); }" % [src, src, src], true)


func stop() -> void:
	if status == "off":
		return
	if available():
		JavaScriptBridge.eval("if (window.NutMP) NutMP.stop();", true)
	_clear_input()
	_set_status("off")


func join_url() -> String:
	if not available() or status == "off" or status == "loading":
		return ""
	return str(JavaScriptBridge.eval("NutMP.joinUrl('%s')" % code, true))


## The join link as a QR code: side length and one bool per module, row by row.
func qr() -> Dictionary:
	var url := join_url()
	if url == "":
		return {"size": 0, "dark": PackedByteArray()}
	var raw := str(JavaScriptBridge.eval("NutMP.qr('%s')" % url.replace("'", ""), true))
	var parts := raw.split("|")
	if parts.size() != 2:
		return {"size": 0, "dark": PackedByteArray()}
	var dark := PackedByteArray()
	for ch in parts[1]:
		dark.append(1 if ch == "1" else 0)
	return {"size": int(parts[0]), "dark": dark}


func _ready() -> void:
	# dev: `-- --coop-test` fakes a connected partner who circles and throws
	if OS.get_cmdline_user_args().has("--coop-test"):
		_set_status("connected")


func _process(_delta: float) -> void:
	if status == "off":
		return
	if not available():
		var t := Time.get_ticks_msec() / 1000.0
		move = Vector2(cos(t * 1.5), sin(t * 1.5))
		fire = true
		return
	if status == "loading":
		# the scripts load asynchronously: start hosting once they are all in
		if bool(JavaScriptBridge.eval("!!(window.NutMP && window.Peer && window.qrcode)", true)):
			JavaScriptBridge.eval("NutMP.host('%s');" % code, true)
			_set_status("waiting")
		return
	var parts := str(JavaScriptBridge.eval("NutMP.poll()", true)).split("|")
	if parts.size() != 6:
		return
	_set_status(parts[0])
	if not connected:
		_clear_input()
		return
	move = Vector2(float(parts[1]), float(parts[2])).limit_length(1.0)
	fire = float(parts[3]) > 0.5
	roll = float(parts[4]) > 0.5
	build = float(parts[5]) > 0.5


func _clear_input() -> void:
	move = Vector2.ZERO
	fire = false
	roll = false
	build = false


func _set_status(s: String) -> void:
	if s == status:
		return
	status = s
	status_changed.emit(s)
