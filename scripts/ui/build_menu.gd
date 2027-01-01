class_name BuildMenu
extends PanelContainer
## Lists the buildings that can be placed, with their costs.

signal building_chosen(data: BuildingData)

var _inventory: Inventory

@onready var _list: HBoxContainer = %Buildings


func setup(inventory: Inventory) -> void:
	_inventory = inventory
	_inventory.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for data: BuildingData in GameData.buildings.values():
		var missing := _inventory.missing_text(data.costs)
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(220, 84)
		button.tooltip_text = data.description
		button.text = "%s\n%s\n%s" % [data.display_name, data.cost_text(),
				"Missing: " + missing if missing else "Ready to build"]
		button.pressed.connect(building_chosen.emit.bind(data))
		_list.add_child(button)
