class_name VisualTools
## Applies an effect to every mesh under a node, whatever model is in there.

## Set by PixelView so see-through dots line up with the art pixels.
static var fade_dot_size := 1


static func meshes(root: Node) -> Array[GeometryInstance3D]:
	var found: Array[GeometryInstance3D] = []
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		found.append(node)
	return found


## Fades using a temporary copy of each material, so objects sharing it stay solid.
## Only affects materials using a shader with a "fade" setting, such as toon.gdshader.
static func set_fade(root: Node, amount: float) -> void:
	for mesh in meshes(root):
		if amount > 0.0:
			if not mesh.has_meta(&"solid_material"):
				if not mesh.material_override is ShaderMaterial:
					continue
				mesh.set_meta(&"solid_material", mesh.material_override)
				mesh.material_override = mesh.material_override.duplicate()
			mesh.material_override.set_shader_parameter(&"fade", amount)
			mesh.material_override.set_shader_parameter(&"fade_dot_size", fade_dot_size)
		elif mesh.has_meta(&"solid_material"):
			mesh.material_override = mesh.get_meta(&"solid_material")
			mesh.remove_meta(&"solid_material")


static func set_overlay(root: Node, material: Material) -> void:
	for mesh in meshes(root):
		mesh.material_overlay = material


static func set_override(root: Node, material: Material) -> void:
	for mesh in meshes(root):
		mesh.material_override = material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
