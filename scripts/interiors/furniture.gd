class_name Furniture
extends Interactable
## Base for things to use in and around a house.

## What using it does, such as "Sleep until morning".
@export var action := "Use"


func prompt() -> String:
	return "%s\nClick: %s" % [display_name, action.to_lower()]


func action_name(_player: Player) -> String:
	return action
