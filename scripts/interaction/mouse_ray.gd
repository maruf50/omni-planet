class_name MouseRay
## Finds what is under a screen position.


static func cast(camera: Camera3D, screen_position: Vector2, mask: int, areas := false) -> Dictionary:
	var from := camera.project_ray_origin(screen_position)
	var to := from + camera.project_ray_normal(screen_position) * camera.far
	var query := PhysicsRayQueryParameters3D.create(from, to, mask)
	query.collide_with_areas = areas
	return camera.get_world_3d().direct_space_state.intersect_ray(query)
