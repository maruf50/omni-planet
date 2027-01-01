class_name ScreenFade
extends ColorRect
## Covers the game view, under the rest of the interface.

@export var duration := 0.25

var _tween: Tween


func cover() -> void:
	show()
	await _fade_to(1.0)


func reveal() -> void:
	await _fade_to(0.0)
	hide()


func _fade_to(alpha: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, ^"modulate:a", alpha, duration)
	await _tween.finished
