class_name ItemAmount
extends Resource
## An item and how many, used for costs and later for recipes.

@export var item: ItemData
@export_range(1, 999) var amount := 1
