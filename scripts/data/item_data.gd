class_name ItemData
extends Resource
## Something the doctor carries in the bag.

@export var id: StringName
@export var display_name := ""
## How it reads in "You gave the Baker ___": "a warm blanket", "some honey".
## Empty means "the" and the name.
@export var given_name := ""
@export var icon: Texture2D
## Colour of the placeholder chip shown until an icon exists.
@export var color := Color.WHITE
