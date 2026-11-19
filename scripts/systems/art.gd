class_name Art
extends RefCounted
## Finds the picture for a thing by its file name, so art can be swapped by
## dropping a file in a folder. A .png beats the generated .svg of the same
## name. Returns null when there is no picture; callers fall back to a
## coloured tile, so the game still runs with no art at all.

static var _cache: Dictionary = {}


## The bag icon for an item (art/items/<id>).
static func item(id: StringName) -> Texture2D:
	return _find("res://art/items/%s" % id)


## Someone's face (art/people/<id>_sick or _happy).
static func head(id: StringName, happy: bool) -> Texture2D:
	return _find("res://art/people/%s_%s" % [id, "happy" if happy else "sick"])


## Someone's whole standing figure (art/people/<id>_sick_body or _happy_body).
static func body(id: StringName, happy: bool) -> Texture2D:
	return _find("res://art/people/%s_%s_body" % [id, "happy" if happy else "sick"])


## A townsperson's standing figure (art/townsfolk/<id>_calm_body or _wave_body).
static func townsfolk(id: StringName, waving: bool) -> Texture2D:
	return _find("res://art/townsfolk/%s_%s_body" % [id, "wave" if waving else "calm"])


## An animal, side on and facing right (art/animals/<name> or <name>_run).
static func animal(name: StringName, running: bool = false) -> Texture2D:
	return _find("res://art/animals/%s%s" % [name, "_run" if running else ""])


## A picture for a shop's hanging sign (art/signs/<name>).
static func sign(name: StringName) -> Texture2D:
	return _find("res://art/signs/%s" % name)


## A full illustration for a story card (art/cards/<id>_before or _after),
## if someone has drawn one.
static func card(id: StringName, after: bool) -> Texture2D:
	return _find("res://art/cards/%s_%s" % [id, "after" if after else "before"])


## A story still that belongs to no one person (art/cards/<name>): "intro",
## "home_before", "ending".
static func still(name: StringName) -> Texture2D:
	return _find("res://art/cards/%s" % name)


static func _find(base: String) -> Texture2D:
	if _cache.has(base):
		return _cache[base]
	var found: Texture2D = null
	for ext: String in ["png", "svg"]:
		var path := "%s.%s" % [base, ext]
		if ResourceLoader.exists(path):
			found = load(path) as Texture2D
			break
	_cache[base] = found
	return found
