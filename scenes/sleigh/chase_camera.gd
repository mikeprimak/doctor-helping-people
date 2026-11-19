class_name ChaseCamera
extends Node3D
## Third-person chase camera (design doc §3.8): a spring arm behind and above
## the sleigh, so buildings never get between the camera and the sleigh. It
## follows the direction of travel, widens its view with speed, can be swung
## with the right stick, and snaps back behind on camera_reset. Camera only:
## it runs per rendered frame and never affects the run.

@export var distance := 9.0
@export var pitch_degrees := -20.0
@export var look_height := 1.8
@export var follow := 12.0
@export var turn := 3.5
## How far the camera draws; the haze has swallowed everything by then.
const VIEW_DISTANCE := 300.0

@export var base_fov := 68.0
@export var speed_fov := 14.0
## How far ahead of the sleigh the camera aims, in seconds of travel.
@export var look_ahead := 0.18
@export var orbit_speed := 2.4
## Seconds without camera input before it drifts back behind the sleigh.
@export var recenter_delay := 1.5

var target: Sleigh
var camera: Camera3D

var _arm: SpringArm3D
var _yaw := 0.0
var _orbit := 0.0
var _idle := 0.0
var _focus := Vector3.ZERO
var _started := false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	_arm = SpringArm3D.new()
	var probe := SphereShape3D.new()
	probe.radius = 0.35
	_arm.shape = probe
	_arm.collision_mask = 1
	_arm.spring_length = distance
	_arm.margin = 0.2
	add_child(_arm)
	camera = Camera3D.new()
	camera.fov = base_fov
	camera.far = VIEW_DISTANCE
	_arm.add_child(camera)
	camera.make_current()


func snap_behind() -> void:
	_started = false
	_orbit = 0.0


func _process(dt: float) -> void:
	if target == null:
		return
	var t := target.get_global_transform_interpolated()
	var f := -t.basis.z
	var flat_f := Vector2(f.x, f.z)
	var vel := target.velocity
	var flat_v := Vector2(vel.x, vel.z)

	# Heading: where the sleigh is going if it is moving forwards, otherwise
	# where it points (so a drift shows the slide, and reversing does not spin).
	var heading := flat_f
	if flat_v.length() > 4.0 and flat_v.dot(flat_f) > 0.0:
		heading = flat_v.normalized().lerp(flat_f, 0.35)
	var want_yaw := atan2(-heading.x, -heading.y)

	if Input.is_action_just_pressed(&"camera_reset"):
		snap_behind()
	var orbit_in := Input.get_action_strength(&"camera_right") - Input.get_action_strength(&"camera_left")
	if absf(orbit_in) > 0.05:
		_orbit = clampf(_orbit - orbit_in * orbit_speed * dt, -PI, PI)
		_idle = 0.0
	else:
		_idle += dt
		if _idle > recenter_delay:
			_orbit = lerpf(_orbit, 0.0, 1.0 - exp(-3.0 * dt))

	var aim := t.origin + Vector3(vel.x, 0.0, vel.z) * look_ahead
	if not _started:
		_started = true
		_yaw = want_yaw
		_focus = aim
	_yaw = lerp_angle(_yaw, want_yaw, 1.0 - exp(-turn * dt))
	_focus = _focus.lerp(aim, 1.0 - exp(-follow * dt))

	global_position = _focus + Vector3.UP * look_height
	rotation = Vector3(deg_to_rad(pitch_degrees), _yaw + _orbit, 0.0)
	_arm.spring_length = distance

	var speed_t := clampf(flat_v.length() / 28.0, 0.0, 1.0)
	camera.fov = lerpf(camera.fov, base_fov + speed_fov * speed_t, 1.0 - exp(-4.0 * dt))
