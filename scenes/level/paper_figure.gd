class_name PaperFigure
extends Sprite3D
## A person as a paper cut-out standing in the snow: a flat picture that
## always turns to face the camera. Droops and sways while poorly, bounces
## once helped. Costs almost nothing to draw.

const HEIGHT := 3.0  ## metres, larger than life so it reads from the sleigh

var person: StringName
var happy := false

var _t := 0.0
var _base_y := 0.0


func _ready() -> void:
	billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	shaded = false
	alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_base_y = position.y
	_t = float(hash(person) % 100) * 0.1  # so they do not all move in step
	_show()


func set_happy(value: bool) -> void:
	happy = value
	_show()


func _show() -> void:
	texture = Art.body(person, happy)
	if texture == null:
		return
	pixel_size = HEIGHT / texture.get_height()
	offset = Vector2(0, texture.get_height() * 0.5)  # feet on the ground


func _process(dt: float) -> void:
	_t += dt
	if happy:
		position.y = _base_y + absf(sin(_t * 5.0)) * 0.28
		rotation.z = sin(_t * 5.0) * 0.06
	else:
		position.y = _base_y
		rotation.z = sin(_t * 1.6) * 0.07
