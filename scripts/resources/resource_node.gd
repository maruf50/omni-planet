class_name ResourceNode
extends Interactable
## A tree, rock or similar that gives items when hit, then runs out.

## Unique and never changed, because saves refer to it.
@export var save_id: StringName
@export var item: ItemData
@export var amount_per_hit := 2
@export var hits := 3
## Which tool the player swings: "axe" or "pickaxe". Empty means picked by hand.
@export var tool: StringName = &"axe"
## Given along with the last hit, such as seeds from a wild plant.
@export var bonus_item: ItemData
@export var bonus_amount := 0
## Game hours until it grows back. 0 means never.
@export var regrow_hours := 0.0
## For things that stay standing once picked, such as a coconut palm.
@export var solid_when_empty := false

var hits_left: int
## Game time when it ran out.
var depleted_at := 0.0

## Shown once used up, such as a stump.
@onready var _depleted_visual: Node3D = $DepletedVisual
@onready var _collision: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	add_to_group(&"resource_nodes")
	set_hits_left(hits)
	if regrow_hours > 0.0:
		WorldClock.ticked.connect(_try_regrow)


func prompt() -> String:
	if picked_by_hand():
		return "Click to pick: %s" % display_name
	return "%s  (%d/%d)" % [display_name, hits_left, hits]


func can_interact(_player: Player) -> bool:
	return hits_left > 0


func action_name(_player: Player) -> String:
	if picked_by_hand():
		return "Pick %s" % display_name
	return "%s %s  (%d/%d)" % ["Mine" if tool == &"pickaxe" else "Chop", display_name, hits_left, hits]


func picked_by_hand() -> bool:
	return tool == &""


func interact(player: Player) -> void:
	if hits_left <= 0:
		return
	if player.inventory.space_for(item) < amount_per_hit:
		EventBus.notice.emit("Your inventory is full.")
		return
	if not picked_by_hand() and not player.try_work():
		return
	player.use_tool(tool, global_position)
	player.inventory.add(item, amount_per_hit)
	EventBus.item_collected.emit(item, amount_per_hit, global_position)
	set_hits_left(hits_left - 1)
	if hits_left == 0:
		depleted_at = WorldClock.hours
		if bonus_item:
			player.inventory.add(bonus_item, bonus_amount)
	_shake()


func set_hits_left(value: int) -> void:
	hits_left = clampi(value, 0, hits)
	var available := hits_left > 0
	visual.visible = available
	_depleted_visual.visible = not available
	_collision.set_deferred(&"disabled", not (available or solid_when_empty))
	var layer := Layers.INTERACTABLE | Layers.OCCLUDER if available else (Layers.OCCLUDER if solid_when_empty else 0)
	pick_area.set_deferred(&"collision_layer", layer)


func set_fade(amount: float) -> void:
	VisualTools.set_fade(self, amount)


func _try_regrow() -> void:
	if hits_left > 0 or WorldClock.hours - depleted_at < regrow_hours:
		return
	if solid_when_empty:
		set_hits_left(hits)
		return
	# Not through the floor of a building.
	var query := PhysicsPointQueryParameters3D.new()
	query.position = global_position + Vector3.UP * 0.5
	query.collision_mask = Layers.OBSTACLES
	if get_world_3d().direct_space_state.intersect_point(query, 1).is_empty():
		set_hits_left(hits)


func _shake() -> void:
	var tween := create_tween()
	for angle: float in [0.06, -0.045, 0.02, 0.0]:
		tween.tween_property(visual, ^"rotation:z", angle, 0.06)
