@tool
class_name Terrain
extends StaticBody3D
## Ground shaped by a hand-placed list of hills. Edit the list in the Inspector to reshape it.

## Each hill is x, z, radius, height.
@export var hills: Array[Vector4] = []:
	set(value):
		hills = value
		_queue_rebuild()
## Full width of the ground. It reaches past the playable area so its edge is never seen.
@export var size := 130:
	set(value):
		size = value
		_queue_rebuild()
## Distance from the centre the player can reach and build in.
@export var playable_half_size := 36.0
@export var material: Material

var _queued := false


func _ready() -> void:
	_rebuild()


func height_at(x: float, z: float) -> float:
	var height := 0.0
	for hill in hills:
		var distance := Vector2(x - hill.x, z - hill.y).length() / hill.z
		if distance < 1.0:
			height += hill.w * (cos(distance * PI) + 1.0) * 0.5
	return height


func is_playable(point: Vector3) -> bool:
	return absf(point.x) <= playable_half_size and absf(point.z) <= playable_half_size


func _queue_rebuild() -> void:
	if is_node_ready() and not _queued:
		_queued = true
		_rebuild.call_deferred()


func _rebuild() -> void:
	_queued = false
	for child in get_children():
		child.free()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := size / 2.0
	for z in size + 1:
		for x in size + 1:
			tool.add_vertex(Vector3(x - half, height_at(x - half, z - half), z - half))
	for z in size:
		for x in size:
			var i := z * (size + 1) + x
			for index: int in [i, i + 1, i + size + 1, i + 1, i + size + 2, i + size + 1]:
				tool.add_index(index)
	tool.generate_normals()
	var mesh := tool.commit()

	# Added without an owner, so the generated geometry is never written into the scene file.
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	add_child(instance)
	var collision := CollisionShape3D.new()
	collision.shape = mesh.create_trimesh_shape()
	add_child(collision)
