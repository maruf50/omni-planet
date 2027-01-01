class_name Interior
extends Node3D
## The inside of a building. Parts in the "cutaway" group are the near walls and ceiling:
## hidden from above so you can see in, and shown in first person.

const WINDOW := preload("res://materials/window_inside.tres")
const WINDOW_DAY := Color(0.72, 0.89, 0.9)
const WINDOW_NIGHT := Color(0.16, 0.2, 0.36)

## Where the player arrives, facing -Z.
@onready var entrance: Marker3D = $Entrance


func _ready() -> void:
	WorldClock.ticked.connect(_update_windows)
	_update_windows()


func setup(building: Building) -> void:
	for child in get_children():
		if child is StorageChest:
			child.inventory = building.storage


func set_first_person(on: bool) -> void:
	for node in get_tree().get_nodes_in_group(&"cutaway"):
		if is_ancestor_of(node):
			if node is CollisionShape3D:
				node.disabled = not on
			else:
				node.visible = on


func _update_windows() -> void:
	var color := WINDOW_NIGHT.lerp(WINDOW_DAY, DayCycle.daylight(WorldClock.hour_of_day()))
	WINDOW.set_shader_parameter(&"lit_color", color)
	WINDOW.set_shader_parameter(&"shadow_color", color)
