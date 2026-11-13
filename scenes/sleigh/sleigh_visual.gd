class_name SleighVisual
extends Node3D
## Greybox horse and sleigh, built from boxes, with code-driven animation:
## trotting legs, a sled that fishtails in a drift, tilt on ramps and in the
## air, snow spray, and a lantern. Visual only; nothing here affects the run.

var _horse: Node3D
var _sled: Node3D
var _head: Node3D
var _legs: Array[Node3D] = []
var _runner_mat: StandardMaterial3D
var _spray: CPUParticles3D
var _puff: CPUParticles3D
var _sparkle: CPUParticles3D
var _phase := 0.0
var _pitch := 0.0
var _slip := 0.0
var _bounce := 0.0


func _ready() -> void:
	var red := _mat(Color(0.75, 0.12, 0.12))
	var gold := _mat(Color(0.95, 0.75, 0.25), 0.6)
	var brown := _mat(Color(0.42, 0.26, 0.15))
	var dark := _mat(Color(0.16, 0.12, 0.1))
	var coat := _mat(Color(0.14, 0.2, 0.36))
	var skin := _mat(Color(0.95, 0.78, 0.65))
	_runner_mat = _mat(Color(0.6, 0.62, 0.68))
	_runner_mat.metallic = 0.6
	_runner_mat.roughness = 0.35

	# The sled swings about the hitch point, just behind the horse.
	_sled = Node3D.new()
	_sled.position = Vector3(0, 0, -0.3)
	add_child(_sled)
	for x: float in [-0.62, 0.62]:
		_box(_sled, Vector3(x, 0.08, 1.4), Vector3(0.12, 0.12, 2.7), _runner_mat)
		_box(_sled, Vector3(x, 0.3, 0.7), Vector3(0.08, 0.4, 0.08), dark)
		_box(_sled, Vector3(x, 0.3, 2.0), Vector3(0.08, 0.4, 0.08), dark)
		_box(_sled, Vector3(x * 0.6, 0.95, -0.35), Vector3(0.06, 0.06, 1.5), dark)  # shafts
	_box(_sled, Vector3(0, 0.75, 1.4), Vector3(1.45, 0.55, 2.1), red)
	_box(_sled, Vector3(0, 1.3, 2.38), Vector3(1.45, 0.7, 0.16), red)
	_box(_sled, Vector3(0, 1.08, 0.38), Vector3(1.45, 0.35, 0.14), red)
	_box(_sled, Vector3(0, 1.04, 1.4), Vector3(1.5, 0.06, 2.14), gold)
	# The doctor, with a top hat.
	_box(_sled, Vector3(0, 1.4, 1.75), Vector3(0.55, 0.75, 0.4), coat)
	_box(_sled, Vector3(0, 1.95, 1.75), Vector3(0.3, 0.3, 0.3), skin)
	_box(_sled, Vector3(0, 2.14, 1.75), Vector3(0.44, 0.05, 0.44), dark)
	_box(_sled, Vector3(0, 2.32, 1.75), Vector3(0.3, 0.32, 0.3), dark)
	_box(_sled, Vector3(0.32, 1.25, 1.2), Vector3(0.3, 0.26, 0.4), brown)  # the bag
	# Lantern on a pole: the sleigh's own light.
	_box(_sled, Vector3(0.72, 1.5, 0.5), Vector3(0.05, 1.0, 0.05), dark)
	_box(_sled, Vector3(0.72, 2.05, 0.5), Vector3(0.2, 0.26, 0.2), _mat(Color(1.0, 0.8, 0.4), 3.0))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.72, 2.3, 0.5)
	lamp.light_color = Color(1.0, 0.82, 0.55)
	lamp.light_energy = 2.2
	lamp.omni_range = 16.0
	_sled.add_child(lamp)

	_horse = Node3D.new()
	_horse.position = Vector3(0, 0, -1.25)
	add_child(_horse)
	_box(_horse, Vector3(0, 1.3, 0), Vector3(0.62, 0.7, 1.5), brown)
	var neck := _box(_horse, Vector3(0, 1.8, -0.75), Vector3(0.34, 0.85, 0.4), brown)
	neck.rotation.x = -0.5
	_head = Node3D.new()
	_head.position = Vector3(0, 2.15, -0.95)
	_horse.add_child(_head)
	_box(_head, Vector3(0, 0, -0.22), Vector3(0.3, 0.34, 0.7), brown)
	_box(_head, Vector3(0, 0.24, 0.02), Vector3(0.3, 0.16, 0.1), dark)  # ears
	_box(_horse, Vector3(0, 1.72, -0.5), Vector3(0.1, 0.7, 0.5), dark)  # mane
	var tail := _box(_horse, Vector3(0, 1.25, 0.85), Vector3(0.14, 0.7, 0.14), dark)
	tail.rotation.x = 0.5
	_box(_horse, Vector3(0, 1.5, -0.1), Vector3(0.66, 0.1, 0.3), red)  # harness
	_box(_horse, Vector3(0, 1.62, -0.1), Vector3(0.12, 0.12, 0.12), gold)  # bell
	for at: Vector3 in [Vector3(-0.2, 0.98, -0.55), Vector3(0.2, 0.98, -0.55), Vector3(-0.2, 0.98, 0.55), Vector3(0.2, 0.98, 0.55)]:
		var hip := Node3D.new()
		hip.position = at
		_horse.add_child(hip)
		_box(hip, Vector3(0, -0.47, 0), Vector3(0.16, 0.95, 0.16), brown)
		_box(hip, Vector3(0, -0.92, 0), Vector3(0.18, 0.1, 0.2), dark)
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

	var sleigh := get_parent() as Sleigh
	if sleigh != null:
		sleigh.bumped.connect(_on_thump)
		sleigh.landed.connect(_on_thump)
	Events.world_changed.connect(_on_world_changed)
	_apply_upgrades()


