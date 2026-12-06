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
	var red := Models.char_mat(Color(0.84, 0.07, 0.12), 0.2)
	var blue := Models.char_mat(Color(0.1, 0.18, 0.55), 0.28)
	var white := Models.char_mat(Color(0.97, 0.97, 0.99), 0.45)
	var black := Models.char_mat(Color(0.04, 0.04, 0.07), 0.12)
	var skin := Models.char_mat(Color(1.0, 0.83, 0.69), 0.4)
	var gold := Models.gold()
	# every moving part is baked into one mesh (built once, reused): one draw call each
	_leg_l = _pivot(self, Vector3(-0.15, 0.78, 0))
	_leg_r = _pivot(self, Vector3(0.15, 0.78, 0))
	for leg in [_leg_l, _leg_r]:
		if not Models.toy_has("nut|leg"):
			_build_leg(leg, blue, black, gold)
		Models.bake_toy(leg, "nut|leg")
	_body = _pivot(self, Vector3.ZERO)
	if not Models.toy_has("nut|body"):
		_build_torso(_body, red, black, gold)
		_build_head(_body, skin, white, black)
	Models.bake_toy(_body, "nut|body")
	_arm_l = _pivot(_body, Vector3(-0.41, 1.42, 0))
	_arm_r = _pivot(_body, Vector3(0.41, 1.42, 0))
	for arm in [_arm_l, _arm_r]:
		if not Models.toy_has("nut|arm"):
			_build_arm(arm, red, white, gold)
		Models.bake_toy(arm, "nut|arm")
	_jaw = _pivot(_body, Vector3(0, 1.6, 0))
	if not Models.toy_has("nut|jaw"):
		Models.add(_jaw, Models.rbox(Vector3(0.43, 0.2, 0.38), 0.08), white, Vector3(0, -0.115, 0.12))
		Models.add(_jaw, Models.rbox(Vector3(0.26, 0.14, 0.2), 0.06, 2), white, Vector3(0, -0.2, 0.2))
		Models.add(_jaw, Models.rbox(Vector3(0.27, 0.05, 0.04), 0.015, 2), Models.char_mat(Color(0.98, 0.98, 0.95), 0.2), Vector3(0, -0.03, 0.3))
	Models.bake_toy(_jaw, "nut|jaw")
	# the hat pivots at its brim, so its wobble rocks it on the head
	_hat = _pivot(_body, Vector3(0, HAT_BASE, 0))
	if not Models.toy_has("nut|hat"):
		_build_hat(_hat, red, black, gold)
		for c in _hat.get_children():
			(c as Node3D).position.y -= HAT_BASE
	Models.bake_toy(_hat, "nut|hat")
	add_child(Models.contact_shadow(0.6))


## Blue trousers tucked into tall black boots with a gold cuff. Local to the hip pivot.
func _build_leg(leg: Node3D, blue: Material, black: Material, gold: Material) -> void:
	Models.add(leg, Models.lathe([Vector2(0, 0.03), Vector2(0.1, 0.02), Vector2(0.12, -0.05), Vector2(0.112, -0.25), Vector2(0.1, -0.42), Vector2(0, -0.42)], 14), blue, Vector3.ZERO)
	Models.add(leg, Models.lathe([Vector2(0, -0.76), Vector2(0.11, -0.76), Vector2(0.1, -0.6), Vector2(0.108, -0.45), Vector2(0.128, -0.37), Vector2(0.128, -0.37), Vector2(0.1, -0.365)], 14), black, Vector3.ZERO)
	Models.add(leg, Models.lathe([Vector2(0.124, -0.415), Vector2(0.136, -0.395), Vector2(0.136, -0.375), Vector2(0.124, -0.36)], 14), gold, Vector3.ZERO)
	Models.add(leg, Models.rbox(Vector3(0.21, 0.15, 0.38), 0.07), black, Vector3(0, -0.705, 0.07))


