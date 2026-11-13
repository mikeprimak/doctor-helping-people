class_name CallManager
extends Node
## Puts the people who need help on the map. Everyone is out there from the
## start (the level's max_active_calls covers them all) and can be helped
## in any order; once all are helped the "Go Home!" call appears.


func _ready() -> void:
	Events.patient_treated.connect(_on_patient_treated)


func begin() -> void:
	_fill()


func select(patient: PatientData) -> void:
	if patient == null or not GameState.active_calls.has(patient) or GameState.selected == patient:
		return
	GameState.selected = patient
	Events.call_list_changed.emit()


func cycle(step: int) -> void:
	var calls := GameState.active_calls
	if calls.size() < 2:
		return
	var at := calls.find(GameState.selected)
	select(calls[posmod(at + step, calls.size())])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"call_next"):
		cycle(1)
	elif event.is_action_pressed(&"call_prev"):
		cycle(-1)


func _on_patient_treated(patient: PatientData, _tick: int) -> void:
	GameState.active_calls.erase(patient)
	_fill()


func _fill() -> void:
	var level := GameState.level
	while GameState.active_calls.size() < level.max_active_calls and GameState.queue_index < level.patients.size():
		var patient := level.patients[GameState.queue_index]
		GameState.queue_index += 1
		GameState.active_calls.append(patient)
		Events.call_started.emit(patient, GameState.tick)
	if not GameState.active_calls.has(GameState.selected):
		GameState.selected = GameState.active_calls[0] if not GameState.active_calls.is_empty() else null
	if GameState.active_calls.is_empty() and not GameState.home_call_active:
		GameState.home_call_active = true
		Events.home_call_started.emit(GameState.tick)
	Events.call_list_changed.emit()
