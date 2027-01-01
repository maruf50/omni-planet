class_name StoragePanel
extends PanelContainer
## Shows a chest above the player's inventory. Clicking a stack moves it to the other one.

var _player_items: Inventory
var _stored: Inventory

@onready var _stored_grid: GridContainer = %StoredSlots
@onready var _player_grid: GridContainer = %CarriedSlots


func setup(player_items: Inventory) -> void:
	_player_items = player_items
	_player_items.changed.connect(_refresh)


func open(title: String, stored: Inventory) -> void:
	if _stored and _stored.changed.is_connected(_refresh):
		_stored.changed.disconnect(_refresh)
	_stored = stored
	_stored.changed.connect(_refresh)
	%StorageTitle.text = title
	show()
	_refresh()


func _refresh() -> void:
	if visible and _stored:
		_fill(_stored_grid, _stored, _player_items)
		_fill(_player_grid, _player_items, _stored)


func _fill(grid: GridContainer, from: Inventory, to: Inventory) -> void:
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	for i in from.slots.size():
		var slot := SlotView.create(from.slots[i])
		slot.pressed.connect(_move.bind(from, i, to))
		grid.add_child(slot)


func _move(from: Inventory, index: int, to: Inventory) -> void:
	if from.slots[index] and not from.move_to(index, to):
		EventBus.notice.emit("There's no room for that.")