## The red coat: flared skirt, black belt, gold braid across the chest, epaulettes, and on
## his back the lever that works the jaw (he is a nutcracker, after all).
func _build_torso(b: Node3D, red: Material, black: Material, gold: Material) -> void:
	var braid := Models.char_mat(Color(0.95, 0.68, 0.18), 0.3, 0.7, 0.1)
	Models.add(b, Models.lathe([Vector2(0, 0.76), Vector2(0.42, 0.73), Vector2(0.42, 0.73), Vector2(0.44, 0.76), Vector2(0.372, 0.93)], 24), red, Vector3.ZERO)
	Models.add(b, Models.lathe([Vector2(0.43, 0.725), Vector2(0.455, 0.75), Vector2(0.43, 0.775)], 24), gold, Vector3.ZERO)
	Models.add(b, Models.lathe([Vector2(0.37, 0.9), Vector2(0.385, 0.91), Vector2(0.385, 0.985), Vector2(0.37, 0.995)], 24), black, Vector3.ZERO)
	Models.add(b, Models.rbox(Vector3(0.15, 0.12, 0.05), 0.02, 2), gold, Vector3(0, 0.947, 0.375))
	Models.add(b, Models.rbox(Vector3(0.08, 0.055, 0.06), 0.015, 2), black, Vector3(0, 0.947, 0.378))
	Models.add(b, Models.lathe([Vector2(0.368, 0.97), Vector2(0.345, 1.1), Vector2(0.335, 1.25), Vector2(0.36, 1.36), Vector2(0.366, 1.42), Vector2(0.31, 1.48), Vector2(0.19, 1.515), Vector2(0, 1.515)], 24), red, Vector3.ZERO)
	Models.add(b, Models.lathe([Vector2(0.19, 1.49), Vector2(0.225, 1.505), Vector2(0.225, 1.55), Vector2(0.19, 1.565)], 20), gold, Vector3.ZERO)
	# gold braid: three bars with a button at each end, and a strip down the middle
	Models.add(b, Models.rbox(Vector3(0.055, 0.42, 0.03), 0.012, 2), braid, Vector3(0, 1.2, 0.336), Vector3.ONE, Vector3(-0.03, 0, 0))
	for y in [1.07, 1.2, 1.33]:
		Models.add(b, Models.rbox(Vector3(0.34, 0.045, 0.035), 0.015, 2), braid, Vector3(0, y, 0.322))
		for sx in [-1, 1]:
			Models.add(b, Models.sphere(0.045), gold, Vector3(sx * 0.18, y, 0.305))
	for sx in [-1, 1]:
		# epaulette: a gold dome with a fringe hanging from its rim
		Models.add(b, Models.sphere(0.175), gold, Vector3(sx * 0.4, 1.475, 0), Vector3(1, 0.42, 1))
		Models.add(b, Models.lathe([Vector2(0.135, -0.11), Vector2(0.165, -0.11), Vector2(0.172, 0.0)], 14), braid, Vector3(sx * 0.4, 1.46, 0))
	# the lever on his back
	var wood := Models.char_mat(Color(0.42, 0.22, 0.1), 0.3)
	Models.add(b, Models.rbox(Vector3(0.1, 0.42, 0.075), 0.03, 2), wood, Vector3(0, 1.12, -0.375), Vector3.ONE, Vector3(-0.2, 0, 0))
	Models.add(b, Models.sphere(0.075), gold, Vector3(0, 0.91, -0.425))
	Models.add(b, Models.sphere(0.05), gold, Vector3(0, 1.33, -0.335))


func _build_arm(arm: Node3D, red: Material, white: Material, gold: Material) -> void:
	Models.add(arm, Models.sphere(0.118), red, Vector3.ZERO)
	Models.add(arm, Models.lathe([Vector2(0, 0.02), Vector2(0.1, 0.0), Vector2(0.09, -0.25), Vector2(0.1, -0.46), Vector2(0, -0.46)], 12), red, Vector3.ZERO)
	Models.add(arm, Models.lathe([Vector2(0.095, -0.41), Vector2(0.118, -0.425), Vector2(0.118, -0.52), Vector2(0.1, -0.535), Vector2(0, -0.535)], 12), gold, Vector3.ZERO)
	Models.add(arm, Models.sphere(0.105), white, Vector3(0, -0.63, 0), Vector3(0.9, 1.05, 1.0))
	Models.add(arm, Models.sphere(0.045), white, Vector3(0, -0.6, 0.09))


