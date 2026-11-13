class_name WorldChangeObject
extends Node3D
## A piece of the level that reacts to a world change (design doc §7): put
## things under it, give it a change id, and they appear, disappear or lower
## when that change happens. Collisions switch at once, on the tick; only the
## animation takes time, so a run stays deterministic.

enum Mode {
	APPEAR,  ## hidden and not solid until the change
	DISAPPEAR,  ## sinks away on the change (gates, fences, barriers)
	LOWER,  ## starts tilted up, swings down flat (the drawbridge deck)
}

@export var change_id: StringName
@export var mode := Mode.APPEAR
@export var raised_degrees := 62.0


func _ready() -> void:
	add_to_group(&"world_change")
	Events.world_changed.connect(_on_world_changed)
	# Children are added after this node, so set up once they are all there.
	_setup.call_deferred()


func _setup() -> void:
	if GameState.has_change(change_id):
		_apply(false)
		return
	match mode:
		Mode.APPEAR:
			visible = false
			_set_solid(false)
		Mode.LOWER:
			rotation_degrees.z = raised_degrees


func _on_world_changed(id: StringName, _tick: int) -> void:
	if id == change_id:
		_apply(true)


func _apply(animated: bool) -> void:
	match mode:
		Mode.APPEAR:
			visible = true
			_set_solid(true)
		Mode.DISAPPEAR:
			_set_solid(false)
			if animated:
				var tween := create_tween()
				tween.tween_property(self, "position:y", position.y - 12.0, 1.2).set_trans(Tween.TRANS_SINE)
				tween.tween_callback(hide)
			else:
				visible = false
		Mode.LOWER:
			if animated:
				var tween := create_tween()
				tween.tween_property(self, "rotation_degrees:z", 0.0, 1.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			else:
				rotation_degrees.z = 0.0


func _set_solid(solid: bool) -> void:
	for node in find_children("*", "CollisionShape3D", true, false):
		(node as CollisionShape3D).set_deferred(&"disabled", not solid)
