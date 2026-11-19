extends Node
## Dev-only automation, active when the game is launched with user args:
##   godot --headless --path . -- --smoke
##       drives the sleigh with simulated input, checks the map can be
##       finished with no shortcuts, plays the whole night, then quits
##       printing SMOKE PASS or the failures.
##   godot --path . -- --shot=C:/out.png [--at=x,z,yaw_degrees] [--drive=2.5] [--top=height] [--changes]
##       saves a screenshot and quits. --at moves the sleigh first, --drive
##       holds accelerate for that long, --top looks straight down from that
##       height, --changes applies every world change first.

const CELL := 2.0

var main: Node3D

var _failures: Array[String] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a == "--smoke":
			_smoke.call_deferred()
			return
		if a.begins_with("--shot="):
			_shot.call_deferred(a.trim_prefix("--shot="), args)
			return
		if a == "--pad":
			_pad.call_deferred()
			return
		if a == "--fps":
			_fps.call_deferred()
			return


func _wait(seconds: float) -> void:
	var frames := int(seconds * Engine.physics_ticks_per_second)
	for i in frames:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _release_all() -> void:
	for action: StringName in [&"accelerate", &"brake", &"steer_left", &"steer_right", &"boost", &"drift"]:
		Input.action_release(action)


func _at(x: float, z: float) -> Vector3:
	return Vector3(x, 0.1, z)


# --- Smoke test ------------------------------------------------------------------

