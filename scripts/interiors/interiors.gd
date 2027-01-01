class_name Interiors
extends Node3D
## Loads a building's interior scene when the player goes in, and removes it when they leave.
## Interiors sit far from the map, so the world outside carries on as usual.

signal changed

const BACKDROP := Color(0.15, 0.12, 0.13)
const WAKE_HOUR := 7.0

@export var player: Player
@export var placer: BuildingPlacer
@export var creatures: NightCreatures
@export var camera_rig: CameraRig
@export var first_person: FirstPerson
@export var day_cycle: DayCycle
@export var world_environment: WorldEnvironment
@export var zoom := 7.5

## Set by the interface.
var screen_fade: ScreenFade

var current: Interior
var building: Building
## Where the player goes back to.
var outside := Vector3.ZERO
## True while the screen is fading, when saving and loading have to wait.
var busy := false

var _outside_zoom: float
var _outside_backdrop: Color


func _ready() -> void:
	EventBus.doorway_used.connect(_on_doorway_used)
	EventBus.sleep_requested.connect(_sleep)
	EventBus.player_fainted.connect(close)
	first_person.changed.connect(func(on: bool) -> void:
		if current:
			current.set_first_person(on))


func is_inside() -> bool:
	return current != null


## Swaps to a building's interior without moving the player.
func open(new_building: Building, outside_position: Vector3) -> void:
	close()
	placer.cancel()
	creatures.clear()
	building = new_building
	outside = outside_position
	current = GameData.buildings[building.data_id].interior.instantiate()
	add_child(current)
	current.setup(building)
	current.set_first_person(first_person.active)
	day_cycle.indoors = true
	var environment := world_environment.environment
	_outside_backdrop = environment.background_color
	environment.background_color = BACKDROP
	_outside_zoom = camera_rig.set_zoom(zoom)
	changed.emit()


## Swaps back to the outdoors without moving the player.
func close() -> void:
	if not current:
		return
	remove_child(current)
	current.queue_free()
	current = null
	building = null
	day_cycle.indoors = false
	world_environment.environment.background_color = _outside_backdrop
	camera_rig.set_zoom(_outside_zoom)
	changed.emit()


func _on_doorway_used(door: Doorway) -> void:
	if busy:
		return
	var target := door.get_parent() as Building
	if not door.leads_outside and (target == null or GameData.buildings[target.data_id].interior == null):
		return
	_begin()
	await screen_fade.cover()
	if door.leads_outside:
		# Come out facing away from the door.
		var back := outside
		var away := back - building.global_position
		close()
		_place_player(back, atan2(-away.x, -away.z))
	else:
		open(target, player.position)
		_place_player(current.entrance.global_position, current.entrance.global_rotation.y)
	await screen_fade.reveal()
	_end()


func _sleep(bed: Transform3D) -> void:
	if busy:
		return
	_begin()
	player.rest(bed, &"lie")
	await get_tree().create_timer(0.7).timeout
	await screen_fade.cover()
	var hours := fposmod(WAKE_HOUR - WorldClock.hour_of_day(), 24.0)
	WorldClock.advance(hours)
	player.vitals.sleep(hours)
	await get_tree().create_timer(0.4).timeout
	player.stand_up()
	await screen_fade.reveal()
	_end()
	EventBus.notice.emit("Good morning! It's day %d." % WorldClock.day())


func _begin() -> void:
	busy = true
	placer.cancel()
	player.frozen = true


func _end() -> void:
	busy = false
	player.frozen = false


func _place_player(at: Vector3, yaw: float) -> void:
	player.place(at, yaw)
	first_person.face(yaw)
	camera_rig.snap_to_target()
