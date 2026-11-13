extends Node
## Global signal bus (design doc §13.7 and §14.3). Gameplay events carry the
## run tick they happened on, so splits and ghosts can be built on them later.

@warning_ignore_start("unused_signal")

# Run events (the speedrun event log).
signal call_started(patient: PatientData, tick: int)
signal home_call_started(tick: int)
signal item_picked(item: ItemData, tick: int)
signal patient_met(patient: PatientData, tick: int)
signal patient_treated(patient: PatientData, tick: int)
signal world_changed(id: StringName, tick: int)
signal run_finished(tick: int)

# Rings: the sleigh stopped inside one.
signal shop_ring_stopped(shop: ShopData)
signal patient_ring_stopped(patient: PatientData)
signal home_ring_stopped()
signal refill_ring_entered()

# State changes the UI listens to.
signal bag_changed()
signal bag_item_replaced(item: ItemData)
signal call_list_changed()
signal hint_shown(patient: PatientData)
signal message(title: String, text: String, color: Color)

signal restart_requested()
