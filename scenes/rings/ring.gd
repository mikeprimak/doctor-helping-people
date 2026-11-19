class_name Ring
extends Area3D
## The places things happen. A person who needs help has a glowing circle on
## the ground around them: drive in and stop to talk to them or treat them.
## Home is the same once everyone is helped. A shop's item floats on the
## playfield and is picked up by driving through it, as is the gingerbread.
## Nothing has a light up to the sky: finding things is part of the game.

enum Kind { SHOP, PATIENT, HOME, REFILL }

@export var radius := 6.0
@export var stop_speed := 3.0
## Seconds before the same ring can fire again without leaving it.
@export var cooldown := 1.0

var kind := Kind.SHOP
var ring_id: StringName
var shop: ShopData
var patient: PatientData
var title := ""
var color := Color(1.0, 0.85, 0.4)

var active := true

var _sleigh: Sleigh
var _armed := true
var _cool := 0.0
var _disc_mat: StandardMaterial3D
var _glow_mat: StandardMaterial3D
var _label: Label3D
var _pulse := 0.0
var _item: Node3D
var _item_is_picture := false


func _ready() -> void:
	add_to_group(&"rings")
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 8.0
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = 4.0
	add_child(col)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	_label = Label3D.new()
	_label.text = title
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position.y = 4.2
	_label.pixel_size = 0.02
	_label.font_size = 56
	_label.outline_size = 16
	_label.modulate = color.lightened(0.5)
	add_child(_label)

	if kind == Kind.SHOP:
		# An item to drive through: its picture, bobbing, with its name over
		# it (or a spinning box if there is no picture).
		var picture := Art.item(shop.item.id) if shop != null and shop.item != null else null
		if picture != null:
			var sprite := Sprite3D.new()
			sprite.texture = picture
			sprite.pixel_size = 2.4 / picture.get_height()
			sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			sprite.shaded = false
			sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
			sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			_item = sprite
			_item_is_picture = true
		else:
			var item_mat := StandardMaterial3D.new()
			item_mat.albedo_color = color
			item_mat.emission_enabled = true
			item_mat.emission = color
			item_mat.emission_energy_multiplier = 0.8
			var box := BoxMesh.new()
			box.size = Vector3(1.3, 1.3, 1.3)
			var cube := MeshInstance3D.new()
			cube.mesh = box
			cube.rotation = Vector3(0.6, 0, 0.6)
			cube.material_override = item_mat
			_item = cube
		_item.position.y = 1.9
		add_child(_item)
		_label.position.y = 3.9
	else:
		# A glowing circle on the ground: a bright rim and a soft fill.
		_disc_mat = StandardMaterial3D.new()
		_disc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_disc_mat.albedo_color = color
		var torus := TorusMesh.new()
		torus.inner_radius = radius - 0.5
		torus.outer_radius = radius
		torus.rings = 48
		torus.ring_segments = 6
		var rim := MeshInstance3D.new()
		rim.mesh = torus
		rim.position.y = 0.12
		rim.scale.y = 0.3
		rim.material_override = _disc_mat
		rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rim)
		_glow_mat = StandardMaterial3D.new()
		_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_glow_mat.albedo_color = Color(color, 0.14)
		var fill_mesh := CylinderMesh.new()
		fill_mesh.top_radius = radius - 0.4
		fill_mesh.bottom_radius = radius - 0.4
		fill_mesh.height = 0.02
		fill_mesh.radial_segments = 48
		var fill := MeshInstance3D.new()
		fill.mesh = fill_mesh
		fill.position.y = 0.1
		fill.material_override = _glow_mat
		fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fill)

	if kind == Kind.SHOP:
		Events.item_picked.connect(_on_item_picked)
	Events.call_list_changed.connect(refresh)
	Events.world_changed.connect(_on_world_changed)
	refresh()


func _on_world_changed(_id: StringName, _tick: int) -> void:
	refresh()


## Picked up: the floating item leaps and swells, then settles.
func _on_item_picked(item: ItemData, _tick: int) -> void:
	if shop == null or item != shop.item or _item == null:
		return
	var tween := create_tween()
	tween.tween_property(_item, "scale", Vector3.ONE * 2.6, 0.12)
	tween.tween_property(_item, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Work out from the run state whether this ring is live.
func refresh() -> void:
	match kind:
		Kind.PATIENT:
			active = GameState.active_calls.has(patient)
		Kind.HOME:
			active = GameState.home_call_active and not GameState.finished
		Kind.REFILL:
			active = GameState.has_change(&"gingerbread_ring")
		_:
			active = true
	visible = active


func _process(dt: float) -> void:
	if not active:
		return
	_pulse += dt * 2.5
	if _item != null:
		if _item_is_picture:
			_item.rotation.z = sin(_pulse * 0.6) * 0.12
		else:
			_item.rotate_y(dt * 1.5)
		_item.position.y = 1.9 + sin(_pulse) * 0.25
		return
	_disc_mat.albedo_color = color.lerp(Color.WHITE, 0.25 + 0.25 * sin(_pulse))
	_glow_mat.albedo_color = Color(color, 0.14 + 0.06 * sin(_pulse))


func _physics_process(dt: float) -> void:
	if _sleigh == null or not active or kind == Kind.REFILL or kind == Kind.SHOP:
		return
	_cool = maxf(_cool - dt, 0.0)
	var speed := _sleigh.velocity.length()
	if not _armed:
		if _cool <= 0.0 and speed > stop_speed + 1.5:
			_armed = true
		return
	if speed < stop_speed:
		_armed = false
		_cool = cooldown
		if kind == Kind.PATIENT:
			Events.patient_ring_stopped.emit(patient)
		else:
			Events.home_ring_stopped.emit()


func _on_body_entered(body: Node3D) -> void:
	if body is Sleigh:
		_sleigh = body as Sleigh
		_armed = true
		if kind == Kind.REFILL and active:
			Events.refill_ring_entered.emit()
		elif kind == Kind.SHOP:
			Events.shop_ring_stopped.emit(shop)


func _on_body_exited(body: Node3D) -> void:
	if body == _sleigh:
		_sleigh = null
		_armed = true
