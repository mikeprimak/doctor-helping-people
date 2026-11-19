class_name Townsfolk
extends Node3D
## Everyone in town who is not poorly: people strolling the pavements, dogs
## that chase the sleigh, cats that bolt, horses in the farm paddock. All
## paper cut-outs like the patients, but smaller, with no glowing circle and
## not on the map, so they never look like someone who needs help.
##
## Nothing here is solid and nothing here matters to the game: the sleigh
## drives straight through them (they hop out of the way). One node runs
## them all, and only the ones near the camera do anything at all.

enum Kind { PERSON, DOG, CAT, HORSE }
enum State { IDLE, WALK, WAVE, DODGE, CHASE, RETURN, BOLT }

## Everyone looks different: looks are tf_00, tf_01... (art/townsfolk/), each
## used once. The twins (twin_*) are the only pairs that match.
const TWINS: Array[StringName] = [&"twin_girls", &"twin_boys"]
const DOGS: Array[StringName] = [&"dog_brown", &"dog_spotty"]
const CATS: Array[StringName] = [&"cat_ginger", &"cat_grey"]
const HORSES: Array[StringName] = [&"horse_chestnut", &"horse_grey"]

const PERSON_HEIGHT := 2.3  ## a grown-up; children's pictures are drawn shorter
const DOG_HEIGHT := 1.0
const CAT_HEIGHT := 0.75
const HORSE_HEIGHT := 2.7
const AWAKE := 150.0  ## m from the camera: beyond this they are hidden and still
const WAVE_RANGE := 14.0
const DODGE_RANGE := 3.2
const CHASE_RANGE := 22.0
const BOLT_RANGE := 9.0


class Critter:
	var kind: int
	var look: StringName
	var sprite: Sprite3D
	var pos: Vector3
	var home: Vector3
	var a: Vector3  ## walk / wander end points (a == b stands still)
	var b: Vector3
	var target: Vector3
	var state := State.IDLE
	var timer := 0.0
	var cool := 0.0  ## seconds before reacting to the sleigh again
	var phase := 0.0
	var vel := Vector3.ZERO
	var running := false
	var waving := false
	var face_left := false
	var bark := 0.0


var _all: Array[Critter] = []
var _sleigh: Node3D
var _sleigh_prev := Vector3.ZERO
var _sleigh_vel := Vector3.ZERO
var _rng := RandomNumberGenerator.new()
var _looks: Array[StringName] = []  ## unused looks, shuffled


func _ready() -> void:
	_rng.seed = 2412
	var i := 0
	while Art.townsfolk(StringName("tf_%02d" % i), false) != null:
		_looks.append(StringName("tf_%02d" % i))
		i += 1
	# Shuffle (seeded), so neighbours are not all drawn from the same batch.
	for k in range(_looks.size() - 1, 0, -1):
		var j := _rng.randi_range(0, k)
		var t := _looks[k]
		_looks[k] = _looks[j]
		_looks[j] = t


## How many people can still be added without anyone repeating.
func looks_left() -> int:
	return _looks.size()


## A person standing at `at`, or walking up and down to `to`. Does nothing
## once every look has been used, so nobody is ever doubled.
func add_person(at: Vector2, to: Vector2 = at) -> void:
	if _looks.is_empty():
		return
	var c := _add(Kind.PERSON, _looks.pop_back(), at)
	c.b = Vector3(to.x, 0, to.y)
	c.target = c.b
	c.state = State.IDLE if at == to else State.WALK


## A pair of twins standing side by side.
func add_twins(at: Vector2, which: int) -> void:
	var look := TWINS[which % TWINS.size()]
	_add(Kind.PERSON, look, at)
	_add(Kind.PERSON, look, at + Vector2(1.0, 0.3))


func add_dog(at: Vector2) -> void:
	_add(Kind.DOG, DOGS[_rng.randi() % DOGS.size()], at)


func add_cat(at: Vector2) -> void:
	_add(Kind.CAT, CATS[_rng.randi() % CATS.size()], at)


## A horse wandering a paddock, the rectangle centre ± half.
func add_horse(center: Vector2, half: Vector2) -> void:
	var at := center + Vector2(_rng.randf_range(-half.x, half.x), _rng.randf_range(-half.y, half.y))
	var c := _add(Kind.HORSE, HORSES[_all.size() % HORSES.size()], at)
	c.a = Vector3(center.x - half.x, 0, center.y - half.y)
	c.b = Vector3(center.x + half.x, 0, center.y + half.y)
	c.timer = _rng.randf_range(1.0, 6.0)


func _add(kind: int, look: StringName, at: Vector2) -> Critter:
	var c := Critter.new()
	c.kind = kind
	c.look = look
	c.pos = Vector3(at.x, 0, at.y)
	c.home = c.pos
	c.a = c.pos
	c.b = c.pos
	c.target = c.pos
	c.phase = _rng.randf() * TAU
	c.timer = _rng.randf_range(0.5, 4.0)
	var s := Sprite3D.new()
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.shaded = false
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.visibility_range_end = AWAKE
	s.position = c.pos
	add_child(s)
	c.sprite = s
	_all.append(c)
	_dress(c)
	return c


