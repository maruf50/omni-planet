class_name BuildingData
extends Resource
## Defines one kind of building.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var scene: PackedScene
## Loaded when the player goes in through the door. Empty means it can't be entered.
@export var interior: PackedScene
@export var costs: Array[ItemAmount] = []
## Width, height and depth used to check for free space.
@export var footprint := Vector3(4, 3, 4)
## Largest height difference allowed under the footprint, in metres.
@export var max_unevenness := 0.6


func cost_text() -> String:
	var parts: PackedStringArray = []
	for cost in costs:
		parts.append("%d %s" % [cost.amount, cost.item.display_name])
	return ", ".join(parts)
