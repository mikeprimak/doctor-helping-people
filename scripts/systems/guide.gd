class_name Guide
extends RefCounted
## Where the doctor should go next (design doc §10): the selected call's
## patient, or, if the bag lacks something they need, the nearest shop that
## has the first missing item.


## Returns {} when there is nowhere to point, otherwise
## {"ring": Ring, "item": ItemData or null, "label": String}.
static func target(town: Town, from: Vector3) -> Dictionary:
	if GameState.finished or GameState.level == null:
		return {}
	if GameState.home_call_active:
		var home: Ring = town.rings.get(GameState.level.home_ring_id)
		return {"ring": home, "item": null, "label": "Home!"} if home != null else {}
	var patient := GameState.selected
	if patient == null:
		return {}
	var missing := GameState.missing_items(patient.required_items)
	if missing.is_empty():
		var ring: Ring = town.rings.get(patient.location_ring_id)
		return {"ring": ring, "item": null, "label": patient.display_name} if ring != null else {}
	var item := missing[0]
	var best: Ring = null
	var best_dist := INF
	for id: StringName in town.rings:
		var ring: Ring = town.rings[id]
		if ring.kind != Ring.Kind.SHOP or ring.shop == null or ring.shop.item != item:
			continue
		var dist := ring.global_position.distance_squared_to(from)
		if dist < best_dist:
			best_dist = dist
			best = ring
	return {"ring": best, "item": item, "label": item.display_name} if best != null else {}
