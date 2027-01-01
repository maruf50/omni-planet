class_name NightCreatures
extends Node3D
## Brings out a few creatures around the player at night and sends them off at dawn.

@export var player: Player
@export var terrain: Terrain
@export var creature: PackedScene
## Turn off for a peaceful world.
@export var enabled := true
@export var max_creatures := 3
@export var seconds_between := 7.0
@export var min_distance := 11.0
@export var max_distance := 16.0

var _wait := 3.0


func _ready() -> void:
	# After fainting, don't wake up surrounded.
	EventBus.player_fainted.connect(clear)


func _physics_process(delta: float) -> void:
	for slime: Slime in get_children():
		slime.chase(player, delta)
	if not WorldClock.is_night():
		for slime: Slime in get_children():
			slime.vanish()
		return
	_wait -= delta
	if enabled and _wait <= 0.0 and get_child_count() < max_creatures:
		_wait = seconds_between
		_try_spawn()


func spawn(at: Vector3) -> Slime:
	var slime: Slime = creature.instantiate()
	slime.position = at
	add_child(slime)
	return slime


func clear() -> void:
	_wait = seconds_between
	for child in get_children():
		child.queue_free()


func _try_spawn() -> void:
	for attempt in 10:
		var at := player.global_position + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(min_distance, max_distance)
		at.y = terrain.height_at(at.x, at.z) + 0.1
		if terrain.is_playable(at) and _is_free(at):
			spawn(at)
			return


func _is_free(at: Vector3) -> bool:
	var ball := SphereShape3D.new()
	ball.radius = 0.6
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = at + Vector3.UP * 0.7
	query.collision_mask = Layers.OBSTACLES
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
