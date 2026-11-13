extends Node
## The current run: who still needs help, who has been met, the bag, world
## changes, upgrades. There is no clock and no score: the mission is just to
## help everyone. Everything here advances only in physics ticks.

var level: LevelConfig
var tick := 0  ## physics ticks since the night began (stamps events)
var running := false
var finished := false
var finish_tick := 0

var bag: Array[ItemData] = []

var active_calls: Array[PatientData] = []  ## everyone still waiting for help
var selected: PatientData
var queue_index := 0
var home_call_active := false

var met: Array[StringName] = []  ## people the doctor has talked to
var treated: Array[StringName] = []

var world_changes: Dictionary = {}  ## change id -> true

# Upgrades (the Blacksmith's sharpened runners).
var speed_mult := 1.0
var ice_grip_bonus := 0.0


func start_run(config: LevelConfig) -> void:
	level = config
	tick = 0
	running = true
	finished = false
	finish_tick = 0
	bag.clear()
	active_calls.clear()
	selected = null
	queue_index = 0
	home_call_active = false
	met.clear()
	treated.clear()
	world_changes.clear()
	speed_mult = 1.0
	ice_grip_bonus = 0.0


func _physics_process(_dt: float) -> void:
	if running and not finished:
		tick += 1


# --- Bag -------------------------------------------------------------------

## Puts an item in the bag. A full bag drops its oldest item to make room.
func add_item(item: ItemData) -> void:
	if level != null and bag.size() >= level.bag_slots:
		var dropped: ItemData = bag.pop_front()
		Events.bag_item_replaced.emit(dropped)
	bag.append(item)
	Events.item_picked.emit(item, tick)
	Events.bag_changed.emit()


## Which of the required items the bag does not hold (duplicates counted).
func missing_items(required: Array[ItemData]) -> Array[ItemData]:
	var left: Array[ItemData] = bag.duplicate()
	var missing: Array[ItemData] = []
	for item in required:
		var at := left.find(item)
		if at >= 0:
			left.remove_at(at)
		else:
			missing.append(item)
	return missing


func consume_items(required: Array[ItemData]) -> void:
	for item in required:
		var at := bag.find(item)
		if at >= 0:
			bag.remove_at(at)
	Events.bag_changed.emit()


# --- World changes -----------------------------------------------------------

func has_change(id: StringName) -> bool:
	return world_changes.has(id)


func apply_world_change(id: StringName) -> void:
	if id == &"" or world_changes.has(id):
		return
	world_changes[id] = true
	if id == &"sharp_runners":
		speed_mult = 1.1
		ice_grip_bonus = 0.8
	Events.world_changed.emit(id, tick)
