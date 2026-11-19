extends Node3D
## One Christmas Eve: builds the town, the sleigh, the camera, the rules and
## the HUD, then starts the night. Restarting just reloads this scene, so no
## state is left over from the last run.

const LEVEL_PATH := "res://data/level/christmas_eve.tres"
const SleighScene: PackedScene = preload("res://scenes/sleigh/sleigh.tscn")
const DevRunner := preload("res://scripts/dev/dev_runner.gd")

var town: Town
var sleigh: Sleigh
var camera: ChaseCamera
var calls: CallManager
var hud: Hud
var level: LevelConfig

var _snow: GPUParticles3D


func _ready() -> void:
	level = load(LEVEL_PATH) as LevelConfig
	GameState.start_run(level)
	_build_night()

	town = Town.new()
	town.name = "Town"
	town.level = level
	add_child(town)

	sleigh = SleighScene.instantiate() as Sleigh
	sleigh.position = Town.START
	sleigh.rotation.y = Town.START_YAW
	sleigh.surface_query = town.surface_at
	add_child(sleigh)
	var horse_sounds := SleighAudio.new()
	horse_sounds.name = "SleighAudio"
	horse_sounds.sleigh = sleigh
	sleigh.add_child(horse_sounds)

	camera = ChaseCamera.new()
	camera.name = "ChaseCamera"
	camera.target = sleigh
	add_child(camera)

	calls = CallManager.new()
	calls.name = "CallManager"
	add_child(calls)
	var treatment := Treatment.new()
	treatment.name = "Treatment"
	treatment.calls = calls
	add_child(treatment)

	hud = Hud.new()
	hud.name = "Hud"
	hud.sleigh = sleigh
	hud.town = town
	hud.auto_dismiss = not OS.get_cmdline_user_args().is_empty()  # dev runs do not stop to read
	add_child(hud)

	_build_snowfall()
	Events.restart_requested.connect(_restart)
	Events.run_finished.connect(_on_run_finished)
	calls.begin()
	Events.message.emit("", "People all over town are feeling poorly. Find them and help them all!", Color(1.0, 0.85, 0.4))

	if not OS.get_cmdline_user_args().is_empty():
		var dev := DevRunner.new()
		dev.main = self
		add_child(dev)


func _process(_dt: float) -> void:
	# The snow falls around the camera rather than over the whole map.
	if _snow != null and camera != null:
		var cam := camera.camera
		_snow.global_position = cam.global_position - cam.global_transform.basis.z * 14.0 + Vector3.UP * 9.0


func _on_run_finished(_tick: int) -> void:
	sleigh.control_enabled = false


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


## Night as the eye sees it: moonlight is pale, cool and drains colour
## from everything, and only the lanterns, windows and hearths are warm and
## saturated. The distance sinks into a blue haze (which also lets the
## camera stop drawing at VIEW_DISTANCE without a visible edge).
func _build_night() -> void:
	var haze := Color(0.07, 0.09, 0.15)
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.015, 0.022, 0.06)
	sky_mat.sky_horizon_color = haze
	sky_mat.ground_bottom_color = Color(0.03, 0.04, 0.07)
	sky_mat.ground_horizon_color = haze
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.4, 0.45, 0.58)
	env.ambient_light_energy = 0.15  # this renderer lights brightly; low numbers read as night
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# No glow pass: it cost a quarter of the frame on the Intel GPU. The town
	# draws its own halos and pools of lamplight (Town._build_lantern_light).
	env.glow_enabled = false
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = haze
	env.fog_depth_begin = 60.0
	env.fog_depth_end = ChaseCamera.VIEW_DISTANCE - 20.0
	env.fog_depth_curve = 1.6
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-52, 35, 0)
	moon.light_color = Color(0.72, 0.8, 1.0)
	moon.light_energy = 0.24
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS  # 4 splits draws every caster 4 times
	moon.directional_shadow_max_distance = 90.0
	add_child(moon)


func _build_snowfall() -> void:
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(28, 10, 28)
	mat.direction = Vector3(0.2, -1, 0)
	mat.spread = 12.0
	mat.initial_velocity_min = 2.0
	mat.initial_velocity_max = 4.0
	mat.gravity = Vector3(0, -1.0, 0)
	var flake := QuadMesh.new()
	flake.size = Vector2(0.09, 0.09)
	var flake_mat := StandardMaterial3D.new()
	flake_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flake_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	flake_mat.albedo_color = Color(0.95, 0.97, 1.0)
	flake.material = flake_mat
	_snow = GPUParticles3D.new()
	_snow.process_material = mat
	_snow.draw_pass_1 = flake
	_snow.amount = 1800
	_snow.lifetime = 5.0
	_snow.preprocess = 5.0
	_snow.visibility_aabb = AABB(Vector3(-40, -30, -40), Vector3(80, 50, 80))
	_snow.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_snow)