func animate(dt: float, sleigh: Sleigh) -> void:
	var speed := sleigh.speed()
	var grounded := sleigh.air_time < 0.08
	var gait := clampf(speed / 8.0, 0.0, 1.0)
	_phase += (speed * 0.9 + 0.2) * dt
	for i in _legs.size():
		var offset := PI if (i == 1 or i == 2) else 0.0
		var swing := sin(_phase + offset) * 0.75 * gait
		_legs[i].rotation.x = swing if grounded else lerpf(_legs[i].rotation.x, 0.6 if i < 2 else -0.6, 0.2)
	_horse.position.y = absf(sin(_phase)) * 0.09 * gait
	# A tired horse hangs its head.
	_head.rotation.x = lerpf(_head.rotation.x, -0.55 if sleigh.tired else 0.0, 1.0 - exp(-5.0 * dt))

	# Nose up on ramps and going up in the air, down coming back to earth.
	var want_pitch := 0.0
	if speed > 0.5:
		want_pitch = clampf(atan2(sleigh.velocity.y, maxf(speed, 4.0)), -0.5, 0.5)
		if sleigh.forward_speed < 0.0:
			want_pitch = -want_pitch
	_pitch = lerpf(_pitch, want_pitch, 1.0 - exp(-10.0 * dt))
	_bounce = move_toward(_bounce, 0.0, dt * 1.6)
	rotation.x = _pitch
	position.y = sin(_bounce * PI) * 0.25

	# The sled swings wide of the horse when sliding sideways.
	var want_slip := 0.0
	if speed > 2.0:
		want_slip = clampf(atan2(sleigh.side_speed, maxf(absf(sleigh.forward_speed), 3.0)), -0.6, 0.6)
	_slip = lerpf(_slip, want_slip, 1.0 - exp(-8.0 * dt))
	_sled.rotation.y = _slip
	_sled.rotation.z = -_slip * 0.25

	_spray.emitting = grounded and (speed > 6.0 or (sleigh.drifting and speed > 3.0))
	_spray.initial_velocity_max = 5.0 + speed * 0.25 + (4.0 if sleigh.drifting else 0.0)


func _on_thump(_strength: float) -> void:
	_bounce = 1.0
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
