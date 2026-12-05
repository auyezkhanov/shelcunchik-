class_name Quality
extends Node
## Watches the frame time on weak machines (school laptops, phones) and steps graphics down
## until the game holds its frame rate. Add as a child of a 3D scene root; the tier it reaches
## is kept for the rest of the session.
##   tier 1: no moon shadows, no glow
##   tier 2: also renders 3D at 70% resolution

const WARMUP_S := 1.5
const SAMPLE_S := 3.0
const SLOW_FRAME_S := 1.0 / 36.0
const MAX_TIER := 2
const STALL_S := 0.25
const LOW_RES_SCALE := 0.7

static var tier := 0

var _clock := 0.0
var _frames: PackedFloat32Array = []
var _last_us := 0


func _ready() -> void:
	_apply()
	# headless runs (bot tests) have no real frame times to judge
	if DisplayServer.get_name() == "headless" or tier >= MAX_TIER:
		set_process(false)
	_last_us = Time.get_ticks_usec()


func _process(_delta: float) -> void:
	# wall-clock frame time, unaffected by hit-stop slowing Engine.time_scale
	var now := Time.get_ticks_usec()
	var frame_s := (now - _last_us) / 1_000_000.0
	_last_us = now
	# a hidden browser tab or a loading hitch is not a slow GPU: start the sample over
	if frame_s > STALL_S or not DisplayServer.window_is_focused():
		_frames.clear()
		_clock = 0.0
		return
	_clock += frame_s
	if _clock < WARMUP_S:
		return
	_frames.append(frame_s)
	if _clock < WARMUP_S + SAMPLE_S:
		return
	var sorted := _frames.duplicate()
	sorted.sort()
	var p90: float = sorted[int(sorted.size() * 0.9)]
	_frames.clear()
	_clock = 0.0
	if p90 <= SLOW_FRAME_S:
		set_process(false)
		return
	tier += 1
	_apply()
	if tier >= MAX_TIER:
		set_process(false)


func _apply() -> void:
	if tier == 0:
		return
	for n in get_parent().get_children():
		if n is DirectionalLight3D:
			(n as DirectionalLight3D).shadow_enabled = false
		elif n is WorldEnvironment and (n as WorldEnvironment).environment:
			(n as WorldEnvironment).environment.glow_enabled = false
	if tier >= 2:
		get_viewport().scaling_3d_scale = LOW_RES_SCALE
