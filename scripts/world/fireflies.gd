class_name Fireflies
extends Node3D
## Glowing dots over a meadow at night. The movement and blinking are in firefly.gdshader.

@export_range(0, 60) var amount := 9
@export var min_height := 0.45
@export var max_height := 1.5
@export var material: Material


func _ready() -> void:
	# Wait for the meadow's own settings.
	_scatter.call_deferred()


func _scatter() -> void:
	var meadow: Meadow = get_parent()
	var rng := RandomNumberGenerator.new()
	rng.seed = meadow.scatter_seed
	var quad := QuadMesh.new()
	quad.material = material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = amount
	var area := AABB()
	for i in amount:
		var at := Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU) * meadow.radius * 1.3 * sqrt(rng.randf())
		if meadow.terrain:
			var world := global_position + at
			at.y = meadow.terrain.height_at(world.x, world.z) - global_position.y
		at.y += rng.randf_range(min_height, max_height)
		multimesh.set_instance_transform(i, Transform3D(Basis(), at))
		multimesh.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
		area = area.expand(at)
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	# Room for drifting, so they aren't hidden at the edge of the screen.
	instance.custom_aabb = area.grow(1.5)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
