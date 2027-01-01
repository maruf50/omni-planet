class_name Boat
extends Interactable
## A small sailing boat. Board it from the beach, sail with the movement keys,
## and step off again wherever there is land close by.

@export var terrain: Terrain
@export var max_speed := 7.0
@export var acceleration := 3.0
## Radians per second.
@export var turn_speed := 1.7
## Water needed under the boat, in metres.
@export var draught := 0.3
## How far out it can go.
@export var sea_limit := Rect2(36, -46, 90, 92)
## Points around the hull that must stay in deep enough water.
@export var hull_points: PackedVector3Array = [
	Vector3(0, 0, -1.6), Vector3(0, 0, 1.3), Vector3(0.7, 0, -0.5), Vector3(-0.7, 0, -0.5), Vector3(0.7, 0, 0.9), Vector3(-0.7, 0, 0.9)]

var speed := 0.0

var _mooring: Transform3D
var _time := 0.0

@onready var seat: Marker3D = $Visual/Seat
@onready var _wake: CPUParticles3D = $Wake


func _ready() -> void:
	position.y = terrain.sea_level
	_mooring = transform
	# Nobody should be left on the island without a boat, or the other way round.
	EventBus.player_fainted.connect(return_to_mooring)


func prompt() -> String:
	return "%s\nClick: set sail" % display_name


func action_name(_player: Player) -> String:
	return "Set sail"


func interact(player: Player) -> void:
	player.ride(self)


func return_to_mooring() -> void:
	place(_mooring.origin, _mooring.basis.get_euler().y)


func place(at: Vector3, yaw: float) -> void:
	position = Vector3(at.x, terrain.sea_level, at.z)
	rotation = Vector3(0.0, yaw, 0.0)
	speed = 0.0


## Turns towards a direction and sails that way. Called by the player each physics step.
func steer(direction: Vector3, delta: float) -> void:
	var push := 0.0
	if direction:
		var wanted := atan2(-direction.x, -direction.z)
		var yaw := rotate_toward(rotation.y, rotation.y + angle_difference(rotation.y, wanted), turn_speed * delta)
		if _can_be(position, yaw):
			rotation.y = yaw
		push = maxf(direction.dot(-basis.z), 0.0)
	speed = move_toward(speed, max_speed * push, acceleration * delta)
	# A little push with the oars, so it can always get away from the shore.
	var step := (-basis.z * speed + direction * 0.8) * delta
	var before := position
	for part: Vector3 in [step, Vector3(step.x, 0.0, 0.0), Vector3(0.0, 0.0, step.z)]:
		if _can_be(position + part, rotation.y):
			position += part
			break
	if before.distance_to(position) < step.length() * 0.3:
		speed = move_toward(speed, 0.0, acceleration * 4.0 * delta)


## A dry spot to step onto, or null when the shore is too far.
func find_landing() -> Variant:
	var ball := SphereShape3D.new()
	ball.radius = 0.35
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.collision_mask = Layers.OBSTACLES
	for distance: float in [1.8, 2.3, 2.8, 3.3, 3.8, 4.3]:
		for i in 24:
			var at := position + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 24.0) * distance
			if not terrain.is_land(at.x, at.z):
				continue
			at.y = terrain.height_at(at.x, at.z)
			query.transform.origin = at + Vector3.UP * 0.8
			if get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
				return at
	return null


func to_save(sailing: bool) -> Dictionary:
	return {"position": [position.x, position.y, position.z], "rotation": rotation.y, "sailing": sailing}


func _process(delta: float) -> void:
	_time += delta
	visual.position.y = sin(_time * 1.5) * 0.04
	visual.rotation = Vector3(sin(_time * 1.1) * 0.02, 0.0, sin(_time * 1.3) * 0.03)
	_wake.emitting = speed > 1.5


## Whether the boat floats here, or is at least getting into deeper water than now.
func _can_be(at: Vector3, yaw: float) -> bool:
	if not sea_limit.has_point(Vector2(at.x, at.z)):
		return false
	var room := _clearance(at, yaw)
	return room >= 0.0 or room >= _clearance(position, rotation.y)


func _clearance(at: Vector3, yaw: float) -> float:
	var lowest := INF
	for point in hull_points:
		var world := at + point.rotated(Vector3.UP, yaw)
		lowest = minf(lowest, terrain.sea_level - draught - terrain.height_at(world.x, world.z))
	return lowest
