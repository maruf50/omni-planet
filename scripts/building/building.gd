class_name Building
extends StaticBody3D
## A placed building.

const STORAGE_SIZE := 24

var uid: String
var data_id: StringName
## What is kept in the chest inside.
var storage := Inventory.new(STORAGE_SIZE)


func set_highlighted(on: bool) -> void:
	VisualTools.set_overlay($Visual, Interactable.HIGHLIGHT if on else null)


func set_fade(amount: float) -> void:
	VisualTools.set_fade(self, amount)


func to_save() -> Dictionary:
	return {
		"uid": uid,
		"id": String(data_id),
		"position": [position.x, position.y, position.z],
		"rotation": rotation.y,
		"storage": storage.to_save(),
	}
