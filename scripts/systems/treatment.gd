class_name Treatment
extends Node
## Turns ring events into what happens: driving through a shop's item puts
## it in the bag; stopping by someone treats them if the bag has what they
## need (items used up, world change fired), and otherwise they say what is
## wrong so the doctor can go and find it; home ends the night.

var calls: CallManager


func _ready() -> void:
	Events.shop_ring_stopped.connect(_on_shop)
	Events.patient_ring_stopped.connect(_on_patient)
	Events.home_ring_stopped.connect(_on_home)


func _on_shop(shop: ShopData) -> void:
	# Driving through an item you already carry does nothing, so passing the
	# same shop again never pushes something useful out of the bag.
	if GameState.finished or GameState.bag.has(shop.item):
		return
	GameState.add_item(shop.item)


func _on_patient(patient: PatientData) -> void:
	if GameState.finished or not GameState.active_calls.has(patient):
		return
	var first_meeting := not GameState.met.has(patient.id)
	if first_meeting:
		GameState.met.append(patient.id)
	if not GameState.missing_items(patient.required_items).is_empty():
		# Not yet. They say what hurts; from now on they are on the list.
		if calls != null:
			calls.select(patient)
		if first_meeting:
			Events.patient_met.emit(patient, GameState.tick)
		Events.hint_shown.emit(patient)
		Events.call_list_changed.emit()
		return
	GameState.consume_items(patient.required_items)
	GameState.treated.append(patient.id)
	Events.patient_treated.emit(patient, GameState.tick)
	GameState.apply_world_change(patient.world_change_id)


func _on_home() -> void:
	if GameState.finished or not GameState.home_call_active:
		return
	GameState.finish_tick = GameState.tick
	GameState.finished = true
	Events.run_finished.emit(GameState.tick)
