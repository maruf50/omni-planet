class_name PixelView
extends CanvasLayer
## Pixel-art, outline and miniature-blur effects over the 3D view. The interface is drawn on top, so it stays sharp.

## How many art pixels fit from top to bottom. Lower is chunkier.
@export_range(90, 720, 10) var rows := 240
## Strength of the miniature blur. 0 turns it off.
@export_range(0.0, 4.0, 0.1) var blur := 2.5
## Half-height of the sharp band in the middle; 0.5 is the whole screen.
@export_range(0.0, 0.5, 0.01) var focus := 0.2
## How dark the soft outlines are. 0 turns them off.
@export_range(0.0, 1.0, 0.05) var outline := 0.85

## Colours the whole view, for time of day.
var tint := Color.WHITE
## How much very bright things, such as fireflies, ignore the tint. 0 to 1.
var keep_glow := 0.0

@onready var _material: ShaderMaterial = $Screen.material
@onready var _outlines: MeshInstance3D = $Outlines


func _process(_delta: float) -> void:
	_material.set_shader_parameter(&"cell", float(cell_size()))
	_material.set_shader_parameter(&"blur", blur)
	_material.set_shader_parameter(&"focus", focus)
	_material.set_shader_parameter(&"tint", tint)
	_material.set_shader_parameter(&"keep_glow", keep_glow)
	_outlines.visible = outline > 0.0
	_outlines.material_override.set_shader_parameter(&"cell", float(cell_size()))
	_outlines.material_override.set_shader_parameter(&"strength", outline)
	VisualTools.fade_dot_size = cell_size()


## Size of one art pixel in real screen pixels. Always whole, so every one is the same size.
func cell_size() -> int:
	return maxi(1, roundi(float(_screen_height()) / rows))


## Size of one art pixel in the world, used to keep the camera from making things shimmer.
func world_cell_size(camera: Camera3D) -> float:
	return camera.size * cell_size() / _screen_height()


func _screen_height() -> int:
	return maxi(1, get_window().size.y)
