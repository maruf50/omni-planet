class_name FloatingLabel
extends Label
## Short text that rises from a point in the world and disappears.

const RISE := 60.0

var world_position: Vector3

var _rise := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme_type_variation = &"FloatingLabel"
	var tween := create_tween()
	tween.tween_property(self, ^"_rise", RISE, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(self, ^"modulate:a", 0.0, 0.3).set_delay(0.6)
	tween.tween_callback(queue_free)
	_process(0.0)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	visible = not camera.is_position_behind(world_position)
	var at := camera.unproject_position(world_position)
	position = at - Vector2(size.x * 0.5, _rise)
