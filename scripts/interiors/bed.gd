class_name Bed
extends Furniture
## Sleeps until morning. The "Rest" marker is where the feet go.


func interact(_player: Player) -> void:
	EventBus.sleep_requested.emit($Rest.global_transform)
