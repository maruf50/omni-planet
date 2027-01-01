class_name SoilPlot
extends Interactable
## One square of tilled soil. Plant it, wait, then harvest.

var cell: Vector2i
var crop: CropData
var planted_at := 0.0

var _stage := -1
var _plant: Node3D

@onready var _plants: Node3D = $Visual/Plants


func _ready() -> void:
	add_to_group(&"soil_plots")
	WorldClock.ticked.connect(update_growth)


func prompt() -> String:
	if crop == null:
		return "Tilled soil\nSelect seeds and click to plant"
	if is_ripe():
		return "Click to harvest: %s" % crop.display_name
	return "%s  (%d%% grown)" % [crop.display_name, int(growth() * 100.0)]


func can_interact(player: Player) -> bool:
	return is_ripe() or (crop == null and _crop_in_hand(player) != null)


func action_name(player: Player) -> String:
	return "Harvest %s" % crop.display_name if crop else "Plant %s" % _crop_in_hand(player).display_name


## From 0 when planted to 1 when ripe.
func growth() -> float:
	return clampf((WorldClock.hours - planted_at) / crop.growth_hours, 0.0, 1.0) if crop else 0.0


func is_ripe() -> bool:
	return crop != null and growth() >= 1.0


func interact(player: Player) -> void:
	if crop == null:
		_try_plant(player)
	elif is_ripe():
		_harvest(player)


func plant(new_crop: CropData, at_time: float) -> void:
	crop = new_crop
	planted_at = at_time
	_stage = -1
	update_growth()


func update_growth() -> void:
	var stage := mini(int(growth() * (crop.stages.size() - 1)), crop.stages.size() - 1) if crop else -1
	if stage == _stage:
		return
	_stage = stage
	if _plant:
		_plant.free()
		_plant = null
	if stage >= 0:
		_plant = crop.stages[stage].instantiate()
		_plants.add_child(_plant)


func to_save() -> Dictionary:
	return {"cell": [cell.x, cell.y], "crop": String(crop.id) if crop else "", "planted_at": planted_at}


## The crop that the player's held seeds would grow, or null.
func _crop_in_hand(player: Player) -> CropData:
	var held := player.held_item()
	for candidate: CropData in GameData.crops.values():
		if held and candidate.seed_item == held:
			return candidate
	return null


func _try_plant(player: Player) -> void:
	var new_crop := _crop_in_hand(player)
	if new_crop:
		player.inventory.take_one(player.selected_slot)
		player.use_tool(&"", global_position)
		plant(new_crop, WorldClock.hours)


func _harvest(player: Player) -> void:
	var amount := randi_range(crop.yield_min, crop.yield_max)
	if player.inventory.space_for(crop.harvest_item) < amount or player.inventory.space_for(crop.seed_item) < crop.seeds_back:
		EventBus.notice.emit("Your inventory is full.")
		return
	player.use_tool(&"", global_position)
	player.inventory.add(crop.harvest_item, amount)
	player.inventory.add(crop.seed_item, crop.seeds_back)
	EventBus.item_collected.emit(crop.harvest_item, amount, global_position)
	crop = null
	update_growth()
