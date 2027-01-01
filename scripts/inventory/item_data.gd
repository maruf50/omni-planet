class_name ItemData
extends Resource
## Defines one kind of item.

enum Category { RAW_MATERIAL, FOOD, SEED, TOOL, EQUIPMENT, CRAFTED, MONSTER_DROP, SPECIAL }

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var category := Category.RAW_MATERIAL
@export_range(1, 999) var stack_limit := 50
@export var base_value := 0
@export_group("Use")
## Tool it acts as when held, such as "hoe".
@export var tool: StringName
@export var hunger_restored := 0.0
@export var health_restored := 0.0
@export var attack_damage := 0.0
@export_group("Look")
@export var icon: Texture2D
## Shown as a coloured square until there is an icon.
@export var placeholder_color := Color.WHITE


func is_edible() -> bool:
	return hunger_restored > 0.0 or health_restored > 0.0