## A sanded wooden block of a head: white hair tied with a bow, fierce black brows and
## moustache, rosy cheeks and a row of teeth above the jaw.
func _build_head(b: Node3D, skin: Material, white: Material, black: Material) -> void:
	Models.add(b, Models.rbox(Vector3(0.5, 0.46, 0.46), 0.11), skin, Vector3(0, 1.79, 0))
	Models.add(b, Models.rbox(Vector3(0.56, 0.42, 0.26), 0.11), white, Vector3(0, 1.765, -0.165))
	Models.add(b, Models.rbox(Vector3(0.26, 0.3, 0.14), 0.06, 2), white, Vector3(0, 1.5, -0.275), Vector3.ONE, Vector3(0.15, 0, 0))
	for sx in [-1, 1]:
		Models.add(b, Models.sphere(0.13), white, Vector3(sx * 0.265, 1.72, -0.03), Vector3(0.7, 1.25, 1.0))
		Models.add(b, Models.sphere(0.06), black, Vector3(sx * 0.075, 1.635, -0.325), Vector3(1.4, 0.8, 0.5), Vector3(0, 0, sx * 0.4))
		# eyes: big and bright, with a highlight so they read as alive
		Models.add(b, Models.sphere(0.082), Models.char_mat(Color(1, 1, 1), 0.15), Vector3(sx * 0.118, 1.865, 0.212), Vector3(1, 1.1, 0.45))
		Models.add(b, Models.sphere(0.052), Models.char_mat(Color(0.2, 0.45, 0.95), 0.1), Vector3(sx * 0.118, 1.862, 0.236), Vector3(1, 1, 0.45))
		Models.add(b, Models.sphere(0.03), black, Vector3(sx * 0.118, 1.862, 0.252), Vector3(1, 1, 0.45))
		Models.add(b, Models.sphere(0.014), Models.mat(Color(1, 1, 1), 0.2, 0.0, 1.5), Vector3(sx * 0.118 + 0.02, 1.884, 0.264))
		Models.add(b, Models.rbox(Vector3(0.17, 0.05, 0.05), 0.02, 2), black, Vector3(sx * 0.122, 1.968, 0.222), Vector3.ONE, Vector3(0, 0, -sx * 0.22))
		Models.add(b, Models.sphere(0.06), Models.char_mat(Color(1.0, 0.48, 0.52), 0.55), Vector3(sx * 0.19, 1.755, 0.212), Vector3(1, 0.8, 0.3))
		# handlebar moustache
		Models.add(b, Models.sphere(0.085), black, Vector3(sx * 0.1, 1.708, 0.248), Vector3(1.5, 0.55, 0.6), Vector3(0, 0, sx * 0.3))
		Models.add(b, Models.sphere(0.045), black, Vector3(sx * 0.218, 1.75, 0.225))
	Models.add(b, Models.sphere(0.03), black, Vector3(0, 1.64, -0.335))
	Models.add(b, Models.sphere(0.064), Models.char_mat(Color(1.0, 0.7, 0.6), 0.35), Vector3(0, 1.79, 0.255))
	# the mouth: dark inside, a row of teeth along the top
	Models.add(b, Models.rbox(Vector3(0.32, 0.13, 0.03), 0.01, 2), Models.char_mat(Color(0.35, 0.03, 0.06), 0.5), Vector3(0, 1.585, 0.212))
	Models.add(b, Models.rbox(Vector3(0.29, 0.065, 0.04), 0.015, 2), Models.char_mat(Color(0.98, 0.98, 0.95), 0.2), Vector3(0, 1.628, 0.225))
	for x in [-0.072, 0.0, 0.072]:
		Models.add(b, Models.box(Vector3(0.01, 0.06, 0.045)), black, Vector3(x, 1.626, 0.226))


