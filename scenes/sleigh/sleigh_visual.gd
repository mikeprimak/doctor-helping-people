class_name SleighVisual
extends Node3D
## The horse, the sled and the doctor (a woman with shoulder-length brown hair), built in code from rounded shapes. The sled is simulated as a towed
## thing on springs: it trails the hitch like a trailer (and fishtails when
## grip is low), leans out of turns, squats when the horse pulls, noses down
## under braking and bounces on landings and bumps. The horse leans and looks
## into turns, gallops under the reins and rears a little when they crack.
## Looks only: nothing here changes where the sleigh goes.

## Hitch to the middle of the runners. Shorter swings round faster.
const TOW_LENGTH := 2.0
const SWING_LIMIT := 1.05

var _horse: Node3D
var _sled: Node3D
var _head: Node3D
var _legs: Array[Node3D] = []
var _runner_mat: StandardMaterial3D
var _spray: CPUParticles3D
var _puff: CPUParticles3D
var _sparkle: CPUParticles3D
var _doctor: Node3D
var _scarf: Node3D
var _hair: Node3D
var _tail: Node3D
var _phase := 0.0
var _pitch := 0.0
var _swing := 0.0  ## sled yaw relative to the horse
var _swing_v := 0.0
var _roll := 0.0
var _roll_v := 0.0
var _squat := 0.0  ## sled pitch from pulling and braking
var _squat_v := 0.0
var _lift := 0.0  ## sled bounce
var _lift_v := 0.0
var _rear := 0.0  ## horse rearing
var _rear_v := 0.0
var _hop := 0.0
var _last_forward := 0.0
var _was_boosting := false


