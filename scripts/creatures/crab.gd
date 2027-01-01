class_name Crab
extends Node3D
## Potters about on the sand, and scuttles off sideways when the player comes near.

@export var terrain: Terrain
@export var player: Player
@export var walk_speed := 0.7
@export var flee_speed := 3.2
@export var shy_distance := 2.6

var _heading := Vector3.ZERO
var _think := randf() * 2.0
var _phase := randf() * TAU

@onready var _body: Node3D = $Visual
@onready var _left_legs: Node3D = $Visual/LeftLegs
@onready var _right_legs: Node3D = $Visual/RightLegs


func _ready() -> void:
	add_to_group(&"crabs")
	position.y = terrain.height_at(position.x, position.z)


func _physics_process(delta: float) -> void:
	var away := global_position - player.global_position
	away.y = 0.0
	# Nobody is around to see them.
	if away.length() > 45.0:
		return
	var scared := away.length() < shy_distance
	_think -= delta
	if _think <= 0.0:
		_think = randf_range(0.25, 0.5) if scared else randf_range(0.8, 2.6)
		if scared:
			_heading = away.normalized().rotated(Vector3.UP, randf_range(-0.5, 0.5))
		else:
			_heading = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) if randf() < 0.55 else Vector3.ZERO
	elif scared and _heading.dot(away) <= 0.0:
		_think = 0.0
	if _heading:
		_walk(flee_speed if scared else walk_speed, delta)


func _walk(speed: float, delta: float) -> void:
	# When the way is blocked, try other ways round before giving up.
	for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var heading := _heading.rotated(Vector3.UP, turn)
		var next := position + heading * speed * delta
		if _is_free(position + heading * 0.35):
			_heading = heading
			next.y = terrain.height_at(next.x, next.z)
			position = next
			_phase += delta * speed * 14.0
			# Crabs walk sideways.
			rotation.y = lerp_angle(rotation.y, atan2(-heading.x, -heading.z) + PI / 2.0, 1.0 - exp(-10.0 * delta))
			_body.position.y = absf(sin(_phase)) * 0.03
			_left_legs.rotation.x = sin(_phase) * 0.35
			_right_legs.rotation.x = -sin(_phase) * 0.35
			return
	_heading = Vector3.ZERO


func _is_free(at: Vector3) -> bool:
	if terrain.sand_at(at.x, at.z) < 0.5 or terrain.height_at(at.x, at.z) < terrain.sea_level + 0.05:
		return false
	var query := PhysicsPointQueryParameters3D.new()
	query.position = Vector3(at.x, terrain.height_at(at.x, at.z) + 0.3, at.z)
	query.collision_mask = Layers.OBSTACLES
	return get_world_3d().direct_space_state.intersect_point(query, 1).is_empty()