func _smoke() -> void:
	var sleigh: Sleigh = main.sleigh
	var town: Town = main.town
	await _wait(1.0)

	# The start: everyone waiting for help, nobody met yet, an empty bag.
	print("start: %d people to help, %d met" % [GameState.active_calls.size(), GameState.met.size()])
	_check(GameState.active_calls.size() == 8, "everyone should need help from the start")
	_check(GameState.met.is_empty(), "nobody should be on the list before being met")
	var lit := 0
	for id: StringName in town.rings:
		var ring: Ring = town.rings[id]
		if ring.kind == Ring.Kind.PATIENT and ring.visible:
			lit += 1
	_check(lit == 8, "every person should have a glowing circle from the start, saw %d" % lit)
	_check(sleigh.is_on_floor(), "the sleigh should be resting on the ground")

	# Rule 5.3: every shop and patient can be reached from the start with no
	# world change at all.
	var before := _flood(town)
	for id: StringName in town.rings:
		if id == &"gingerbread":
			continue
		_check(_reached(before, town.ring_position(id)), "ring '%s' cannot be reached from the start" % id)
	var shortcuts := {"castle courtyard": Vector2(0, -175), "castle front gate": Vector2(0, -137), "pond": Vector2(-129, -87),
			"drawbridge": Vector2(Town.RIVER_X, 0), "lantern bridge": Vector2(Town.RIVER_X, -175)}
	for label: String in shortcuts:
		var p: Vector2 = shortcuts[label]
		_check(not _reached(before, Vector3(p.x, 0, p.y)), "the %s should be closed at the start" % label)
	print("reachable at start: %d cells" % before.size())

	# Driving on the South Road, heading east.
	Input.action_press(&"accelerate")
	await _wait(4.0)
	var cruise := sleigh.speed()
	Input.action_press(&"boost")
	await _wait(1.5)
	var boosted := sleigh.speed()
	var stamina_after := sleigh.stamina
	Input.action_release(&"boost")
	Input.action_release(&"accelerate")
	Input.action_press(&"brake")
	var braked := 99.0  # slowest moment: held on, the brake goes on into reverse
	for i in 96:
		await get_tree().physics_frame
		braked = minf(braked, sleigh.speed())
	Input.action_release(&"brake")
	print("drive: cruise %.1f m/s, boost %.1f m/s (stamina %.0f), braked to %.1f m/s, surface %s" % [cruise, boosted, stamina_after, braked, sleigh.surface])
	_check(absf(cruise - 20.0) < 1.0, "cruise speed should be about 20 m/s on road, was %.1f" % cruise)
	_check(boosted > 24.0, "boost should push past cruise speed, was %.1f" % boosted)
	_check(stamina_after < 70.0, "boosting should drain stamina")
	_check(braked < 1.5, "the brake should stop the sleigh")

	# A tired horse cannot boost until it has recovered.
	sleigh.teleport(_at(-200, 175), -PI / 2.0)
	Input.action_press(&"boost")
	await _wait(4.5)
	var tired := sleigh.tired
	var tired_speed := sleigh.speed()
	Input.action_release(&"boost")
	await _wait(3.0)
	print("stamina: tired=%s at %.1f m/s after a long boost; recovered=%s (%.0f)" % [tired, tired_speed, not sleigh.tired, sleigh.stamina])
	_check(tired, "a long boost should tire the horse")
	_check(not sleigh.tired, "the horse should recover after a rest")

	# Steering, then a drift: the drift must turn tighter and slide.
	sleigh.teleport(_at(-200, 175), -PI / 2.0)
	Input.action_press(&"accelerate")
	await _wait(3.0)
	var yaw0 := sleigh.rotation.y
	Input.action_press(&"steer_right")
	await _wait(0.6)
	var turned := absf(angle_difference(yaw0, sleigh.rotation.y))
	Input.action_release(&"steer_right")
	sleigh.teleport(_at(-200, 175), -PI / 2.0)
	await _wait(3.0)
	yaw0 = sleigh.rotation.y
	Input.action_press(&"steer_right")
	Input.action_press(&"drift")
	await _wait(0.6)
	var drift_turned := absf(angle_difference(yaw0, sleigh.rotation.y))
	var slide := absf(sleigh.side_speed)
	var drift_speed := sleigh.speed()
	_release_all()
	print("steer: %.2f rad in 0.6 s; drifting %.2f rad, sliding %.1f m/s sideways at %.1f m/s" % [turned, drift_turned, slide, drift_speed])
	_check(turned > 0.5, "steering should turn the sleigh")
	_check(drift_turned > turned * 1.15, "drifting should turn tighter")
	_check(slide > 3.0, "drifting should slide sideways")
	_check(drift_speed > 15.0, "a drift should keep most of its speed")

	# Surfaces.
	_check(town.surface_at(Vector3(-129, 0, -87)) == &"ice", "the pond should be ice")
	_check(town.surface_at(Vector3(-160, 0, 90)) == &"powder", "open snow should be powder")
	_check(town.surface_at(Vector3(40, 0, 0)) == &"road", "Main Street should be road")
	sleigh.teleport(_at(-160, 40), PI)
	Input.action_press(&"accelerate")
	var powder_speed := 0.0
	for i in 170:
		await get_tree().physics_frame
		powder_speed = maxf(powder_speed, sleigh.speed())
	_release_all()
	print("powder: %.1f m/s on %s" % [powder_speed, sleigh.surface])
	_check(powder_speed < 15.0 and powder_speed > 10.0, "powder should be slower than road, was %.1f" % powder_speed)

	# A wall: bounce off it and keep going, never stuck, never through.
	sleigh.teleport(_at(0, -105), 0.0)  # facing north, at the castle's front wall
	var bumps := [0]
	var count_bump := func(_s: float) -> void: bumps[0] += 1
	sleigh.bumped.connect(count_bump)
	Input.action_press(&"accelerate")
	await _wait(3.0)
	_release_all()
	sleigh.bumped.disconnect(count_bump)
	print("wall: %d bumps, ended at z=%.1f, y=%.2f" % [bumps[0], sleigh.global_position.z, sleigh.global_position.y])
	_check(bumps[0] >= 1, "driving at a wall should bump")
	_check(sleigh.global_position.z > -135.0, "the sleigh went through a wall")
	_check(absf(sleigh.global_position.y) < 0.5, "the sleigh should stay on the ground after a bump")

	# The old bridge: a jump, landing on the far bank still moving.
	sleigh.teleport(_at(Town.RIVER_X - 34.0, 298), -PI / 2.0)
	Input.action_press(&"accelerate")
	var peak := 0.0
	var longest_air := 0.0
	for i in 300:
		await get_tree().physics_frame
		peak = maxf(peak, sleigh.global_position.y)
		longest_air = maxf(longest_air, sleigh.air_time)
	_release_all()
	print("old bridge: peak %.2f m, %.2f s in the air, ended at x=%.1f going %.1f m/s" % [peak, longest_air, sleigh.global_position.x, sleigh.speed()])
	_check(peak > 2.2, "the old bridge should throw the sleigh into the air")
	_check(longest_air > 0.25, "the jump should have some air time")
	_check(sleigh.global_position.x > Town.RIVER_X + 15.0, "the sleigh should make it over the old bridge")

	# The bag: a fifth item pushes out the oldest.
	GameState.bag.clear()
	for id: StringName in [&"general_store", &"clinic_front", &"clinic_front", &"clinic_side", &"cafe", &"beekeeper"]:
		await _stop_at(town, id)
	var names: Array[String] = []
	for item in GameState.bag:
		names.append(item.display_name)
	print("bag after tissues, bandage twice, blanket, cocoa, honey: %s" % ", ".join(names))
	_check(GameState.bag.size() == 4, "the bag should hold four")
	_check(not names.has("Tissues"), "the oldest item should have been replaced")
	_check(names.count("Bandage") == 1, "an item already carried should not be picked up twice")
	GameState.bag.clear()
	Events.bag_changed.emit()

	# A patient without the right item gives a hint and is not treated.
	var bram: PatientData = GameState.active_calls[0]
	var hints := [0]
	var count_hint := func(_p: PatientData) -> void: hints[0] += 1
	Events.hint_shown.connect(count_hint)
	await _stop_at(town, bram.location_ring_id)
	Events.hint_shown.disconnect(count_hint)
	_check(hints[0] == 1, "a patient without their item should give one hint")
	_check(not GameState.treated.has(bram.id), "a patient should not be treated without their item")
	_check(GameState.met.has(bram.id), "talking to someone should put them on the list")
	var guide := Guide.target(town, sleigh.global_position)
	_check(not guide.is_empty() and guide["item"] != null and (guide["ring"] as Ring).ring_id == &"clinic_front",
			"the guide should point at the clinic for Fizzwick's bandage")

	# The whole night: fetch what each patient needs, treat them, go home.
	var guard := 0
	while not GameState.active_calls.is_empty() and guard < 20:
		guard += 1
		var patient := GameState.active_calls[0]
		main.calls.select(patient)
		var fetches := 0
		while fetches < 6:
			var target := Guide.target(town, sleigh.global_position)
			var ring: Ring = target["ring"]
			await _stop_at(town, ring.ring_id)
			if target["item"] == null:
				break
			fetches += 1
		_check(GameState.treated.has(patient.id), "%s was not treated" % patient.display_name)
		_check(GameState.has_change(patient.world_change_id), "%s's world change did not happen" % patient.display_name)
		print("treated %s: change '%s'" % [patient.display_name, patient.world_change_id])
	_check(GameState.treated.size() == 8, "all eight patients should be treated, got %d" % GameState.treated.size())
	_check(GameState.home_call_active, "the Go Home call should appear after the last patient")
	_check(is_equal_approx(GameState.speed_mult, 1.1), "Greta's runners should add 10% top speed")

	# World changes open the shortcuts.
	await _wait(0.3)
	var after := _flood(town)
	for label: String in shortcuts:
		var p: Vector2 = shortcuts[label]
		_check(_reached(after, Vector3(p.x, 0, p.y)), "the %s should be open after its world change" % label)
	_check(town.surface_at(Vector3(-115, 0, 105)) == &"road", "the market alley should be packed snow once the lights are on")
	print("reachable at the end: %d cells" % after.size())

	# Nose-first against a wall, holding go: steering must still turn the
	# horse away and get it moving, with no need to back up first.
	sleigh.teleport(_at(-154, 5), PI)  # facing the clinic's front wall
	Input.action_press(&"accelerate")
	await _wait(1.0)
	var stuck_at := sleigh.global_position
	var stuck_yaw := sleigh.rotation.y
	Input.action_press(&"steer_left")
	await _wait(2.5)
	_release_all()
	var swung := absf(angle_difference(stuck_yaw, sleigh.rotation.y))
	print("at a wall: turned %.0f degrees, moved %.1f m" % [rad_to_deg(swung), sleigh.global_position.distance_to(stuck_at)])
	_check(swung > deg_to_rad(60.0), "the sleigh should be able to turn away from a wall it is nose-first against")
	_check(sleigh.global_position.distance_to(stuck_at) > 5.0, "the sleigh should drive off after turning away from a wall")

	# Standing still, a turn key turns the horse on the spot.
	sleigh.teleport(_at(-298, 20), 0.0)
	await _wait(0.2)
	Input.action_press(&"steer_right")
	await _wait(1.0)
	_release_all()
	_check(absf(angle_difference(0.0, sleigh.rotation.y)) > deg_to_rad(30.0), "the horse should turn on the spot")

	# Gingerbread refills the horse just by driving through.
	sleigh.stamina = 5.0
	sleigh.teleport(town.rings[&"gingerbread"].global_position + Vector3(0, 0.1, 0), 0.0)
	await _wait(0.3)
	_check(sleigh.stamina > 99.0, "the gingerbread ring should refill stamina")

	await _stop_at(town, &"home")
	print("finished=%s" % GameState.finished)
	_check(GameState.finished, "stopping at home should end the night")
	_check(not sleigh.control_enabled, "the sleigh should stop taking input once home")

	if _failures.is_empty():
		print("SMOKE PASS")
	else:
		print("SMOKE FAIL")
		for f in _failures:
			print("  - " + f)
	get_tree().quit(0 if _failures.is_empty() else 1)


