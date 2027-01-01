class_name Interactable
extends PhysicsBody3D
## Base for anything the player can click. Needs a "Visual" child and a "PickArea"
## (Area3D on the interactable layer) covering what the mouse can hit.

const HIGHLIGHT := preload("res://materials/highlight.tres")

@export var display_name := "Object"
## Rough size, so reach is measured from the edge rather than the centre.
@export var radius := 0.5
## Makes right click prefer this over closer things, in metres.
@export var urgency := 0.0

@onready var visual: Node3D = $Visual
@onready var pick_area: Area3D = $PickArea


func prompt() -> String:
	return display_name


## Whether acting on this would do anything right now.
func can_interact(_player: Player) -> bool:
	return true


## What acting on this does, such as "Chop Tree".
func action_name(_player: Player) -> String:
	return "Use %s" % display_name


func set_highlighted(on: bool) -> void:
	VisualTools.set_overlay(visual, HIGHLIGHT if on else null)


func set_fade(amount: float) -> void:
	VisualTools.set_fade(visual, amount)


## Called when the player acts on this object.
func interact(_player: Player) -> void:
	pass