func _ready() -> void:
	var red := _mat(Color(0.78, 0.1, 0.12))
	red.roughness = 0.45
	var deep_red := _mat(Color(0.5, 0.06, 0.1))
	var gold := _mat(Color(1.0, 0.78, 0.25), 0.5)
	gold.metallic = 0.7
	gold.roughness = 0.3
	var chestnut := _mat(Color(0.55, 0.31, 0.15))
	var mane := _mat(Color(0.2, 0.11, 0.07))
	var cream := _mat(Color(0.96, 0.93, 0.86))
	var leather := _mat(Color(0.24, 0.14, 0.09))
	var green := _mat(Color(0.1, 0.38, 0.2))
	var coat := _mat(Color(0.13, 0.18, 0.36))
	var skin := _mat(Color(0.96, 0.78, 0.64))
	var black := _mat(Color(0.07, 0.07, 0.1))
	var hair := _mat(Color(0.4, 0.22, 0.1))
	var lamp_glow := _mat(Color(1.0, 0.8, 0.4), 3.0)
	_runner_mat = _mat(Color(0.72, 0.74, 0.8))
	_runner_mat.metallic = 0.8
	_runner_mat.roughness = 0.25
	var side_turn := Vector3(0, 0, PI / 2.0)  # lays a tube across the sleigh
	var long_turn := Vector3(PI / 2.0, 0, 0)  # lays a tube along it

	# --- The sled. It swings about the hitch point, just behind the horse. ---
	_sled = Node3D.new()
	_sled.position = Vector3(0, 0, -0.3)
	add_child(_sled)
	for x: float in [-0.66, 0.66]:
		# A steel runner that curls up and back over itself at the front.
		_box(_sled, Vector3(x, 0.05, 1.55), Vector3(0.09, 0.07, 2.5), _runner_mat)
		var curl := 0.3
		for i in 8:
			var a := (i + 0.5) / 8.0 * 2.9  # radians round the curl
			var piece := _box(_sled, Vector3(x, 0.05 + curl - cos(a) * curl, 0.3 - sin(a) * curl), Vector3(0.09, 0.07, 0.15), _runner_mat)
			piece.rotation.x = a
		for z: float in [0.75, 1.5, 2.25]:
			_tube(_sled, Vector3(x, 0.27, z), 0.035, 0.42, black)
		_box(_sled, Vector3(x, 0.48, 1.5), Vector3(0.07, 0.07, 1.9), black)
		# Shafts running forward to the horse.
		_tube(_sled, Vector3(x * 0.62, 1.0, -0.45), 0.03, 1.7, leather, long_turn)
		# The swooping side: low in the middle, high at the back, gold along the top.
		_box(_sled, Vector3(x * 1.09, 0.82, 1.45), Vector3(0.08, 0.62, 2.15), red)
		_pill(_sled, Vector3(x * 1.09, 1.14, 1.45), 0.07, 2.3, gold, long_turn)
		_ball(_sled, Vector3(x * 1.09, 1.14, 2.56), Vector3(0.24, 0.24, 0.24), gold)
		_ball(_sled, Vector3(x * 1.09, 1.14, 0.32), Vector3(0.24, 0.24, 0.24), gold)
	# The tub, the curved dash at the front and the tall back.
	_box(_sled, Vector3(0, 0.7, 1.45), Vector3(1.4, 0.42, 2.1), red)
	_box(_sled, Vector3(0, 0.5, 1.45), Vector3(1.3, 0.1, 1.9), deep_red)
	var dash := _box(_sled, Vector3(0, 1.0, 0.36), Vector3(1.44, 0.75, 0.12), red)
	dash.rotation.x = 0.3
	_tube(_sled, Vector3(0, 1.36, 0.22), 0.11, 1.5, gold, side_turn)
	var back := _box(_sled, Vector3(0, 1.22, 2.5), Vector3(1.44, 1.0, 0.12), red)
	back.rotation.x = -0.2
	_tube(_sled, Vector3(0, 1.72, 2.62), 0.11, 1.5, gold, side_turn)
	_box(_sled, Vector3(0, 0.93, 1.45), Vector3(1.5, 0.05, 2.14), gold)
	# A wreath on the back, with a bow.
	var wreath := TorusMesh.new()
	wreath.inner_radius = 0.2
	wreath.outer_radius = 0.34
	wreath.rings = 16
	wreath.ring_segments = 8
	var wreath_at := MeshInstance3D.new()
	wreath_at.mesh = wreath
	wreath_at.material_override = green
	wreath_at.position = Vector3(0, 1.22, 2.6)
	wreath_at.rotation.x = PI / 2.0 - 0.2
	_sled.add_child(wreath_at)
	_ball(_sled, Vector3(0, 1.5, 2.7), Vector3(0.2, 0.16, 0.1), red)
	for x: float in [-0.14, 0.14]:
		_ball(_sled, Vector3(x, 1.52, 2.7), Vector3(0.2, 0.2, 0.08), red)
	# The seat, and the doctor's bag beside him.
	_box(_sled, Vector3(0, 0.98, 1.85), Vector3(1.3, 0.16, 0.7), green)
	var seat_back := _box(_sled, Vector3(0, 1.35, 2.3), Vector3(1.3, 0.6, 0.14), green)
	seat_back.rotation.x = -0.2
	_box(_sled, Vector3(0.42, 1.2, 1.75), Vector3(0.36, 0.3, 0.5), leather)
	_pill(_sled, Vector3(0.42, 1.38, 1.75), 0.03, 0.34, gold, long_turn)
	_box(_sled, Vector3(0.42, 1.2, 1.49), Vector3(0.2, 0.2, 0.02), cream)
	_box(_sled, Vector3(0.42, 1.2, 1.475), Vector3(0.14, 0.045, 0.02), red)
	_box(_sled, Vector3(0.42, 1.2, 1.475), Vector3(0.045, 0.14, 0.02), red)
	# A rolled blanket and a present in the front.
	_pill(_sled, Vector3(-0.3, 1.0, 0.85), 0.14, 0.7, _mat(Color(0.2, 0.35, 0.7)), side_turn)
	_box(_sled, Vector3(0.3, 1.05, 0.85), Vector3(0.36, 0.3, 0.36), gold)
	_box(_sled, Vector3(0.3, 1.05, 0.85), Vector3(0.38, 0.32, 0.08), red)
	_box(_sled, Vector3(0.3, 1.05, 0.85), Vector3(0.08, 0.32, 0.38), red)
	# The lantern, hanging from a hooked pole: the sleigh's own light.
	_tube(_sled, Vector3(0.78, 1.55, 0.55), 0.03, 1.3, black)
	_tube(_sled, Vector3(0.68, 2.2, 0.55), 0.03, 0.26, black, side_turn)
	_tube(_sled, Vector3(0.58, 2.0, 0.55), 0.1, 0.24, lamp_glow)
	_tube(_sled, Vector3(0.58, 2.15, 0.55), 0.12, 0.05, black, Vector3.ZERO, 0.03)
	_tube(_sled, Vector3(0.58, 1.86, 0.55), 0.11, 0.04, black)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.58, 2.2, 0.55)
	lamp.light_color = Color(1.0, 0.82, 0.55)
	lamp.light_energy = 2.2
	lamp.omni_range = 16.0
	_sled.add_child(lamp)

	# --- The doctor, swaying on the seat. ---
	_doctor = Node3D.new()
	_doctor.position = Vector3(-0.12, 1.05, 1.85)
	_sled.add_child(_doctor)
	_pill(_doctor, Vector3(0, 0.42, 0), 0.27, 0.86, coat)
	for x: float in [-0.3, 0.3]:
		_pill(_doctor, Vector3(x, 0.5, -0.2), 0.085, 0.6, coat, Vector3(-1.1, 0, 0))
		_ball(_doctor, Vector3(x, 0.38, -0.46), Vector3(0.17, 0.17, 0.17), red)  # mittens on the reins
		_tube(_doctor, Vector3(x * 0.8, 0.42, -1.25), 0.012, 1.6, leather, Vector3(PI / 2.0 - 0.05, 0, 0))
	_ball(_doctor, Vector3(0, 1.0, 0), Vector3(0.4, 0.42, 0.4), skin)
	_ball(_doctor, Vector3(0, 0.98, -0.2), Vector3(0.08, 0.08, 0.1), _mat(Color(0.95, 0.6, 0.55)))
	_ball(_doctor, Vector3(0, 0.91, -0.18), Vector3(0.1, 0.04, 0.06), _mat(Color(0.85, 0.3, 0.35)))  # a smile
	for x: float in [-0.13, 0.13]:
		_ball(_doctor, Vector3(x, 0.95, -0.16), Vector3(0.09, 0.07, 0.05), _mat(Color(1.0, 0.62, 0.62)))  # rosy cheeks
	for x: float in [-0.08, 0.08]:
		_ball(_doctor, Vector3(x, 1.04, -0.18), Vector3(0.045, 0.055, 0.03), black)
	# Shoulder-length brown hair: round the head under the hat, a short lock
	# at each side, and a bob at the back that flutters out with speed.
	_ball(_doctor, Vector3(0, 1.03, 0.05), Vector3(0.47, 0.42, 0.44), hair)
	for x: float in [-0.2, 0.2]:
		_pill(_doctor, Vector3(x, 0.9, -0.04), 0.075, 0.3, hair)
	_hair = Node3D.new()
	_hair.position = Vector3(0, 1.02, 0.17)
	_doctor.add_child(_hair)
	_ball(_hair, Vector3(0, -0.14, 0.04), Vector3(0.48, 0.4, 0.2), hair)
	_tube(_doctor, Vector3(0, 1.2, 0), 0.3, 0.04, black)
	_tube(_doctor, Vector3(0, 1.4, 0), 0.19, 0.38, black, Vector3.ZERO, 0.2)
	_tube(_doctor, Vector3(0, 1.27, 0), 0.2, 0.08, red)
	_tube(_doctor, Vector3(0, 0.8, 0), 0.24, 0.12, red)  # scarf
	_scarf = Node3D.new()
	_scarf.position = Vector3(0.14, 0.8, 0.2)
	_doctor.add_child(_scarf)
	_box(_scarf, Vector3(0, -0.02, 0.28), Vector3(0.16, 0.04, 0.56), red)
	_box(_scarf, Vector3(0, -0.02, 0.6), Vector3(0.16, 0.04, 0.1), cream)

	# --- The horse. ---
	_horse = Node3D.new()
	_horse.position = Vector3(0, 0, -1.25)
	add_child(_horse)
	_pill(_horse, Vector3(0, 1.32, 0), 0.37, 1.6, chestnut, long_turn)
	_ball(_horse, Vector3(0, 1.36, -0.5), Vector3(0.8, 0.84, 0.8), chestnut)  # chest
	_ball(_horse, Vector3(0, 1.36, 0.5), Vector3(0.84, 0.86, 0.84), chestnut)  # rump
	_pill(_horse, Vector3(0, 1.84, -0.78), 0.2, 1.05, chestnut, Vector3(-0.62, 0, 0))  # neck
	for i in 6:
		_ball(_horse, Vector3(0, 2.26 - i * 0.14, -0.84 + i * 0.1), Vector3(0.14, 0.26, 0.24), mane)
	# A Christmas blanket under a harness with bells.
	_pill(_horse, Vector3(0, 1.33, 0.05), 0.385, 1.0, red, long_turn)
	for z: float in [-0.34, 0.44]:
		_tube(_horse, Vector3(0, 1.33, z), 0.395, 0.07, gold, long_turn)
	var collar := TorusMesh.new()
	collar.inner_radius = 0.3
	collar.outer_radius = 0.43
	collar.rings = 20
	collar.ring_segments = 8
	var collar_at := MeshInstance3D.new()
	collar_at.mesh = collar
	collar_at.material_override = leather
	collar_at.position = Vector3(0, 1.42, -0.62)
	collar_at.rotation.x = PI / 2.0 - 0.25
	_horse.add_child(collar_at)
	for i in 7:
		var a := (i - 3) * 0.42
		_ball(_horse, Vector3(sin(a) * 0.4, 1.44 + cos(a) * 0.38, -0.7 - cos(a) * 0.1), Vector3(0.11, 0.11, 0.11), gold)
	var tail := Node3D.new()
	tail.position = Vector3(0, 1.5, 0.86)
	tail.rotation.x = -0.55
	_horse.add_child(tail)
	_pill(tail, Vector3(0, -0.4, 0), 0.1, 0.9, mane)
	_ball(tail, Vector3(0, -0.8, 0), Vector3(0.26, 0.4, 0.26), mane)
	_tail = tail
	# The head: skull, muzzle, a white blaze, eyes, ears, forelock.
	_head = Node3D.new()
	_head.position = Vector3(0, 2.26, -1.05)
	_horse.add_child(_head)
	_ball(_head, Vector3(0, 0, -0.08), Vector3(0.36, 0.42, 0.56), chestnut)
	_ball(_head, Vector3(0, -0.14, -0.4), Vector3(0.27, 0.28, 0.44), chestnut)
	_ball(_head, Vector3(0, -0.17, -0.56), Vector3(0.24, 0.22, 0.2), _mat(Color(0.3, 0.18, 0.12)))
	_ball(_head, Vector3(0, 0.0, -0.28), Vector3(0.12, 0.3, 0.4), cream)
	for x: float in [-0.16, 0.16]:
		_ball(_head, Vector3(x, 0.05, -0.2), Vector3(0.08, 0.1, 0.1), black)
		_ball(_head, Vector3(x * 1.1, 0.07, -0.23), Vector3(0.03, 0.03, 0.03), cream)
		var ear := _tube(_head, Vector3(x * 0.75, 0.3, 0.06), 0.065, 0.24, chestnut, Vector3(0, 0, -x * 1.2), 0.0)
		ear.name = "Ear"
	_ball(_head, Vector3(0, 0.2, -0.12), Vector3(0.16, 0.14, 0.3), mane)
	_tube(_head, Vector3(0, -0.12, -0.36), 0.15, 0.04, leather, long_turn)  # noseband
	for at: Vector3 in [Vector3(-0.2, 0.98, -0.55), Vector3(0.2, 0.98, -0.55), Vector3(-0.2, 0.98, 0.55), Vector3(0.2, 0.98, 0.55)]:
		var hip := Node3D.new()
		hip.position = at
		_horse.add_child(hip)
		_pill(hip, Vector3(0, -0.2, 0), 0.105, 0.62, chestnut)
		_tube(hip, Vector3(0, -0.6, 0), 0.06, 0.42, chestnut, Vector3.ZERO, 0.075)
		_tube(hip, Vector3(0, -0.76, 0), 0.085, 0.16, cream, Vector3.ZERO, 0.065)  # white sock
		_tube(hip, Vector3(0, -0.9, 0), 0.1, 0.12, black, Vector3.ZERO, 0.085)
		_legs.append(hip)

	_spray = _particles(Vector3(0, 0.15, 2.4), 60, 0.7, Color(0.95, 0.97, 1.0), false)
	_spray.direction = Vector3(0, 0.6, 1)
	_spray.spread = 35.0
	_spray.initial_velocity_min = 2.0
	_spray.initial_velocity_max = 5.0
	_spray.emitting = false
	_puff = _particles(Vector3(0, 0.3, 0.5), 40, 0.6, Color(0.95, 0.97, 1.0), true)
	_puff.direction = Vector3.UP
	_puff.spread = 80.0
	_puff.initial_velocity_min = 3.0
	_puff.initial_velocity_max = 7.0
	_sparkle = _particles(Vector3(0, 0.15, 1.1), 24, 0.5, Color(1.0, 0.9, 0.5), false)
	_sparkle.direction = Vector3.UP
	_sparkle.spread = 60.0
	_sparkle.initial_velocity_min = 0.5
	_sparkle.initial_velocity_max = 1.5
	_sparkle.emitting = false

	# The spray and the sparkle come off the runners, so they ride on the sled.
	for p: CPUParticles3D in [_spray, _sparkle]:
		p.position.z += 0.3
		remove_child(p)
		_sled.add_child(p)

	var sleigh := get_parent() as Sleigh
	if sleigh != null:
		sleigh.bumped.connect(_on_thump)
		sleigh.landed.connect(_on_thump)
	Events.world_changed.connect(_on_world_changed)
	_apply_upgrades()


