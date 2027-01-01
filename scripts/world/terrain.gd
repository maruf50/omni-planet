@tool
class_name Terrain
extends StaticBody3D
## The ground: a hand-placed list of hills, a coast along the east side, and an island out at sea.
## Edit the values in the Inspector to reshape it.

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
## How far the ground and sea floor reach to the east.
@export var east_edge := 140:
	set(value):
		east_edge = value
		_queue_rebuild()
## Distance from the centre the player can reach and build in. In the east, the sea is the limit.
@export var playable_half_size := 36.0
@export var material: Material

@export_group("Sea")
## Roughly where the beach meets the water. Keep the beach east of the playable area,
## so nothing in older saves ends up under water.
@export var coast := 41.0:
	set(value):
		coast = value
		_queue_rebuild()
@export var sea_level := -0.35
@export var sea_floor := -2.0:
	set(value):
		sea_floor = value
		_queue_rebuild()
## How deep the player can wade.
@export var wading_depth := 0.2
## Centre x and z, radius, and ground height.
@export var island := Vector4(100, -4, 17, 0.5):
	set(value):
		island = value
		_queue_rebuild()

var _queued := false


func _ready() -> void:
	_rebuild()


func height_at(x: float, z: float) -> float:
	var height := 0.0
	for hill in hills:
		var distance := Vector2(x - hill.x, z - hill.y).length() / hill.z
		if distance < 1.0:
			height += hill.w * (cos(distance * PI) + 1.0) * 0.5
	var shore := coast_at(z)
	if x > shore - 3.0:
		var ground := lerpf(0.0, sea_floor, smoothstep(shore - 3.0, shore + 4.0, x))
		height += lerpf(ground, island.w, 1.0 - smoothstep(0.7, 1.1, _island_distance(x, z)))
	return height


## Where the coast is at a given z.
func coast_at(z: float) -> float:
	return coast + 1.1 * sin(z * 0.13) + 0.4 * sin(z * 0.31 + 1.0)


## 0 on grass, 1 on sand.
func sand_at(x: float, z: float) -> float:
	var beach := smoothstep(-4.0, -2.5, x - coast_at(z))
	return minf(beach, smoothstep(0.68, 0.78, _island_distance(x, z)))


func is_land(x: float, z: float) -> bool:
	return height_at(x, z) > sea_level - wading_depth


func is_on_island(point: Vector3) -> bool:
	return _island_distance(point.x, point.z) < 1.1


## Whether the player can build, farm and meet creatures here.
func is_playable(point: Vector3) -> bool:
	if is_on_island(point):
		return height_at(point.x, point.z) > sea_level + 0.15
	return absf(point.z) <= playable_half_size and point.x >= -playable_half_size \
			and point.x < coast_at(point.z) and height_at(point.x, point.z) > sea_level + 0.15


## 0 in the middle of the island, 1 near its edge. The edge is a little wavy.
func _island_distance(x: float, z: float) -> float:
	var offset := Vector2(x - island.x, z - island.y)
	var angle := offset.angle()
	return offset.length() / (island.z * (1.0 + 0.1 * sin(angle * 3.0 + 1.0) + 0.06 * sin(angle * 5.0)))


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
	var half := size / 2
	var columns := half + east_edge
	var points := PackedVector3Array()
	for z in size + 1:
		for x in columns + 1:
			var at := Vector3(x - half, 0.0, z - half)
			at.y = height_at(at.x, at.z)
			points.append(at)
			# The shader reads how sandy the ground is from the colour.
			tool.set_color(Color(sand_at(at.x, at.z), 0.0, 0.0))
			tool.add_vertex(at)
	var shore_wall := PackedVector3Array()
	for z in size:
		for x in columns:
			var i := z * (columns + 1) + x
			for triangle: Array in [[i, i + 1, i + columns + 1], [i + 1, i + columns + 2, i + columns + 1]]:
				for index: int in triangle:
					tool.add_index(index)
				_add_shore(shore_wall, points[triangle[0]], points[triangle[1]], points[triangle[2]])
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
	if not shore_wall.is_empty():
		_add_shore_wall(shore_wall)


## Where a triangle of ground crosses the wading depth, adds a piece of invisible wall.
func _add_shore(wall: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3) -> void:
	var level := sea_level - wading_depth
	var line := PackedVector3Array()
	for edge: Array in [[a, b], [b, c], [c, a]]:
		var from: Vector3 = edge[0]
		var to: Vector3 = edge[1]
		if (from.y > level) != (to.y > level):
			line.append(from.lerp(to, (level - from.y) / (to.y - from.y)))
	if line.size() == 2:
		var up := Vector3.UP * 4.0
		var down := Vector3.DOWN
		wall.append_array([line[0] + down, line[1] + down, line[1] + up, line[0] + down, line[1] + up, line[0] + up])


## Keeps the player and creatures from walking into deep water.
func _add_shore_wall(faces: PackedVector3Array) -> void:
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var body := StaticBody3D.new()
	body.name = "ShoreWall"
	body.collision_layer = Layers.OBSTACLES
	body.collision_mask = 0
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