## Put the sleigh in a ring, at rest, long enough for the ring to notice,
## then lift it out again so the ring re-arms.
func _stop_at(town: Town, ring_id: StringName) -> void:
	var sleigh: Sleigh = main.sleigh
	sleigh.teleport(town.ring_position(ring_id) + Vector3(0, 0.1, 0), 0.0)
	await _wait(0.25)
	sleigh.teleport(Vector3(-298, 0.1, 20), 0.0)
	await _wait(0.15)


## Every 2 m cell the sleigh could get to from the start, by flood fill
## against the world's colliders. A cell is open if there is room for the
## sleigh just above its floor and the floor is no more than a ramp's step
## up or down from the cell before.
func _flood(town: Town) -> Dictionary:
	var space := main.get_world_3d().direct_space_state
	var probe := SphereShape3D.new()
	probe.radius = 1.3
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.collision_mask = 1
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1
	var start := Vector2i(int(floor(Town.START.x / CELL)), int(floor(Town.START.z / CELL)))
	var floor_y := {start: 0.0}
	var seen := {start: true}
	var frontier: Array[Vector2i] = [start]
	while not frontier.is_empty():
		var cell: Vector2i = frontier.pop_back()
		for step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next := cell + step
			if seen.has(next):
				continue
			var p := Vector3((next.x + 0.5) * CELL, 0.0, (next.y + 0.5) * CELL)
			if p.x < Town.MIN_X or p.x > Town.MAX_X or p.z < Town.MIN_Z or p.z > Town.MAX_Z:
				continue
			ray.from = p + Vector3.UP * 60.0
			ray.to = p + Vector3.DOWN * 5.0
			var hit := space.intersect_ray(ray)
			if hit.is_empty():
				continue
			var y: float = (hit["position"] as Vector3).y
			var from_y: float = floor_y[cell]
			if absf(y - from_y) > 0.8:
				continue  # a wall, a roof or a drop: maybe reachable from another side
			query.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * (y + 1.75))
			if not space.intersect_shape(query, 1).is_empty():
				seen[next] = false
				continue
			seen[next] = true
			floor_y[next] = y
			frontier.append(next)
	var open := {}
	for cell: Vector2i in seen:
		if seen[cell]:
			open[cell] = true
	return open


