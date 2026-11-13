class_name LevelConfig
extends Resource
## One night: who calls, in what order, and how the clock runs.

## Patients in the fixed order their calls appear.
@export var patients: Array[PatientData] = []
@export var shops: Array[ShopData] = []
@export var max_active_calls := 3
@export var bag_slots := 4
## Minutes since midnight. 6:00 PM is 1080, midnight is 1440.
@export var clock_start_minutes := 1080.0
@export var clock_end_minutes := 1440.0
## 0.5 means twelve real minutes from 6 PM to midnight.
@export var game_minutes_per_second := 0.5
@export var home_ring_id: StringName = &"home"
