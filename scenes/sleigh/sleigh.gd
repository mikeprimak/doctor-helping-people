class_name Sleigh
extends CharacterBody3D
## The doctor's horse-drawn sleigh. The horse is what the player drives: an
## easy, forgiving arcade controller. The sled behind it is towed, and swings,
## leans and bounces on its own (see SleighVisual), so the pair looks and
## feels like a loose physical thing without ever being hard to steer.
## Tuning values are the exported variables below.

signal bumped(strength: float)
signal landed(strength: float)

@export_group("Speed")
@export var cruise_speed := 20.0
@export var boost_speed := 28.0
@export var acceleration := 10.0
@export var boost_acceleration := 16.0
@export var brake_deceleration := 25.0
## Slowing down with nothing held.
@export var coast_deceleration := 3.0
## Slowing back to top speed after a boost ends or on leaving ice.
@export var overspeed_deceleration := 6.0
@export var reverse_speed := 6.0
@export var reverse_acceleration := 8.0

@export_group("Steering")
@export var steer_rate_low := 1.9
@export var steer_rate_high := 1.15
## Turn-rate multiplier while drifting.
@export var drift_steer_boost := 1.35
## How fast the steering eases in when a turn key is pressed (per second).
## Low is gentle: a tap is a nudge, a hold builds to a full turn.
@export var steer_smoothing := 4.0
## How fast it lets go again when the key is released.
@export var steer_release := 9.0
## Share of the turn rate the horse still has standing still, so it can turn
## on the spot and away from a wall it is nose-first against.
@export var steer_standing := 0.7
## Speed at which steering reaches full strength.
@export var steer_full_speed := 4.0
## Share of steering left while airborne.
@export var air_steer := 0.3

@export_group("Grip")
@export var grip_road := 6.0
@export var grip_drift := 1.8
@export var grip_ice := 0.8
@export var grip_powder := 9.0

@export_group("Surfaces")
@export var powder_speed_mult := 0.7
@export var ice_speed_mult := 1.15
## Share of braking and acceleration left on ice.
@export var ice_traction := 0.45

@export_group("Stamina")
@export var stamina_max := 100.0
@export var stamina_drain := 25.0
@export var stamina_regen := 15.0
## Regen multiplier when moving slowly or stopped.
@export var slow_regen_mult := 2.0
@export var slow_regen_speed := 5.0
## A tired horse cannot boost again until stamina is back to this.
@export var tired_recover := 25.0

@export_group("Air and bumps")
@export var gravity := 20.0
## Share of the into-the-wall speed that comes back out.
@export var bounce := 0.45
## Share of speed kept after a bump.
@export var bump_speed_keep := 0.8
## Slower touches than this just slide along the wall.
@export var bump_min_speed := 2.5

## func(pos: Vector3) -> StringName, one of &"road", &"powder", &"ice".
var surface_query: Callable
var control_enabled := true

var stamina := 100.0
var tired := false
var boosting := false
var drifting := false
var surface: StringName = &"road"
var air_time := 0.0
var steer := 0.0
var forward_speed := 0.0
var side_speed := 0.0
var yaw_rate := 0.0  ## radians per second, for the towed sled

var _hv := Vector3.ZERO  ## horizontal velocity; the vertical part is derived
var _vy := 0.0
var _visual: SleighVisual


func _ready() -> void:
	add_to_group(&"sleigh")
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.4
	floor_max_angle = deg_to_rad(46.0)
	stamina = stamina_max

	# One capsule lying along the sleigh: smooth against walls and corners.
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.9
	capsule.height = 4.2
	var col := CollisionShape3D.new()
	col.shape = capsule
	col.position = Vector3(0, 0.95, 0)
	col.rotation.x = PI / 2.0
	add_child(col)

	_visual = SleighVisual.new()
	_visual.name = "Visual"
	add_child(_visual)
	Events.refill_ring_entered.connect(refill_stamina)


func speed() -> float:
	return _hv.length()


func refill_stamina() -> void:
	stamina = stamina_max
	tired = false


## Put the sleigh somewhere, at rest.
func teleport(at: Vector3, yaw: float) -> void:
	global_position = at
	rotation = Vector3(0, yaw, 0)
	_hv = Vector3.ZERO
	_vy = 0.0
	velocity = Vector3.ZERO
	forward_speed = 0.0
	side_speed = 0.0
	steer = 0.0
	yaw_rate = 0.0
	if _visual != null:
		_visual.settle()
	reset_physics_interpolation()