func animate(dt: float, sleigh: Sleigh) -> void:
	var speed := sleigh.speed()
	var forward := sleigh.forward_speed
	var grounded := sleigh.air_time < 0.08
	var gait := clampf(speed / 8.0, 0.0, 1.0)
	var pull := (forward - _last_forward) / dt
	_last_forward = forward

	# --- The horse -----------------------------------------------------------
	var gallop := 1.0 if sleigh.boosting else 0.0
	_phase += (speed * 0.9 + 0.2) * dt
	for i in _legs.size():
		# A trot swings the legs in diagonal pairs; a gallop front then back.
		var offset := (PI if (i == 1 or i == 2) else 0.0) if gallop < 0.5 else (0.0 if i < 2 else PI * 0.6)
		var swing := sin(_phase + offset) * (0.75 + 0.3 * gallop) * gait
		_legs[i].rotation.x = swing if grounded else lerpf(_legs[i].rotation.x, 0.6 if i < 2 else -0.6, 0.2)
	if sleigh.boosting and not _was_boosting:
		_rear_v += 3.2  # the reins crack: up she goes
	_was_boosting = sleigh.boosting
	_rear_v += (-70.0 * _rear - 9.0 * _rear_v) * dt
	_rear = clampf(_rear + _rear_v * dt, -0.1, 0.45)
	_hop = move_toward(_hop, 0.0, dt * 2.2)
	_horse.position.y = absf(sin(_phase)) * (0.09 + 0.1 * gallop) * gait + sin(_hop * PI) * 0.3
	var ease := 1.0 - exp(-7.0 * dt)
	_horse.rotation.x = _rear + sin(_phase * 2.0) * 0.04 * gallop * gait
	_horse.rotation.z = lerpf(_horse.rotation.z, -sleigh.steer * 0.16 * gait, ease)  # leans into the turn
	_horse.rotation.y = lerpf(_horse.rotation.y, -sleigh.steer * 0.22, ease)
	# A tired horse hangs its head; otherwise it looks where it is turning.
	_head.rotation.x = lerpf(_head.rotation.x, -0.55 if sleigh.tired else sin(_phase) * 0.08 * gait, 1.0 - exp(-5.0 * dt))
	_head.rotation.y = lerpf(_head.rotation.y, -sleigh.steer * 0.35, ease)

	# Nose up on ramps and going up in the air, down coming back to earth.
	var want_pitch := 0.0
	if speed > 0.5:
		want_pitch = clampf(atan2(sleigh.velocity.y, maxf(speed, 4.0)), -0.5, 0.5)
		if forward < 0.0:
			want_pitch = -want_pitch
	_pitch = lerpf(_pitch, want_pitch, 1.0 - exp(-10.0 * dt))
	rotation.x = _pitch

	# --- The towed sled ---------------------------------------------------------
	# It wants to trail straight behind wherever the hitch is going. How
	# quickly it gets there depends on how well the runners bite: on packed
	# snow it tracks, on ice and in a drift it swings wide and wags back.
	var bite := 12.0
	if not grounded:
		bite = 1.5
	elif sleigh.drifting:
		bite = 3.0
	elif sleigh.surface == &"ice":
		bite = 2.5
	elif sleigh.surface == &"powder":
		bite = 14.0
	var trail := atan2(-sleigh.side_speed, maxf(absf(forward), 2.0))
	var want_v := -(maxf(speed, 0.0) / TOW_LENGTH) * sin(_swing - trail) - sleigh.yaw_rate
	_swing_v = lerpf(_swing_v, want_v, 1.0 - exp(-bite * dt))
	_swing += _swing_v * dt
	if absf(_swing) > SWING_LIMIT:
		_swing = signf(_swing) * SWING_LIMIT
		_swing_v *= -0.35  # the shafts stop it and knock it back
	_sled.rotation.y = _swing

	# Lean: thrown outwards by the turn and by its own swinging.
	var thrown := forward * sleigh.yaw_rate * 0.5 + _swing_v * 2.2
	_roll_v += (-60.0 * _roll - 6.5 * _roll_v - thrown) * dt
	_roll = clampf(_roll + _roll_v * dt, -0.38, 0.38)
	# Squat: tail down when the horse pulls, nose down under braking.
	_squat_v += (-55.0 * _squat - 8.0 * _squat_v + clampf(pull, -30.0, 30.0) * 0.32) * dt
	_squat = clampf(_squat + _squat_v * dt, -0.2, 0.16)
	# Bounce, with a little chatter from the snow at speed.
	if grounded:
		_lift_v += randf_range(-1.0, 1.0) * speed * 0.035
	_lift_v += (-130.0 * _lift - 9.0 * _lift_v) * dt
	_lift = clampf(_lift + _lift_v * dt, -0.12, 0.7)
	_sled.rotation.z = _roll
	_sled.rotation.x = _squat
	_sled.position.y = maxf(_lift, -0.05)
	# The doctor is not strapped in.
	_doctor.rotation.z = lerpf(_doctor.rotation.z, -_roll * 1.6 - _swing_v * 0.12, 1.0 - exp(-9.0 * dt))
	_doctor.rotation.x = lerpf(_doctor.rotation.x, _squat * 2.0 + _lift_v * 0.05, 1.0 - exp(-9.0 * dt))

	# Scarf and tail stream out behind with speed.
	var stream := clampf(speed / 20.0, 0.0, 1.0)
	_scarf.rotation.x = lerpf(_scarf.rotation.x, 1.1 - stream * 1.05 + sin(_phase * 1.7) * 0.12 * stream, ease)
	_hair.rotation.x = lerpf(_hair.rotation.x, -(0.04 + stream * 0.5 + sin(_phase * 1.5) * 0.08 * stream), ease)
	_hair.rotation.z = lerpf(_hair.rotation.z, _roll * 1.2 + _swing_v * 0.1, ease)
	_scarf.rotation.y = lerpf(_scarf.rotation.y, _swing_v * 0.15 + sin(_phase * 1.1) * 0.2 * stream, ease)
	_tail.rotation.x = lerpf(_tail.rotation.x, -(0.45 + stream * 0.8 + sin(_phase * 1.3) * 0.15), ease)
	_tail.rotation.z = sin(_phase * 0.7) * 0.2

	_spray.emitting = grounded and (speed > 6.0 or (sleigh.drifting and speed > 3.0))
	_spray.initial_velocity_max = 5.0 + speed * 0.25 + (4.0 if sleigh.drifting else 0.0)


