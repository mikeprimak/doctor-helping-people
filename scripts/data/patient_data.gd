class_name PatientData
extends Resource
## One patient: where they are, what they need, what they say, and how the
## town changes once they are helped.

@export var id: StringName
@export var display_name := ""
## Colour of the placeholder portrait and story card.
@export var color := Color.WHITE
@export var location_ring_id: StringName
@export_multiline var symptom_text := ""
@export var required_items: Array[ItemData] = []
@export_multiline var hint_text := ""
@export_multiline var thank_you_text := ""
@export var world_change_id: StringName
## Shown when the world change happens, e.g. "The castle gates are open!"
@export var world_change_text := ""
## The to-do shown big on screen after meeting them, e.g. "Bring the
## Mother a warm blanket for her baby!"
@export_multiline var todo_text := ""
## What the doctor did, shown big on screen once they are helped.
@export_multiline var helped_text := ""
@export var card_before: Texture2D
@export var card_after: Texture2D
@export_multiline var card_before_caption := ""
@export_multiline var card_after_caption := ""
## Seconds from the call appearing to treatment: [3-star limit, 2-star limit].
@export var star_thresholds_seconds: Array[float] = [60.0, 120.0]
