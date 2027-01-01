class_name RecipeData
extends Resource
## Turns some items into another.

@export var id: StringName
@export var result: ItemData
@export_range(1, 99) var amount := 1
@export var ingredients: Array[ItemAmount] = []
## Lower numbers are listed first.
@export var order := 0


func cost_text() -> String:
	var parts: PackedStringArray = []
	for cost in ingredients:
		parts.append("%d %s" % [cost.amount, cost.item.display_name])
	return ", ".join(parts)


## Makes the item if possible. Returns why not, or "".
func craft(inventory: Inventory) -> String:
	var missing := inventory.missing_text(ingredients)
	if missing:
		return "You still need %s." % missing
	inventory.pay(ingredients)
	if inventory.space_for(result) < amount:
		for cost in ingredients:
			inventory.add(cost.item, cost.amount)
		return "Your inventory is full."
	inventory.add(result, amount)
	return ""