## Tall black shako, flared at the top, with gold bands, a badge and a red plume.
func _build_hat(hat: Node3D, red: Material, black: Material, gold: Material) -> void:
	Models.add(hat, Models.lathe([Vector2(0, 2.0), Vector2(0.255, 2.0), Vector2(0.255, 2.0), Vector2(0.262, 2.1), Vector2(0.3, 2.52), Vector2(0.3, 2.52), Vector2(0.0, 2.555)], 24), black, Vector3.ZERO)
	Models.add(hat, Models.lathe([Vector2(0.258, 1.995), Vector2(0.274, 2.01), Vector2(0.278, 2.09), Vector2(0.264, 2.105)], 24), gold, Vector3.ZERO)
	Models.add(hat, Models.lathe([Vector2(0.294, 2.465), Vector2(0.312, 2.485), Vector2(0.312, 2.52), Vector2(0.296, 2.54)], 24), gold, Vector3.ZERO)
	Models.add(hat, Models.cyl(0.29, 0.29, 0.03, 20), black, Vector3(0, 2.005, 0.11), Vector3(0.95, 1, 1.0))
	Models.add(hat, Models.sphere(0.09), gold, Vector3(0, 2.29, 0.275), Vector3(1, 1.25, 0.4))
	Models.add(hat, Models.sphere(0.036), Models.mat(Color(0.95, 0.1, 0.25), 0.15, 0.0, 1.0), Vector3(0, 2.29, 0.305))
	Models.add(hat, Models.sphere(0.055), gold, Vector3(0, 2.55, 0.1))
	Models.add(hat, Models.lathe([Vector2(0, 0), Vector2(0.06, 0.04), Vector2(0.115, 0.18), Vector2(0.085, 0.34), Vector2(0, 0.44)], 12), red, Vector3(0, 2.55, 0.1), Vector3.ONE, Vector3(0.12, 0, 0))


## Finale: the spell breaks, the shako becomes a golden crown and a royal cape appears.
func become_prince() -> void:
	_hat.visible = false
	_jaw.visible = false
	_build_human_head(_body)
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


## The young Drosselmeier under the wooden mask: a boy's face and brown hair that cover
## the Nutcracker's block head and white beard, and a lace jabot at the throat.
func _build_human_head(b: Node3D) -> void:
	var head := Node3D.new()
	b.add_child(head)
	var skin := Models.char_mat(Color(0.99, 0.84, 0.72), 0.55)
	var hair := Models.char_mat(Color(0.42, 0.25, 0.12), 0.6)
	var dark := Models.char_mat(Color(0.08, 0.06, 0.1), 0.2)
	Models.add(head, Models.rbox(Vector3(0.6, 0.58, 0.58), 0.22), skin, Vector3(0, 1.8, 0.02))
	Models.add(head, Models.rbox(Vector3(0.68, 0.36, 0.6), 0.16), hair, Vector3(0, 2.0, -0.05))
	Models.add(head, Models.rbox(Vector3(0.68, 0.7, 0.34), 0.15), hair, Vector3(0, 1.74, -0.2))
	Models.add(head, Models.sphere(0.14), hair, Vector3(0.14, 2.06, 0.24), Vector3(1.6, 0.6, 0.8), Vector3(0, 0, -0.25))
	for sx in [-1, 1]:
		Models.add(head, Models.sphere(0.05), dark, Vector3(sx * 0.125, 1.83, 0.3), Vector3(1, 1.25, 0.5))
		Models.add(head, Models.sphere(0.016), Models.mat(Color(1, 1, 1), 0.2, 0.0, 1.5), Vector3(sx * 0.125 + 0.02, 1.855, 0.325))
		Models.add(head, Models.sphere(0.06), Models.char_mat(Color(1.0, 0.55, 0.55), 0.6), Vector3(sx * 0.2, 1.71, 0.27), Vector3(1, 0.7, 0.3))
		Models.add(head, Models.rbox(Vector3(0.13, 0.03, 0.03), 0.012, 2), hair, Vector3(sx * 0.125, 1.93, 0.3), Vector3.ONE, Vector3(0, 0, sx * 0.12))
	Models.add(head, Models.sphere(0.04), Models.char_mat(Color(0.98, 0.76, 0.66), 0.5), Vector3(0, 1.76, 0.32))
	Models.add(head, Models.torus(0.05, 0.075), Models.char_mat(Color(0.75, 0.2, 0.25), 0.4), Vector3(0, 1.665, 0.285), Vector3(1.3, 1, 0.5), Vector3(PI / 2 - 0.5, 0, 0))
	for i in 3:
		Models.add(head, Models.sphere(0.12 - i * 0.02), Models.char_mat(Color(1, 1, 1), 0.5), Vector3(0, 1.47 - i * 0.1, 0.24 + i * 0.02), Vector3(1.4, 0.6, 0.5))
	Models.bake_toy(head)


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