## Picks the picture for the critter's state and keeps its feet on the ground.
func _dress(c: Critter) -> void:
	var tex: Texture2D
	var height: float
	match c.kind:
		Kind.PERSON:
			tex = Art.townsfolk(c.look, c.waving)
			height = PERSON_HEIGHT
		Kind.DOG:
			tex = Art.animal(c.look, c.running)
			height = DOG_HEIGHT
		Kind.CAT:
			tex = Art.animal(c.look, c.running)
			height = CAT_HEIGHT
		_:
			tex = Art.animal(c.look)
			height = HORSE_HEIGHT
	if tex == null:
		c.sprite.visible = false
		return
	var s := c.sprite
	s.texture = tex
	# Townsfolk pictures share one canvas height, so children come out shorter.
	s.pixel_size = height / tex.get_height()
	s.offset = Vector2(0, tex.get_height() * 0.5)


func _process(dt: float) -> void:
	if _sleigh == null or not is_instance_valid(_sleigh):
		_sleigh = get_tree().get_first_node_in_group(&"sleigh") as Node3D
		if _sleigh == null:
			return
		_sleigh_prev = _sleigh.global_position
	var sp := _sleigh.global_position
	if sp.distance_to(_sleigh_prev) > 5.0:
		_sleigh_vel = Vector3.ZERO  # teleported (a new run, or a dev jump), not driven
	elif dt > 0.0:
		_sleigh_vel = _sleigh_vel.lerp((sp - _sleigh_prev) / dt, minf(1.0, dt * 8.0))
	_sleigh_prev = sp
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	var right := cam.global_transform.basis.x
	var sleigh_speed := Vector2(_sleigh_vel.x, _sleigh_vel.z).length()
	var flat_sleigh := Vector3(sp.x, 0, sp.z)
	for c in _all:
		var dx := c.pos.x - eye.x
		var dz := c.pos.z - eye.z
		if dx * dx + dz * dz > AWAKE * AWAKE:
			continue  # hidden by its visibility range; leave it be
		var to_sleigh := flat_sleigh - c.pos
		var d := to_sleigh.length()
		c.cool = maxf(0.0, c.cool - dt)
		c.phase += dt
		match c.kind:
			Kind.PERSON:
				_person(c, dt, d, to_sleigh, sleigh_speed)
			Kind.DOG:
				_dog(c, dt, d, sp, sleigh_speed)
			Kind.CAT:
				_cat(c, dt, d, to_sleigh)
			Kind.HORSE:
				_horse(c, dt)
		# Side-on animals face the way they move, as the camera sees it.
		if c.kind != Kind.PERSON and c.vel.length_squared() > 0.04:
			c.face_left = c.vel.dot(right) < 0.0
		c.sprite.flip_h = c.face_left
		c.sprite.position.x = c.pos.x
		c.sprite.position.z = c.pos.z


func _person(c: Critter, dt: float, d: float, to_sleigh: Vector3, sleigh_speed: float) -> void:
	var s := c.sprite
	if c.state != State.DODGE and d < DODGE_RANGE:
		# Coming right at them: a startled leap sideways.
		var away := -to_sleigh.normalized() if d > 0.1 else Vector3.RIGHT
		var across := Vector3(-_sleigh_vel.z, 0, _sleigh_vel.x).normalized()
		if across.dot(away) < 0.0:
			across = -across
		c.vel = (across if across != Vector3.ZERO else away) * 5.0
		c.state = State.DODGE
		c.timer = 0.55
		_set_waving(c, true)
	match c.state:
		State.DODGE:
			c.timer -= dt
			c.pos += c.vel * dt
			var t := 1.0 - c.timer / 0.55
			s.position.y = sin(clampf(t, 0.0, 1.0) * PI) * 1.1
			s.rotation.z = -0.4 * sin(t * PI) * signf(c.vel.x + 0.01)
			if c.timer <= 0.0:
				s.position.y = 0.0
				s.rotation.z = 0.0
				c.vel = Vector3.ZERO
				c.cool = 3.0
				_set_waving(c, false)
				c.state = State.WALK if c.a != c.b else State.IDLE
				if c.state == State.IDLE:
					c.target = c.home
					c.state = State.WALK  # back to their spot
		State.WAVE:
			c.timer -= dt
			s.position.y = absf(sin(c.phase * 7.0)) * 0.25
			s.rotation.z = sin(c.phase * 7.0) * 0.07
			if c.timer <= 0.0:
				_set_waving(c, false)
				s.position.y = 0.0
				c.state = State.WALK if c.pos.distance_to(c.target) > 0.3 else State.IDLE
		State.WALK:
			var step := c.target - c.pos
			var dist := step.length()
			if dist < 0.2:
				c.pos = c.target
				c.state = State.IDLE
				c.timer = _rng.randf_range(2.0, 6.0)
				s.position.y = 0.0
				s.rotation.z = 0.0
			else:
				c.pos += step / dist * minf(dist, 1.3 * dt)
				s.position.y = absf(sin(c.phase * 6.0)) * 0.1
				s.rotation.z = sin(c.phase * 6.0) * 0.05
			_maybe_wave(c, d, sleigh_speed)
		_:  # IDLE
			s.position.y = 0.0
			s.rotation.z = sin(c.phase * 1.3) * 0.03
			if c.a != c.b:
				c.timer -= dt
				if c.timer <= 0.0:
					c.target = c.a if c.target.distance_to(c.b) < 0.5 else c.b
					c.state = State.WALK
			_maybe_wave(c, d, sleigh_speed)


