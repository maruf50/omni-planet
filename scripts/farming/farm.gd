class_name Farm
extends Node3D
## Turns ground into soil with a hoe, and keeps track of every plot.

const PLOT := preload("res://scenes/farming/soil_plot.tscn")
const GHOST := preload("res://materials/ghost.tres")
## Matches how far away soil can be planted: the player's reach plus the plot's radius.
const REACH := 3.0
const MAX_UNEVENNESS := 0.25
const TILL_INTERVAL := 0.5

@export var player: Player
@export var terrain: Terrain

## Why the square under the mouse can't be tilled. Empty when it can.
var problem := ""
var is_aiming := false

var _plots: Dictionary[Vector2i, SoilPlot] = {}
var _cooldown := 0.0
var _material: ShaderMaterial

@onready var _cursor: MeshInstance3D = $Cursor


func _ready() -> void:
	_material = GHOST.duplicate()
	_cursor.material_override = _material


func _physics_process(delta: float) -> void:
	_cooldown -= delta
	_cursor.visible = false
	var held := player.held_item()
	is_aiming = held != null and held.tool == &"hoe" and player.interactor.enabled and not player.interactor.target \
			and not player.interactor.is_over_ui()
	if not is_aiming:
		return
	var hit := MouseRay.cast(get_viewport().get_camera_3d(), player.interactor.aim_position(), Layers.TERRAIN)
	if not hit:
		is_aiming = false
		return
	var cell := cell_at(hit.position)
	problem = check_cell(cell)
	_cursor.visible = true
	_cursor.position = centre_of(cell) + Vector3.UP * 0.06
	_material.set_shader_parameter(&"color", BuildingPlacer.VALID_COLOR if problem == "" else BuildingPlacer.INVALID_COLOR)
	if player.interactor.held and _cooldown <= 0.0 and problem == "" and player.try_work():
		_cooldown = TILL_INTERVAL
		player.use_tool(&"hoe", centre_of(cell))
		add_plot(cell)


func cell_at(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x), floori(at.z))


func centre_of(cell: Vector2i) -> Vector3:
	var x := cell.x + 0.5
	var z := cell.y + 0.5
	return Vector3(x, terrain.height_at(x, z), z)


func check_cell(cell: Vector2i) -> String:
	var centre := centre_of(cell)
	if not terrain.is_playable(centre):
		return "Outside the area you can farm."
	if terrain.sand_at(centre.x, centre.z) > 0.3:
		return "Nothing grows in sand."
	if _plots.has(cell):
		return "Already tilled."
	var offset := centre - player.global_position
	if Vector2(offset.x, offset.z).length() > REACH:
		return "Too far away. Move closer."
	var low := INF
	var high := -INF
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var height := terrain.height_at(cell.x + corner.x, cell.y + corner.y)
		low = minf(low, height)
		high = maxf(high, height)
	if high - low > MAX_UNEVENNESS:
		return "The ground is too steep here."
	if _is_blocked(centre):
		return "Something is in the way."
	return ""


func add_plot(cell: Vector2i) -> SoilPlot:
	var plot: SoilPlot = PLOT.instantiate()
	plot.cell = cell
	plot.position = centre_of(cell)
	_plots[cell] = plot
	add_child(plot)
	for meadow: Meadow in get_tree().get_nodes_in_group(&"meadows"):
		meadow.clear_around(plot.position, 0.6)
	return plot


func remove_plot(plot: SoilPlot) -> void:
	_plots.erase(plot.cell)
	remove_child(plot)
	plot.queue_free()


func plots() -> Array[SoilPlot]:
	return _plots.values()


func to_save() -> Array:
	return plots().map(func(plot: SoilPlot) -> Dictionary: return plot.to_save())


func from_save(data: Array) -> void:
	for plot in plots():
		remove_plot(plot)
	for entry: Dictionary in data:
		var plot := add_plot(Vector2i(int(entry.cell[0]), int(entry.cell[1])))
		var crop: CropData = GameData.crops.get(StringName(entry.crop))
		if crop:
			plot.plant(crop, entry.planted_at)


func _is_blocked(centre: Vector3) -> bool:
	# Includes things that were picked, since they grow back.
	for node: ResourceNode in get_tree().get_nodes_in_group(&"resource_nodes"):
		if (node.hits_left > 0 or node.regrow_hours > 0.0) and node.global_position.distance_to(centre) < 0.75:
			return true
	var box := BoxShape3D.new()
	box.size = Vector3(0.9, 1.0, 0.9)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform.origin = centre + Vector3.UP * 0.5
	query.collision_mask = Layers.OBSTACLES
	return not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
