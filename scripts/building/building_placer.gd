class_name BuildingPlacer
extends Node3D
## Shows a building preview under the mouse, checks the spot and places it.
## Also moves buildings that are already placed.

signal placement_started(data: BuildingData)
signal placement_ended
## Empty problem means the spot is valid.
signal status_changed(problem: String)

const GHOST := preload("res://materials/ghost.tres")
const VALID_COLOR := Color(0.45, 0.9, 0.5, 0.6)
const INVALID_COLOR := Color(0.95, 0.35, 0.3, 0.6)
## Turn per press of R, and per notch of the mouse wheel.
const KEY_TURN := PI / 4.0
const WHEEL_TURN := PI / 12.0
const SNAP := 1.0
const MAX_DISTANCE := 25.0
## How see-through a building is while it is being moved.
const MOVING_FADE := 0.7

## Where finished buildings are added.
@export var container: Node3D
@export var player: Player
@export var terrain: Terrain
@export var farm: Farm

var data: BuildingData
var problem := ""
## The placed building under the mouse, when nothing is being placed.
var hovered: Building

var _ghost: Building
## The building being moved, or null when placing a new one. It stays put until confirmed.
var _moving: Building
var _material: ShaderMaterial
## Kept between buildings, so a row of houses can face the same way.
var _angle := 0.0


func is_active() -> bool:
	return data != null


func is_moving() -> bool:
	return _moving != null


func start(building: BuildingData) -> void:
	cancel()
	_set_hovered(null)
	data = building
	_material = GHOST.duplicate()
	_ghost = data.scene.instantiate()
	# A preview shouldn't be solid or have a working door.
	_ghost.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(_ghost)
	VisualTools.set_override(_ghost, _material)
	player.interactor.enabled = false
	placement_started.emit(data)


func start_move(building: Building) -> void:
	var building_data: BuildingData = GameData.buildings.get(building.data_id)
	if building_data == null:
		return
	start(building_data)
	_moving = building
	_angle = building.rotation.y


func cancel() -> void:
	if not is_active():
		return
	if _moving:
		_moving.set_fade(0.0)
		_moving = null
	data = null
	_ghost.queue_free()
	_ghost = null
	player.update_interactor()
	placement_ended.emit()


func confirm() -> void:
	_update_preview()
	if problem != "":
		EventBus.notice.emit(problem)
		return
	for plot in farm.plots():
		if _covers(plot.global_position):
			farm.remove_plot(plot)
	if _moving:
		_moving.position = _ghost.position
		_moving.rotation.y = _angle
		EventBus.notice.emit("%s moved!" % data.display_name)
		cancel()
		return
	player.inventory.pay(data.costs)
	var building := spawn(data, _ghost.position, _angle, _new_uid())
	EventBus.building_placed.emit(building)
	EventBus.notice.emit("%s built!" % data.display_name)
	cancel()


func spawn(building_data: BuildingData, at: Vector3, angle: float, uid: String) -> Building:
	var building: Building = building_data.scene.instantiate()
	building.uid = uid
	building.data_id = building_data.id
	building.position = at
	building.rotation.y = angle
	container.add_child(building)
	return building


func _unhandled_input(event: InputEvent) -> void:
	if not is_active():
		if hovered and event.is_action_pressed("move_building"):
			start_move(hovered)
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact"):
		confirm()
	elif event.is_action_pressed("cancel"):
		cancel()
	elif event.is_action_pressed("rotate_building"):
		_turn(KEY_TURN)
	elif event.is_action_pressed("zoom_in"):
		# The wheel turns the building instead of zooming while placing.
		_turn(WHEEL_TURN)
	elif event.is_action_pressed("zoom_out"):
		_turn(-WHEEL_TURN)
	else:
		return
	get_viewport().set_input_as_handled()


func _turn(amount: float) -> void:
	_angle = wrapf(_angle + amount, 0.0, TAU)


func _physics_process(_delta: float) -> void:
	if is_active():
		_update_preview()
		if _moving:
			_moving.set_fade(MOVING_FADE)
	else:
		_set_hovered(_find_building_under_mouse())


