class_name CropData
extends Resource
## Defines one kind of crop.

@export var id: StringName
@export var display_name: String
@export var seed_item: ItemData
@export var harvest_item: ItemData
## Game hours from planting to harvest.
@export var growth_hours := 12.0
## Looks from sprout to fully grown, spread evenly over the growth time.
@export var stages: Array[PackedScene] = []
@export var yield_min := 2
@export var yield_max := 3
## Seeds given back at harvest, so a field can keep going.
@export var seeds_back := 1
