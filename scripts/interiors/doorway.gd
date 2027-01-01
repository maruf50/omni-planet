class_name Doorway
extends Furniture
## A door between a building and its interior. Use it, or simply walk into it.
## The side people stand on is +Z. Needs a "Threshold" Area3D that notices the player.

const PUSH_TIME := 0.15

## On for the door inside, off for the one on the building.
@export var leads_outside := false

var _pushed := 0.0

@onready var _threshold: Area3D = $Threshold


func can_interact(player: Player) -> bool:
	return to_local(player.global_position).z > 0.0


func interact(player: Player) -> void:
	if can_interact(player):
		EventBus.doorway_used.emit(self)


func _physics_process(delta: float) -> void:
	_pushed = _pushed + delta if _is_walked_into() else 0.0
	if _pushed >= PUSH_TIME:
		_pushed = 0.0
		EventBus.doorway_used.emit(self)


func _is_walked_into() -> bool:
	for body in _threshold.get_overlapping_bodies():
		var player := body as Player
		if player and player.can_walk_through_doors() and player.move_direction.dot(-global_basis.z) > 0.6:
			return true
	return false