## Everything at rest (after a teleport).
func settle() -> void:
	_swing = 0.0
	_swing_v = 0.0
	_roll = 0.0
	_roll_v = 0.0
	_squat = 0.0
	_squat_v = 0.0
	_lift = 0.0
	_lift_v = 0.0
	_rear = 0.0
	_rear_v = 0.0
	_last_forward = 0.0


## A wall or a landing: the sled jumps, rocks and whips its tail.
func _on_thump(strength: float) -> void:
	var hit := clampf(strength / 12.0, 0.25, 1.0)
	_lift_v += 4.5 * hit
	_hop = 1.0
	var side := signf(_swing) if absf(_swing) > 0.05 else (1.0 if randf() > 0.5 else -1.0)
	_swing_v += side * 3.5 * hit
	_roll_v += -side * 2.5 * hit
	_puff.restart()
	_puff.emitting = true
	Sfx.play(&"fwump")


func _on_world_changed(_id: StringName, _tick: int) -> void:
	_apply_upgrades()


## Greta's sharpened runners shine and sparkle.
func _apply_upgrades() -> void:
	var sharp := GameState.has_change(&"sharp_runners")
	_sparkle.emitting = sharp
	_runner_mat.emission_enabled = sharp
	_runner_mat.emission = Color(0.7, 0.85, 1.0)
	_runner_mat.emission_energy_multiplier = 1.5


