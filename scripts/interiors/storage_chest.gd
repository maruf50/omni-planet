class_name StorageChest
extends Furniture
## Opens its building's storage.

## Given by the Interior it belongs to.
var inventory: Inventory


func interact(_player: Player) -> void:
	EventBus.storage_opened.emit(self, inventory)
