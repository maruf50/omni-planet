class_name Seat
extends Furniture
## Something to sit on. The "Rest" marker is where the character goes, facing -Z.


func interact(player: Player) -> void:
	player.rest($Rest.global_transform, &"sit")