func _reached(open: Dictionary, at: Vector3) -> bool:
	var cell := Vector2i(int(floor(at.x / CELL)), int(floor(at.z / CELL)))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if open.has(cell + Vector2i(dx, dz)):
				return true
	return false


# --- Frame rate ------------------------------------------------------------------------

## Drives through the square for a few seconds and prints the average frame
## rate. Run with --disable-vsync before the -- to see the real number.
func _fps() -> void:
	# A drive through each part of the map, reporting the frame rate, the
	# worst frames (hitches read as "not smooth" even at a good average) and
	# how much the GPU is asked to draw.
	var sleigh: Sleigh = main.sleigh
	if "--novsync" in OS.get_cmdline_user_args():
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_switches()
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	await _wait(1.0)
	var routes := {"town": [Vector2(-100, 0), -PI / 2.0], "square": [Vector2(-60, 0), -PI / 2.0],
			"south road": [Vector2(-200, 175), -PI / 2.0], "forest": [Vector2(300, 0), -PI / 2.0]}
	for where: String in routes:
		var r: Array = routes[where]
		sleigh.teleport(_at(r[0].x, r[0].y), r[1])
		main.camera.snap_behind()
		Input.action_press(&"accelerate")
		await _wait(1.0)
		var times: Array[float] = []
		var draws := 0.0
		var cpu := 0.0
		var gpu := 0.0
		var script := 0.0
		var prims := 0.0
		var last := Time.get_ticks_usec()
		var start := last
		while Time.get_ticks_usec() - start < 4000000:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			times.append((now - last) / 1000.0)
			last = now
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
			script += (Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
			draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		Input.action_release(&"accelerate")
		var sorted := times.duplicate()
		sorted.sort()
		var total := 0.0
		for t in times:
			total += t
		var n := times.size()
		print("FPS %-10s avg %5.1f fps  frame %5.1f ms  1%%-worst %5.1f ms  max %5.1f ms  draws %5d  tris %7d  render-cpu %4.1f gpu %4.1f game %4.1f ms" % [
				where, n / (total / 1000.0), total / n, sorted[int(n * 0.99)], sorted[n - 1], int(draws / n), int(prims / n), cpu / n, gpu / n, script / n])
	var kinds := {}
	for n in main.find_children("*", "VisualInstance3D", true, false):
		var k := "%s under %s" % [n.get_class(), n.get_parent().get_class() if n.get_parent() != main.town else "Town"]
		kinds[k] = kinds.get(k, 0) + 1
	print("FPS kinds ", kinds)
	print("FPS objects %d nodes, physics bodies %d" % [Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)])
	get_tree().quit()


