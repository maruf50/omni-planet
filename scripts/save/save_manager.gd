class_name SaveManager
extends Node
## Writes and reads the save file. Raise VERSION and extend _migrate() when the format changes.

const VERSION := 4

@export var player: Player
@export var placer: BuildingPlacer
@export var camera_rig: CameraRig
@export var farm: Farm
@export var creatures: NightCreatures
@export var interiors: Interiors
@export var boat: Boat

var save_path := "user://save.json"


func save_game() -> bool:
	var resources := {}
	for node: ResourceNode in get_tree().get_nodes_in_group(&"resource_nodes"):
		if node.hits_left < node.hits:
			resources[String(node.save_id)] = {"hits": node.hits_left, "depleted_at": node.depleted_at}
	var buildings := []
	for building: Building in placer.container.get_children():
		buildings.append(building.to_save())
	var data := {
		"version": VERSION,
		"time": WorldClock.hours,
		"player": player.to_save(),
		"resources": resources,
		"buildings": buildings,
		"farm": farm.to_save(),
		"boat": boat.to_save(player.boat == boat),
		"indoors": {"building": interiors.building.uid, "outside": [interiors.outside.x, interiors.outside.y, interiors.outside.z]} if interiors.is_inside() else null,
	}

	# Write to a second file first, so a crash can't destroy the previous save.
	var temp_path := save_path + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	var ok := file != null and file.store_string(JSON.stringify(data, "\t"))
	if file:
		file.close()
	ok = ok and DirAccess.rename_absolute(temp_path, save_path) == OK
	EventBus.notice.emit("Game saved." if ok else "Could not save the game.")
	return ok


func load_game() -> bool:
	if not FileAccess.file_exists(save_path):
		EventBus.notice.emit("There is no saved game yet.")
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	data = _migrate(data)
	# Check everything before touching the world, so a bad file changes nothing.
	if not _is_valid(data):
		EventBus.notice.emit("This save can't be read.")
		return false
	_apply(data)
	EventBus.notice.emit("Game loaded.")
	return true


func _is_valid(data: Variant) -> bool:
	if not (data is Dictionary and data.get("version") is float and data.version == VERSION and data.get("time") is float):
		return false
	if not (data.get("player") is Dictionary and data.get("resources") is Dictionary and data.get("buildings") is Array):
		return false
	var saved_player: Dictionary = data.player
	if not (_is_vector(saved_player.get("position")) and saved_player.get("rotation") is float and saved_player.get("inventory") is Array):
		return false
	if not (saved_player.get("slot") is float and saved_player.get("vitals") is Dictionary and data.get("farm") is Array):
		return false
	for value: Variant in saved_player.vitals.values():
		if not value is float:
			return false
	for entry: Variant in data.resources.values():
		if not (entry is Dictionary and entry.get("hits") is float and entry.get("depleted_at") is float):
			return false
	for entry: Variant in data.farm:
		if not (entry is Dictionary and entry.get("cell") is Array and entry.cell.size() == 2 and entry.get("crop") is String
				and entry.cell.all(func(n: Variant) -> bool: return n is float) and entry.get("planted_at") is float):
			return false
	# Null means it's still at its mooring.
	var saved_boat: Variant = data.get("boat")
	if saved_boat != null and not (saved_boat is Dictionary and _is_vector(saved_boat.get("position"))
			and saved_boat.get("rotation") is float and saved_boat.get("sailing") is bool):
		return false
	var indoors: Variant = data.get("indoors")
	if indoors != null and not (indoors is Dictionary and indoors.get("building") is String and _is_vector(indoors.get("outside"))):
		return false
	for entry: Variant in data.buildings:
		if not (entry is Dictionary and entry.get("uid") is String and entry.get("id") is String
				and _is_vector(entry.get("position")) and entry.get("rotation") is float and entry.get("storage") is Array):
			return false
	return true


func _is_vector(value: Variant) -> bool:
	return value is Array and value.size() == 3 and value.all(func(n: Variant) -> bool: return n is float)


## Brings older saves up to the current format.
func _migrate(data: Variant) -> Variant:
	if not (data is Dictionary and data.get("version") is float):
		return data
	if data.version == 1.0:
		# Version 2 added time, farming, and the player's needs.
		data.version = 2.0
		data.time = WorldClock.START_HOUR
		data.farm = []
		if data.get("player") is Dictionary:
			data.player.slot = 0.0
			data.player.vitals = {}
		if data.get("resources") is Dictionary:
			for id: String in data.resources:
				data.resources[id] = {"hits": data.resources[id], "depleted_at": WorldClock.START_HOUR}
	if data.version == 2.0:
		# Version 3 added house interiors and storage.
		data.version = 3.0
		data.indoors = null
		if data.get("buildings") is Array:
			for building: Variant in data.buildings:
				if building is Dictionary:
					building.storage = []
	if data.version == 3.0:
		# Version 4 added the sea and the boat.
		data.version = 4.0
		data.boat = null
	return data


func _apply(data: Dictionary) -> void:
	placer.cancel()
	placer.hovered = null
	WorldClock.set_time(data.time)
	creatures.clear()
	interiors.close()
	player.from_save(data.player)
	farm.from_save(data.farm)
	boat.return_to_mooring()
	if data.boat != null:
		boat.place(Vector3(data.boat.position[0], data.boat.position[1], data.boat.position[2]), data.boat.rotation)
		if data.boat.sailing:
			player.ride(boat)
	for node: ResourceNode in get_tree().get_nodes_in_group(&"resource_nodes"):
		var saved: Dictionary = data.resources.get(String(node.save_id), {"hits": node.hits, "depleted_at": 0.0})
		node.set_hits_left(int(saved.hits))
		node.depleted_at = saved.depleted_at
	for building in placer.container.get_children():
		placer.container.remove_child(building)
		building.queue_free()
	for entry: Dictionary in data.buildings:
		var building_data: BuildingData = GameData.buildings.get(StringName(entry.id))
		if building_data == null:
			push_warning("Skipped unknown building in save: %s" % entry.id)
			continue
		var at: Array = entry.position
		var building := placer.spawn(building_data, Vector3(at[0], at[1], at[2]), entry.rotation, entry.uid)
		building.storage.from_save(entry.storage, GameData.items)
	if data.indoors != null:
		_return_indoors(data.indoors)
	camera_rig.snap_to_target()


func _return_indoors(data: Dictionary) -> void:
	var outside := Vector3(data.outside[0], data.outside[1], data.outside[2])
	for building: Building in placer.container.get_children():
		if building.uid == data.building and GameData.buildings[building.data_id].interior:
			interiors.open(building, outside)
			return
	player.position = outside
