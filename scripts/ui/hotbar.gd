class_name Hotbar
extends HBoxContainer
## The first row of the inventory, always on screen. The selected item is the one in use.

var _player: Player


func setup(player: Player) -> void:
	_player = player
	_player.selection_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	for i in Player.HOTBAR_SIZE:
		var slot := SlotView.create(_player.inventory.slots[i], i == _player.selected_slot, str(i + 1))
		slot.pressed.connect(func() -> void: _player.selected_slot = i)
		add_child(slot)