## Dev switches for testing looks and costs: --noglow --nofog --noshadow
## --nosnow --nolights --nofolk --glowlite --scale=0.85 --moon=0.4 --amb=0.3
func _switches() -> void:
	var user := OS.get_cmdline_user_args()
	for n in main.get_children():
		if n is WorldEnvironment and "--noglow" in user:
			n.environment.glow_enabled = false
		if n is WorldEnvironment and "--glowlite" in user:
			for lvl in 7:
				n.environment.set_glow_level(lvl, 1.0 if lvl == 2 else 0.0)
		if n is WorldEnvironment and "--nofog" in user:
			n.environment.fog_enabled = false
		if n is DirectionalLight3D:
			for a in user:
				if a.begins_with("--moon="):
					n.light_energy = a.trim_prefix("--moon=").to_float()
		if n is WorldEnvironment:
			for a in user:
				if a.begins_with("--amb="):
					n.environment.ambient_light_energy = a.trim_prefix("--amb=").to_float()
		if n is DirectionalLight3D and "--noshadow" in user:
			n.shadow_enabled = false
		if n is GPUParticles3D and "--nosnow" in user:
			n.emitting = false
			n.visible = false
	for a in user:
		if a.begins_with("--scale="):
			get_viewport().scaling_3d_scale = a.trim_prefix("--scale=").to_float()
	if "--nosmoke" in user and main.town.smoke != null:
		main.town.smoke.queue_free()
	if "--nofolk" in user and main.town.townsfolk != null:
		main.town.townsfolk.queue_free()
	if "--nolights" in user:
		for l in main.find_children("*", "OmniLight3D", true, false):
			l.visible = false


## Story cards close on every gamepad face button (and Enter / Space).
func _pad() -> void:
	var hud: Hud = main.hud
	var ok := true
	await _wait(0.5)
	for button: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y]:
		hud.preview_card(GameState.level.patients[0], false)
		await get_tree().create_timer(0.8, true, false, true).timeout
		var ev := InputEventJoypadButton.new()
		ev.button_index = button
		ev.pressed = true
		Input.parse_input_event(ev)
		await get_tree().process_frame
		await get_tree().process_frame
		var up := ev.duplicate() as InputEventJoypadButton
		up.pressed = false
		Input.parse_input_event(up)
		var closed := not get_tree().paused
		print("PAD button %d closes the card: %s" % [button, closed])
		ok = ok and closed
	print("PAD PASS" if ok else "PAD FAIL")
	get_tree().quit()