func _physics_process(dt: float) -> void:
	var throttle := 0.0
	var brake := 0.0
	var steer_in := 0.0
	var want_boost := false
	var want_drift := false
	if control_enabled:
		throttle = Input.get_action_strength(&"accelerate")
		brake = Input.get_action_strength(&"brake")
		steer_in = Input.get_action_strength(&"steer_right") - Input.get_action_strength(&"steer_left")
		want_boost = Input.is_action_pressed(&"boost")
		want_drift = Input.is_action_pressed(&"drift")
	# Easing in is slow (gentle), letting go and reversing the turn are quick.
	var easing := steer_smoothing if absf(steer_in) > absf(steer) and steer_in * steer >= 0.0 else steer_release
	steer = move_toward(steer, steer_in, easing * dt)

	var grounded := is_on_floor()
	if grounded:
		surface = surface_query.call(global_position) if surface_query.is_valid() else &"road"

	# Stamina. Cracking the reins also means "go".
	boosting = want_boost and not tired and stamina > 0.0 and brake <= 0.0
	if boosting:
		throttle = 1.0
		stamina = maxf(stamina - stamina_drain * dt, 0.0)
		if stamina <= 0.0:
			tired = true
	else:
		var regen := stamina_regen
		if _hv.length() < slow_regen_speed:
			regen *= slow_regen_mult
		stamina = minf(stamina + regen * dt, stamina_max)
		if tired and stamina >= tired_recover:
			tired = false

	# Surface.
	var top_mult := GameState.speed_mult
	var grip := grip_road
	var traction := 1.0
	match surface:
		&"powder":
			top_mult *= powder_speed_mult
			grip = grip_powder
		&"ice":
			top_mult *= ice_speed_mult
			grip = grip_ice + GameState.ice_grip_bonus
			traction = ice_traction
	drifting = want_drift and grounded and _hv.length() > 3.0
	if drifting:
		grip = minf(grip, grip_drift)

	# Steering turns the sleigh; the velocity only follows as fast as grip allows.
	var rate := lerpf(steer_rate_low, steer_rate_high, clampf(absf(forward_speed) / cruise_speed, 0.0, 1.0))
	if drifting:
		rate *= drift_steer_boost
	var authority := lerpf(steer_standing, 1.0, clampf(_hv.length() / steer_full_speed, 0.0, 1.0))
	if not grounded:
		authority *= air_steer
	var travel_sign := -1.0 if forward_speed < -0.5 else 1.0
	yaw_rate = -steer * rate * authority * travel_sign
	rotate_y(yaw_rate * dt)

	var fwd := -global_transform.basis.z
	var right := global_transform.basis.x
	var f := _hv.dot(fwd)
	var l := _hv.dot(right)
	if grounded:
		var top := (boost_speed if boosting else cruise_speed) * top_mult
		if brake > 0.0:
			if f > 0.5:
				f = move_toward(f, 0.0, brake_deceleration * traction * brake * dt)
			else:
				f = move_toward(f, -reverse_speed, reverse_acceleration * traction * brake * dt)
		elif throttle > 0.0:
			if f < 0.0:
				f = move_toward(f, 0.0, brake_deceleration * traction * throttle * dt)
			elif f < top:
				var accel := boost_acceleration if boosting else acceleration
				f = minf(f + accel * traction * throttle * dt, top)
		else:
			f = move_toward(f, 0.0, coast_deceleration * dt)
		if f > top:
			f = move_toward(f, top, overspeed_deceleration * dt)
		l *= exp(-grip * dt)
	_hv = fwd * f + right * l
	forward_speed = f
	side_speed = l

	# Vertical: follow the floor while on it, fall when not. Riding up a ramp
	# leaves the sleigh with upward speed at the top, which is the jump.
	if grounded:
		var n := get_floor_normal()
		_vy = -(_hv.x * n.x + _hv.z * n.z) / n.y if n.y > 0.1 else 0.0
		velocity = _hv + Vector3.UP * _vy - n * 1.0  # the last term keeps it pressed to the floor
	else:
		_vy -= gravity * dt
		velocity = _hv + Vector3.UP * _vy

	move_and_slide()

	# Walls: bounce off, lose a little speed, never stop dead.
	for i in get_slide_collision_count():
		var n := get_slide_collision(i).get_normal()
		if n.y > 0.5:
			continue
		var flat := Vector3(n.x, 0.0, n.z)
		if flat.length() < 0.01:
			continue
		flat = flat.normalized()
		var into := _hv.dot(flat)
		if into >= 0.0:
			continue
		if -into > bump_min_speed:
			_hv -= flat * into * (1.0 + bounce)
			_hv *= bump_speed_keep
			bumped.emit(-into)
		else:
			_hv -= flat * into

	if is_on_floor():
		if air_time > 0.2:
			landed.emit(absf(_vy))
		air_time = 0.0
	else:
		air_time += dt

	_visual.animate(dt, self)