## A ball, or an egg: `size` is its width, height and depth.
func _ball(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 20
	mesh.rings = 10
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.scale = size
	mi.material_override = mat
	parent.add_child(mi)
	return mi


## A round-ended sausage, upright unless turned. `length` is end to end.
func _pill(parent: Node3D, at: Vector3, radius: float, length: float, mat: Material, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = maxf(length, radius * 2.0)
	mesh.radial_segments = 20
	mesh.rings = 6
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.rotation = turn
	mi.material_override = mat
	parent.add_child(mi)
	return mi


## A flat-ended tube, upright unless turned. A different `top` radius makes
## it a cone or a taper.
func _tube(parent: Node3D, at: Vector3, radius: float, length: float, mat: Material, turn: Vector3 = Vector3.ZERO,
		top: float = -1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top < 0.0 else top
	mesh.height = length
	mesh.radial_segments = 20
	mesh.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.rotation = turn
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _box(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _mat(color: Color, glow: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


func _particles(at: Vector3, amount: int, life: float, color: Color, one_shot: bool) -> CPUParticles3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.09
	mesh.height = 0.18
	mesh.radial_segments = 6
	mesh.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mesh.material = mat
	var p := CPUParticles3D.new()
	p.mesh = mesh
	p.position = at
	p.amount = amount
	p.lifetime = life
	p.one_shot = one_shot
	p.explosiveness = 0.9 if one_shot else 0.0
	p.emitting = false
	p.gravity = Vector3(0, -9.0, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	add_child(p)
	return p
