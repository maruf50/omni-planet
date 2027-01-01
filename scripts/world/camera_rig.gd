class_name CameraRig
extends Node3D
## Follows the player from a fixed isometric-style angle, and fades whatever hides them.

@export var target: Node3D
@export var pixel_view: PixelView
@export var follow_speed := 7.0
@export var min_zoom := 7.0
@export var max_zoom := 22.0
@export var zoom_step := 1.5
@export var hidden_fade := 0.7

var _active := true
var _zoom: float
## Where the camera sits relative to the rig. Move the Camera3D node to change the angle.
var _offset: Vector3
## How faded each object currently is.
var _fades: Dictionary = {}

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	_zoom = camera.size
	_offset = camera.position
	snap_to_target()


## Turned off while in first person.
func set_active(on: bool) -> void:
	_active = on
	if not on:
		for object in _fades:
			if is_instance_valid(object):
				object.call(&"set_fade", 0.0)
		_fades.clear()


## Changes the zoom at once and returns what it was.
func set_zoom(size: float) -> float:
	var before := _zoom
	_zoom = size
	camera.size = size
	return before


func snap_to_target() -> void:
	global_position = target.global_position


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if event.is_action_pressed("zoom_in"):
		_zoom = maxf(_zoom - zoom_step, min_zoom)
	elif event.is_action_pressed("zoom_out"):
		_zoom = minf(_zoom + zoom_step, max_zoom)


func _process(delta: float) -> void:
	global_position = global_position.lerp(target.global_position, 1.0 - exp(-follow_speed * delta))
	camera.size = lerpf(camera.size, _zoom, 1.0 - exp(-10.0 * delta))
	_snap_to_pixels()


## Moves the camera in whole art pixels, so still objects don't shimmer as it follows.
func _snap_to_pixels() -> void:
	var cell := pixel_view.world_cell_size(camera)
	var at := global_position + _offset
	var right := camera.global_basis.x
	var up := camera.global_basis.y
	at += right * (snappedf(at.dot(right), cell) - at.dot(right))
	at += up * (snappedf(at.dot(up), cell) - at.dot(up))
	camera.global_position = at


func _physics_process(delta: float) -> void:
	if not _active:
		return
	for object in _objects_hiding_target():
		_fades.get_or_add(object, 0.0)
		_fades[object] = minf(_fades[object] + delta * 8.0, hidden_fade)
	for object in _fades.keys():
		if not is_instance_valid(object):
			_fades.erase(object)
			continue
		object.call(&"set_fade", maxf(_fades[object], 0.0))
		_fades[object] -= delta * 4.0
		if _fades[object] <= 0.0:
			object.call(&"set_fade", 0.0)
			_fades.erase(object)


func _objects_hiding_target() -> Array[Node]:
	var found: Array[Node] = []
	# Check the head and the legs, so partly covered counts too.
	for height: float in [0.35, 1.1]:
		var from := target.global_position + Vector3.UP * height
		var query := PhysicsRayQueryParameters3D.create(from, from + camera.global_basis.z * 30.0, Layers.OCCLUDER)
		query.collide_with_areas = true
		query.hit_from_inside = true
		var exclude: Array[RID] = []
		for i in 6:
			query.exclude = exclude
			var hit := get_world_3d().direct_space_state.intersect_ray(query)
			if not hit:
				break
			exclude.append(hit.rid)
			var object: Node = hit.collider if hit.collider.has_method(&"set_fade") else hit.collider.get_parent()
			if object.has_method(&"set_fade") and object not in found:
				found.append(object)
	return found
