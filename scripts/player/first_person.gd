class_name FirstPerson
extends Node3D
## Switches between the normal view and looking through the character's eyes.

signal changed(active: bool)

@export var player: Player
@export var camera_rig: CameraRig
@export var pixel_view: PixelView
@export var sun: DirectionalLight3D
@export var world_environment: WorldEnvironment
@export var eye_height := 1.35
@export var mouse_sensitivity := 0.0025
@export_range(0.0, 89.0) var max_pitch := 80.0

var active := false
## Set by the interface while a menu needs the mouse pointer.
var menu_open := false
## Automated tests turn this off so they don't take over the real mouse.
var capture_mouse := true

var _yaw := 0.0
var _pitch := 0.0
var _previous := Vector3.ZERO
var _current := Vector3.ZERO
var _normal_blur: float
var _normal_shadow_distance: float

@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
	_normal_blur = pixel_view.blur
	_normal_shadow_distance = sun.directional_shadow_max_distance


func _exit_tree() -> void:
	if active and capture_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_view"):
		set_active(not active)
	elif active and event is InputEventKey and event.is_action_pressed("cancel"):
		set_active(false)


func _input(event: InputEvent) -> void:
	if active and not menu_open and event is InputEventMouseMotion:
		_yaw = wrapf(_yaw - event.relative.x * mouse_sensitivity, -PI, PI)
		var limit := deg_to_rad(max_pitch)
		_pitch = clampf(_pitch - event.relative.y * mouse_sensitivity, -limit, limit)


## Looks straight ahead in a direction.
func face(yaw: float) -> void:
	_yaw = yaw
	_pitch = -0.15


func set_active(on: bool) -> void:
	if on == active:
		return
	active = on
	if on:
		_yaw = player.visual.rotation.y
		_pitch = -0.15
		_previous = player.global_position
		_current = _previous
		_place_camera()
		_camera.make_current()
	else:
		camera_rig.snap_to_target()
		camera_rig.camera.make_current()
	camera_rig.set_active(not on)
	player.interactor.aim_at_centre = on
	player.visual.set_first_person(_camera if on else null)
	# The miniature blur and plain backdrop only make sense from above.
	pixel_view.blur = 0.0 if on else _normal_blur
	sun.directional_shadow_max_distance = 45.0 if on else _normal_shadow_distance
	world_environment.environment.background_mode = Environment.BG_SKY if on else Environment.BG_COLOR
	_update_mouse()
	changed.emit(on)


func _physics_process(_delta: float) -> void:
	_previous = _current
	_current = player.global_position
	if _previous.distance_to(_current) > 2.0:
		_previous = _current


func _process(_delta: float) -> void:
	if active:
		_place_camera()
		player.visual.rotation.y = _yaw
	_update_mouse()


func _place_camera() -> void:
	# Blend between physics steps, so turning and walking stay smooth on fast screens.
	var at := _previous.lerp(_current, Engine.get_physics_interpolation_fraction())
	_camera.global_position = at + Vector3.UP * eye_height
	_camera.rotation = Vector3(_pitch, _yaw, 0.0)


func _update_mouse() -> void:
	if not capture_mouse:
		return
	var wanted := Input.MOUSE_MODE_CAPTURED if active and not menu_open else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != wanted:
		Input.mouse_mode = wanted