# --- Screenshots ----------------------------------------------------------------------

func _shot(path: String, args: PackedStringArray) -> void:
	var sleigh: Sleigh = main.sleigh
	var drive := 0.0
	var top := 0.0
	var look := Vector3.ZERO
	_switches()
	await _wait(0.5)
	for a in args:
		if a.begins_with("--at="):
			var parts := a.trim_prefix("--at=").split(",")
			sleigh.teleport(_at(parts[0].to_float(), parts[1].to_float()), deg_to_rad(parts[2].to_float()) if parts.size() > 2 else 0.0)
			main.camera.snap_behind()
		elif a.begins_with("--drive="):
			drive = a.trim_prefix("--drive=").to_float()
		elif a.begins_with("--top="):
			top = a.trim_prefix("--top=").to_float()
		elif a.begins_with("--look="):
			# --look=degrees,distance,height: a close look at the sleigh from
			# that angle round it (0 is from behind, 90 from its right).
			var parts := a.trim_prefix("--look=").split(",")
			look = Vector3(parts[0].to_float(), parts[1].to_float() if parts.size() > 1 else 6.0, parts[2].to_float() if parts.size() > 2 else 2.0)
		elif a.begins_with("--card="):
			# --card=king or --card=king:after puts that story card up.
			var want := a.trim_prefix("--card=").split(":")
			for patient: PatientData in GameState.level.patients:
				if patient.id == StringName(want[0]):
					main.hud.preview_card(patient, want.size() > 1 and want[1] == "after")
		elif a == "--win":
			main.hud.show_celebration()  # the winning screen
		elif a == "--pad":
			Controls.using_gamepad = true  # show the gamepad picture
		elif a == "--bag":
			# A full bag, longest names first, to check the captions fit.
			var items: Array[ItemData] = []
			for shop: ShopData in GameState.level.shops:
				items.append(shop.item)
			items.sort_custom(func(x: ItemData, y: ItemData) -> bool: return x.display_name.length() > y.display_name.length())
			for item in items.slice(0, GameState.level.bag_slots):
				GameState.add_item(item)
		elif a.begins_with("--helped="):
			for i in a.trim_prefix("--helped=").to_int():
				GameState.treated.append(GameState.level.patients[i].id)
		elif a == "--changes":
			for patient: PatientData in GameState.level.patients:
				GameState.apply_world_change(patient.world_change_id)
	if drive > 0.0:
		Input.action_press(&"accelerate")
		await _wait(drive)
	if top > 0.0:
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = top
		cam.far = 2000.0
		cam.position = sleigh.global_position + Vector3(0, 600, 0)
		cam.rotation_degrees = Vector3(-90, 0, 0)
		main.add_child(cam)
		cam.make_current()
	if look != Vector3.ZERO:
		_release_all()
		sleigh.teleport(sleigh.global_position, sleigh.rotation.y)  # hold still for the picture
		var cam := Camera3D.new()
		cam.fov = 50.0
		main.add_child(cam)
		var around := sleigh.global_transform.basis.z.rotated(Vector3.UP, deg_to_rad(look.x))
		var focus := sleigh.global_position + Vector3(0, 1.1, 0)
		cam.global_position = focus + around * look.y + Vector3(0, look.z, 0)
		cam.look_at(focus)
		cam.make_current()
	var hold := 1.0
	for a in args:
		if a.begins_with("--cam="):
			# --cam=x,y,z,look_x,look_y,look_z: a fixed camera anywhere.
			var v := a.trim_prefix("--cam=").split(",")
			var cam := Camera3D.new()
			cam.fov = 55.0
			main.add_child(cam)
			cam.global_position = Vector3(v[0].to_float(), v[1].to_float(), v[2].to_float())
			cam.look_at(Vector3(v[3].to_float(), v[4].to_float(), v[5].to_float()))
			cam.make_current()
		if a.begins_with("--hold="):
			hold = a.trim_prefix("--hold=").to_float()  # seconds before the picture
	await _wait(hold)
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(path)
	print("saved %s" % path)
	get_tree().quit()
