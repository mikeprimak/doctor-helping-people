class_name ShopData
extends Resource
## A shop ring. Each gives exactly one item type. `id` is also the ring id
## the town uses to place it.

@export var id: StringName
@export var display_name := ""
@export var item: ItemData
