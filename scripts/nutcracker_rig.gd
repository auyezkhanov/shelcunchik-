class_name NutcrackerRig
extends Node3D
## The Nutcracker as a painted wooden toy, with procedural walk, throw and idle animation.
## Faces +Z; feet at the origin.

var _body: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _jaw: Node3D
var _hat: Node3D
var _walk := 0.0
var _t := 0.0
# smoothed motion state: speed eases in and out, and a few parts ride on springs
# (x = value, y = velocity) so they overshoot and settle like a real wooden toy
var _speed := 0.0
var _lean := 0.0
var _arm_spring := Vector2.ZERO
var _twist_spring := Vector2.ZERO
var _hat_spring := Vector2.ZERO
var _last_throw := 0.0
var _chomp_at := 3.0
var _chomp := 0.0

const HAT_BASE := 1.98
const MAX_DT := 1.0 / 30.0


func _init() -> void:
	# glossy painted wood: lacquer catches the moon and the snow
	var red := Models.char_mat(Color(0.8, 0.08, 0.14), 0.22)
	var white := Models.char_mat(Color(0.96, 0.96, 0.98), 0.3)
	var black := Models.char_mat(Color(0.05, 0.05, 0.08), 0.15)
	var skin := Models.char_mat(Color(0.99, 0.84, 0.7), 0.38)
	var gold := Models.gold()
	_leg_l = _pivot(self, Vector3(-0.14, 0.78, 0))
	_leg_r = _pivot(self, Vector3(0.14, 0.78, 0))
	for leg in [_leg_l, _leg_r]:
		Models.add(leg, Models.cyl(0.1, 0.1, 0.56, 12), white, Vector3(0, -0.3, 0))
		Models.add(leg, Models.box(Vector3(0.22, 0.24, 0.36)), black, Vector3(0, -0.66, 0.04))
	_body = _pivot(self, Vector3.ZERO)
	var b := _body
	Models.add(b, Models.cyl(0.36, 0.4, 0.16), red, Vector3(0, 0.84, 0))
	Models.add(b, Models.cyl(0.3, 0.35, 0.66), red, Vector3(0, 1.17, 0))
	Models.add(b, Models.cyl(0.355, 0.36, 0.08), gold, Vector3(0, 0.95, 0))
	Models.add(b, Models.box(Vector3(0.08, 0.5, 0.03)), gold, Vector3(0, 1.2, 0.33), Vector3.ONE, Vector3(-0.08, 0, 0))
	for y in [1.05, 1.2, 1.35]:
		for sx in [-1, 1]:
			Models.add(b, Models.sphere(0.035), gold, Vector3(sx * 0.12, y, 0.33 - (y - 1.0) * 0.08))
	for sx in [-1, 1]:
		Models.add(b, Models.sphere(0.13), gold, Vector3(sx * 0.35, 1.47, 0), Vector3(1, 0.45, 1))
	Models.add(b, Models.cyl(0.2, 0.25, 0.08), red, Vector3(0, 1.52, 0))
	_arm_l = _pivot(b, Vector3(-0.4, 1.42, 0))
	_arm_r = _pivot(b, Vector3(0.4, 1.42, 0))
	for arm in [_arm_l, _arm_r]:
		Models.add(arm, Models.cyl(0.085, 0.095, 0.52, 10), red, Vector3(0, -0.27, 0))
		Models.add(arm, Models.cyl(0.1, 0.1, 0.07, 10), gold, Vector3(0, -0.52, 0))
		Models.add(arm, Models.sphere(0.1), white, Vector3(0, -0.62, 0))
	# head: blocky painted wood, big white beard on a moving jaw
	Models.add(b, Models.box(Vector3(0.46, 0.44, 0.42)), skin, Vector3(0, 1.78, 0))
	for sx in [-1, 1]:
		Models.add(b, Models.box(Vector3(0.08, 0.34, 0.34)), white, Vector3(sx * 0.25, 1.76, -0.04))
		Models.add(b, Models.sphere(0.065), white, Vector3(sx * 0.1, 1.84, 0.205), Vector3(1, 1, 0.4))
		Models.add(b, Models.sphere(0.04), black, Vector3(sx * 0.1, 1.84, 0.225), Vector3(1, 1, 0.5))
		Models.add(b, Models.box(Vector3(0.14, 0.035, 0.03)), black, Vector3(sx * 0.1, 1.93, 0.215), Vector3.ONE, Vector3(0, 0, -sx * 0.2))
		Models.add(b, Models.sphere(0.055), Models.char_mat(Color(1.0, 0.5, 0.55), 0.6), Vector3(sx * 0.17, 1.72, 0.2), Vector3(1, 0.8, 0.35))
	Models.add(b, Models.sphere(0.055), skin, Vector3(0, 1.77, 0.235))
	Models.add(b, Models.box(Vector3(0.32, 0.07, 0.07)), white, Vector3(0, 1.69, 0.22))
	Models.add(b, Models.box(Vector3(0.26, 0.035, 0.02)), black, Vector3(0, 1.635, 0.215))
	_jaw = _pivot(b, Vector3(0, 1.6, 0))
	Models.add(_jaw, Models.box(Vector3(0.42, 0.16, 0.32)), white, Vector3(0, -0.05, 0.07))
	# tall shako hat
	_hat = _pivot(b, Vector3.ZERO)
	Models.add(_hat, Models.cyl(0.25, 0.24, 0.5), black, Vector3(0, 2.25, 0))
	Models.add(_hat, Models.cyl(0.255, 0.255, 0.07), gold, Vector3(0, 2.04, 0))
	Models.add(_hat, Models.cyl(0.26, 0.26, 0.03), black, Vector3(0, 2.01, 0.03), Vector3(1, 1, 1.2))
	Models.add(_hat, Models.sphere(0.065), gold, Vector3(0, 2.25, 0.245), Vector3(1, 1, 0.5))
	Models.add(_hat, Models.sphere(0.1), red, Vector3(0, 2.58, 0), Vector3(0.8, 1.5, 0.8))
	# ~43 little meshes -> a few per moving part: far fewer draw calls (WebGL is call-bound)
	for part in [_leg_l, _leg_r, _arm_l, _arm_r, _body, _jaw, _hat]:
		Models.bake_direct(part)
	add_child(Models.contact_shadow(0.6))
	# pivot the hat at its brim, so its wobble rocks it on the head
	for c in _hat.get_children():
		(c as Node3D).position.y -= HAT_BASE
	_hat.position.y = HAT_BASE