func _maybe_wave(c: Critter, d: float, sleigh_speed: float) -> void:
	if c.cool <= 0.0 and d < WAVE_RANGE and sleigh_speed > 3.0:
		c.state = State.WAVE
		c.timer = 1.8
		c.cool = 10.0
		_set_waving(c, true)


func _set_waving(c: Critter, on: bool) -> void:
	if c.waving != on:
		c.waving = on
		_dress(c)


func _set_running(c: Critter, on: bool) -> void:
	if c.running != on:
		c.running = on
		_dress(c)


func _dog(c: Critter, dt: float, d: float, sp: Vector3, sleigh_speed: float) -> void:
	var s := c.sprite
	match c.state:
		State.CHASE:
			# Bound along beside the sleigh, barking, until it gets away.
			c.timer -= dt
			var goal := Vector3(sp.x, 0, sp.z) - _sleigh_vel.normalized() * 3.0
			var want := goal - c.pos
			c.vel = want.normalized() * minf(want.length() * 3.0, 11.0) if want.length() > 0.5 else Vector3.ZERO
			c.pos += c.vel * dt
			s.position.y = absf(sin(c.phase * 12.0)) * 0.35
			c.bark -= dt
			if c.bark <= 0.0 and d < 25.0:
				Sfx.play(&"bark", -6.0, _rng.randf_range(0.9, 1.15))
				c.bark = _rng.randf_range(0.6, 1.1)
			if c.timer <= 0.0 or c.pos.distance_to(c.home) > 45.0:
				c.state = State.RETURN
		State.RETURN:
			var back := c.home - c.pos
			if back.length() < 0.3:
				c.pos = c.home
				c.vel = Vector3.ZERO
				c.state = State.IDLE
				c.cool = 6.0
				_set_running(c, false)
			else:
				c.vel = back.normalized() * 4.0
				c.pos += c.vel * dt
				s.position.y = absf(sin(c.phase * 9.0)) * 0.15
		_:
			s.position.y = 0.0
			s.rotation.z = sin(c.phase * 9.0) * 0.04  # wagging
			if c.cool <= 0.0 and d < CHASE_RANGE and sleigh_speed > 5.0:
				c.state = State.CHASE
				c.timer = 3.5
				c.bark = 0.0
				_set_running(c, true)


func _cat(c: Critter, dt: float, d: float, to_sleigh: Vector3) -> void:
	var s := c.sprite
	match c.state:
		State.BOLT:
			c.timer -= dt
			c.pos += c.vel * dt
			s.position.y = absf(sin(c.phase * 14.0)) * 0.2
			if c.timer <= 0.0:
				c.vel = Vector3.ZERO
				c.state = State.IDLE
				c.timer = _rng.randf_range(5.0, 9.0)  # sulk, then wander home
				_set_running(c, false)
				s.position.y = 0.0
		State.RETURN:
			var back := c.home - c.pos
			if back.length() < 0.2:
				c.pos = c.home
				c.vel = Vector3.ZERO
				c.state = State.IDLE
				_set_running(c, false)
			else:
				c.vel = back.normalized() * 1.4
				c.pos += c.vel * dt
		_:
			s.position.y = 0.0
			s.rotation.z = sin(c.phase * 0.9) * 0.02
			if c.cool <= 0.0 and d < BOLT_RANGE:
				c.vel = -to_sleigh.normalized() * 7.5 if d > 0.1 else Vector3.LEFT * 7.5
				c.state = State.BOLT
				c.timer = 0.7
				c.cool = 4.0
				Sfx.play(&"meow", -8.0, _rng.randf_range(0.95, 1.2))
				_set_running(c, true)
			elif c.pos.distance_to(c.home) > 0.3:
				c.timer -= dt
				if c.timer <= 0.0:
					c.state = State.RETURN
					_set_running(c, true)


func _horse(c: Critter, dt: float) -> void:
	var s := c.sprite
	var step := c.target - c.pos
	if step.length() > 0.3:
		c.vel = step.normalized() * 1.1
		c.pos += c.vel * dt
		s.position.y = absf(sin(c.phase * 4.0)) * 0.06
		s.rotation.z = 0.0
	else:
		c.vel = Vector3.ZERO
		s.position.y = 0.0
		s.rotation.z = -0.05 + sin(c.phase * 0.7) * 0.03  # head down, grazing
		c.timer -= dt
		if c.timer <= 0.0:
			c.target = Vector3(_rng.randf_range(c.a.x, c.b.x), 0, _rng.randf_range(c.a.z, c.b.z))
			c.timer = _rng.randf_range(4.0, 10.0)
