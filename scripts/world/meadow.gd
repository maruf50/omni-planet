@tool
class_name Meadow
extends Node3D
## A patch of small wildflowers and grass blades, scattered from a seed.
## Drop it anywhere and change the values in the Inspector to reshape it.

const PETALS := 5

@export var terrain: Terrain
@export_range(0.5, 8.0, 0.1) var radius := 2.2:
	set(value):
		radius = value
		_queue_rebuild()
@export_range(0, 300) var flowers := 45:
	set(value):
		flowers = value
		_queue_rebuild()
@export_range(0, 300) var blades := 60:
	set(value):
		blades = value
		_queue_rebuild()
@export var scatter_seed := 1:
	set(value):
		scatter_seed = value
		_queue_rebuild()
## One petal colour is picked per flower.
@export var petal_materials: Array[Material] = []
@export var stem_material: Material
@export var centre_material: Material

var _queued := false


func _ready() -> void:
	add_to_group(&"meadows")
	_rebuild.call_deferred()


## Hides plants near a point, such as where soil was tilled.
func clear_around(at: Vector3, distance: float) -> void:
	if global_position.distance_to(at) > radius + distance + 1.0:
		return
	for child in get_children():
		if child is MultiMeshInstance3D:
			for i in child.multimesh.instance_count:
				var plant: Transform3D = child.multimesh.get_instance_transform(i)
				if (global_position + plant.origin).distance_to(at) < distance:
					plant.basis = Basis.from_scale(Vector3.ONE * 0.001)
					child.multimesh.set_instance_transform(i, plant)


func _queue_rebuild() -> void:
	if is_node_ready() and not _queued:
		_queued = true
		_rebuild.call_deferred()


func _rebuild() -> void:
	_queued = false
	for child in get_children():
		if child is MultiMeshInstance3D:
			child.free()
	var rng := RandomNumberGenerator.new()
	rng.seed = scatter_seed
	_scatter(_blade_mesh(), blades, rng)
	for i in petal_materials.size():
		# Share the flowers out evenly, giving any remainder to the first colours.
		var share := flowers / petal_materials.size() + int(i < flowers % petal_materials.size())
		_scatter(_flower_mesh(petal_materials[i]), share, rng)


func _scatter(mesh: Mesh, amount: int, rng: RandomNumberGenerator) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = amount
	for i in amount:
		# Denser towards the middle, so the edge dissolves into the grass.
		var at := Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU) * radius * pow(rng.randf(), 0.65)
		if terrain:
			var world := global_position + at
			at.y = terrain.height_at(world.x, world.z) - global_position.y
		var turned := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.25))
		multimesh.set_instance_transform(i, Transform3D(turned, at))
	# Added without an owner, so the generated plants are never written into the scene file.
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	# Shadows of plants this small read as dark blotches.
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func _flower_mesh(petals: Material) -> ArrayMesh:
	var stem := CylinderMesh.new()
	stem.top_radius = 0.015
	stem.bottom_radius = 0.02
	stem.height = 0.26
	stem.radial_segments = 4
	stem.rings = 1
	var petal := _ball(0.06)
	var mesh := _add_surface(null, stem, [Transform3D(Basis(), Vector3(0, 0.13, 0))], stem_material)
	var places: Array[Transform3D] = []
	for i in PETALS:
		var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / PETALS) * 0.07
		places.append(Transform3D(Basis.from_scale(Vector3(1, 0.5, 1)), out + Vector3.UP * 0.27))
	mesh = _add_surface(mesh, petal, places, petals)
	return _add_surface(mesh, _ball(0.045), [Transform3D(Basis(), Vector3(0, 0.3, 0))], centre_material)


func _blade_mesh() -> ArrayMesh:
	var blade := CylinderMesh.new()
	blade.top_radius = 0.0
	blade.bottom_radius = 0.035
	blade.height = 0.24
	blade.radial_segments = 4
	blade.rings = 1
	var places: Array[Transform3D] = []
	for i in 3:
		var lean := Basis(Vector3.UP, TAU * i / 3.0) * Basis(Vector3.RIGHT, 0.4)
		places.append(Transform3D(lean, lean * Vector3(0, 0.12, 0)))
	return _add_surface(null, blade, places, stem_material)


func _ball(ball_radius: float) -> SphereMesh:
	var ball := SphereMesh.new()
	ball.radius = ball_radius
	ball.height = ball_radius * 2.0
	ball.radial_segments = 6
	ball.rings = 3
	return ball


func _add_surface(mesh: ArrayMesh, part: Mesh, places: Array[Transform3D], material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	for place in places:
		tool.append_from(part, 0, place)
	tool.set_material(material)
	return tool.commit(mesh)