## Finale: the spell breaks, the shako becomes a golden crown and a royal cape appears.
func become_prince() -> void:
	_hat.visible = false
	var crown := Models.crown(0.95)
	crown.position = Vector3(0, 1.98, 0)
	_body.add_child(crown)
	Models.add(_body, Models.cyl(0.3, 0.5, 1.0, 20), Models.char_mat(Color(0.25, 0.1, 0.45), 0.45), Vector3(0, 0.98, -0.12), Vector3(1, 1, 0.6))
	var halo := OmniLight3D.new()
	halo.position = Vector3(0, 2.2, 0.6)
	halo.light_color = Color(1.0, 0.85, 0.5)
	halo.light_energy = 2.0
	halo.omni_range = 4.0
	add_child(halo)


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


## speed: 0..1 of top speed; throw: 1 right after a throw, decays to 0.
func animate(delta: float, speed: float, throw: float) -> void:
	var dt := minf(delta, MAX_DT)
	_t += dt
	var accel := (speed - _speed)
	_speed = lerpf(_speed, speed, 1.0 - exp(-dt * 9.0))
	var s := _speed
	_walk += dt * (3.0 + 9.0 * s)
	var ph := _walk
	var swing := sin(ph) * 0.7 * s
	_leg_l.rotation.x = swing
	_leg_r.rotation.x = -swing
	# body: bobs twice per stride, rolls onto the standing leg, shoulders counter-twist
	_body.position.y = (0.5 - 0.5 * cos(ph * 2.0)) * 0.05 * s
	_body.rotation.z = sin(ph) * 0.045 * s
	_lean = lerpf(_lean, s * 0.09 + clampf(accel * 0.6, -0.1, 0.12), 1.0 - exp(-dt * 6.0))
	_body.rotation.x = _lean
	# throwing arm: snaps back over the head on release, then swings through on a spring
	if throw > _last_throw + 0.5:
		_arm_spring = Vector2(-2.7, 0.0)
		_twist_spring.y += 6.0
		_chomp = 1.0
	_last_throw = throw
	_arm_spring = Models.spring(_arm_spring, swing * 0.8 - throw * 1.4, 260.0, 0.45, dt)
	_arm_r.rotation.x = _arm_spring.x
	_arm_r.rotation.z = 0.12
	_arm_l.rotation.x = -swing * 0.8
	_arm_l.rotation.z = -0.12 - throw * 0.25
	_twist_spring = Models.spring(_twist_spring, sin(ph) * 0.07 * s, 140.0, 0.4, dt)
	_body.rotation.y = _twist_spring.x
	# the shako lags behind the body and wobbles on every step
	var hat_target := -_lean * 0.9 + sin(ph * 2.0) * 0.05 * s
	_hat_spring = Models.spring(_hat_spring, hat_target, 110.0, 0.22, dt)
	_hat.rotation.x = _hat_spring.x
	_hat.rotation.z = -_body.rotation.z * 0.8
	# breathing, plus a quick squash on each throw
	_body.scale = Vector3(1.0 + throw * 0.08, 1.0 + sin(_t * 2.2) * 0.012 - throw * 0.08, 1.0 + throw * 0.08)
	# now and then, standing still, he clacks his jaw like a real nutcracker
	if s < 0.1 and _t > _chomp_at:
		_chomp = 1.0
		_chomp_at = _t + randf_range(3.5, 7.0)
	_chomp = maxf(0.0, _chomp - dt * 3.0)
	_jaw.position.y = 1.6 - absf(sin(_chomp * TAU)) * 0.07
