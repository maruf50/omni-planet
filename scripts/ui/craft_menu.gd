class_name CraftMenu
extends PanelContainer
## Lists recipes and makes them.

var _inventory: Inventory

@onready var _list: HBoxContainer = %Recipes


func setup(inventory: Inventory) -> void:
	_inventory = inventory
	_inventory.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var recipes: Array = GameData.recipes.values()
	recipes.sort_custom(func(a: RecipeData, b: RecipeData) -> bool: return a.order < b.order)
	for recipe: RecipeData in recipes:
		var missing := _inventory.missing_text(recipe.ingredients)
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(200, 84)
		button.tooltip_text = recipe.result.description
		button.text = "%s\n%s\n%s" % [recipe.result.display_name, recipe.cost_text(),
				"Missing: " + missing if missing else "Ready to make"]
		button.pressed.connect(_craft.bind(recipe))
		_list.add_child(button)


func _craft(recipe: RecipeData) -> void:
	var problem := recipe.craft(_inventory)
	EventBus.notice.emit(problem if problem else "You made: %s" % recipe.result.display_name)
