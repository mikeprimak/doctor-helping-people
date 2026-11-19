class_name ChimneySmoke
extends MultiMeshInstance3D
## A thin wisp of smoke from some of the chimneys, just enough to say
## someone is home. Only the few smoking chimneys nearest the camera puff
## at all, and every puff in town is one instanced draw: soft camera-facing
## quads that rise, swell and fade.

const NEAREST := 10  ## chimneys smoking at once, nearest the camera
const PUFFS := 5  ## puffs in the air per chimney
const LIFE := 4.5  ## seconds from chimney top to gone
const RANGE := 120.0  ## m; further chimneys are too far to notice
const WIND := Vector3(0.5, 0.0, 0.25)  ## a gentle drift, m/s
const ALPHA := 0.28
const COLOUR := Color(0.55, 0.57, 0.63)

var _tops: Array[Vector3] = []
var _phase: Array[float] = []
var _near: Array[int] = []
var _pick_timer := 0.0
var _t := 0.0


## `tops`: the top of every chimney. Only every third one smokes.
func setup(tops: Array[Vector3]) -> void:
	for i in tops.size():
		if i % 3 == 0:
			_tops.append(tops[i] + Vector3(0, 0.3, 0))
			_phase.append(float(i % 17) / 17.0)

	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	var soft := GradientTexture2D.new()
	soft.gradient = fade
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.width = 32
	soft.height = 32
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = soft
	var quad := QuadMesh.new()
	quad.size = Vector2(1.4, 1.4)
	quad.material = mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = NEAREST * PUFFS
	mm.visible_instance_count = 0
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _tops.is_empty():
		return
	var eye := cam.global_position
	_t += dt
	_pick_timer -= dt
	if _pick_timer <= 0.0:
		_pick_timer = 0.5
		_pick(eye)
	var n := 0
	for k in _near:
		var top := _tops[k]
		for p in PUFFS:
			var age := fposmod(_t / LIFE + _phase[k] + float(p) / PUFFS, 1.0)
			var at := top + Vector3.UP * age * 4.5 + WIND * age * LIFE
			var size := 0.5 + age * 1.6
			multimesh.set_instance_transform(n, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), at))
			multimesh.set_instance_color(n, Color(COLOUR, ALPHA * sin(age * PI) * (1.0 - age * 0.4)))
			n += 1
	multimesh.visible_instance_count = n


## The smoking chimneys nearest the camera, within range.
func _pick(eye: Vector3) -> void:
	var found: Array = []  # [distance squared, index]
	for i in _tops.size():
		var d := Vector2(_tops[i].x - eye.x, _tops[i].z - eye.z).length_squared()
		if d < RANGE * RANGE:
			found.append([d, i])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	_near.clear()
	for f in found.slice(0, NEAREST):
		_near.append(f[1])