func _find_building_under_mouse() -> Building:
	if not player.interactor.enabled or player.interactor.target or player.interactor.is_over_ui():
		return null
	var hit := MouseRay.cast(get_viewport().get_camera_3d(), player.interactor.aim_position(), Layers.OCCLUDER, true)
	if not hit:
		return null
	# The roof is an area inside the building; the walls are the building itself.
	return hit.collider as Building if hit.collider is Building else hit.collider.get_parent() as Building


func _set_hovered(building: Building) -> void:
	if building == hovered:
		return
	if is_instance_valid(hovered):
		hovered.set_highlighted(false)
	hovered = building
	if hovered:
		hovered.set_highlighted(true)


func _update_preview() -> void:
	var found := _check_spot()
	_material.set_shader_parameter(&"color", VALID_COLOR if found == "" else INVALID_COLOR)
	if found != problem:
		problem = found
	status_changed.emit(problem)


## Moves the preview and returns why the spot is not allowed, or "".
func _check_spot() -> String:
	var hit := MouseRay.cast(get_viewport().get_camera_3d(), player.interactor.aim_position(), Layers.TERRAIN)
	if not hit:
		# A ray landing exactly on a corner of the ground mesh can slip through.
		hit = MouseRay.cast(get_viewport().get_camera_3d(), player.interactor.aim_position() + Vector2(0.4, 0.3), Layers.TERRAIN)
	_ghost.visible = not hit.is_empty()
	if not hit:
		return "Point at the ground."
	var at: Vector3 = hit.position
	if at.distance_to(player.global_position) > MAX_DISTANCE:
		_ghost.visible = false
		return "Too far away."
	if Input.is_action_pressed("snap_building"):
		at = at.snapped(Vector3(SNAP, 0.0, SNAP))

	# Sit on the highest ground under the footprint; the foundation fills the rest.
	var footprint := Transform3D(Basis(Vector3.UP, _angle), at)
	var low := INF
	var high := -INF
	var in_bounds := true
	for x: float in [-0.5, 0.0, 0.5]:
		for z: float in [-0.5, 0.0, 0.5]:
			var point := footprint * Vector3(x * data.footprint.x, 0.0, z * data.footprint.z)
			var height := terrain.height_at(point.x, point.z)
			low = minf(low, height)
			high = maxf(high, height)
			in_bounds = in_bounds and terrain.is_playable(point)
	at.y = high
	_ghost.position = at
	_ghost.rotation.y = _angle

	if not in_bounds:
		return "Outside the area you can build in."
	if high - low > data.max_unevenness:
		return "The ground is too steep here."
	var blocker := _find_blocker(at)
	if blocker is Player:
		return "You are standing in the way."
	if blocker:
		return "Something is in the way."
	# Small things like mushrooms don't block movement, but shouldn't end up under a floor.
	for node: ResourceNode in get_tree().get_nodes_in_group(&"resource_nodes"):
		if node.picked_by_hand() and node.hits_left > 0 and _covers(node.global_position):
			return "Pick the %s here first." % node.display_name.to_lower()
	for plot in farm.plots():
		if plot.crop and _covers(plot.global_position):
			return "Crops are growing here."
	if _moving:
		return ""
	var missing := player.inventory.missing_text(data.costs)
	return "You still need %s." % missing if missing else ""


## Whether a point is under the preview.
func _covers(point: Vector3) -> bool:
	var local := _ghost.transform.affine_inverse() * point
	return absf(local.x) < data.footprint.x * 0.5 + 0.3 and absf(local.z) < data.footprint.z * 0.5 + 0.3


func _find_blocker(at: Vector3) -> Object:
	var box := BoxShape3D.new()
	box.size = data.footprint
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = Transform3D(Basis(Vector3.UP, _angle), at + Vector3.UP * data.footprint.y * 0.5)
	query.collision_mask = Layers.OBSTACLES | Layers.PLAYER
	if _moving:
		query.exclude = [_moving.get_rid()]
	var hits := get_world_3d().direct_space_state.intersect_shape(query, 1)
	return hits[0].collider if hits else null


func _new_uid() -> String:
	return "%x-%08x" % [int(Time.get_unix_time_from_system() * 1000.0), randi()]
