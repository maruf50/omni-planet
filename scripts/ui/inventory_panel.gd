class_name InventoryPanel
extends PanelContainer
## Shows an inventory as a grid. Click one slot and then another to swap them.

var _inventory: Inventory
## Slot picked for swapping, or -1.
var _picked := -1

@onready var _grid: GridContainer = %Slots


func setup(inventory: Inventory) -> void:
	_inventory = inventory
	_inventory.changed.connect(_refresh)
	visibility_changed.connect(func() -> void:
		_picked = -1
		_refresh())
	_refresh()


func _refresh() -> void:
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	for i in _inventory.slots.size():
		var key := str(i + 1) if i < Player.HOTBAR_SIZE else ""
		var slot := SlotView.create(_inventory.slots[i], i == _picked, key)
		slot.pressed.connect(_on_slot_pressed.bind(i))
		_grid.add_child(slot)


func _on_slot_pressed(index: int) -> void:
	if _picked == -1:
		_picked = index if _inventory.slots[index] else -1
		_refresh()
	else:
		var from := _picked
		_picked = -1
		_inventory.swap(from, index)
