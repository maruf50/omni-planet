class_name Butterfly
extends Node3D
## Flutters in lazy loops around where it was placed.

@export var range_radius := 1.8
@export var speed := 0.5
@export var flap_speed := 16.0

var _time := randf() * 100.0
var _home: Vector3

@onready var _left: Node3D = $LeftWing
@onready var _right: Node3D = $RightWing


func _ready() -> void:
	_home = position


func _process(delta: float) -> void:
	_time += delta
	var t := _time * speed
	var next := _home + Vector3(
			sin(t * 1.3) + sin(t * 2.9) * 0.35,
			sin(t * 4.1) * 0.15 + sin(_time * 5.0) * 0.04,
			cos(t * 1.7) + sin(t * 3.3) * 0.3) * range_radius
	var heading := next - position
	if Vector2(heading.x, heading.z).length() > 0.0001:
		rotation.y = atan2(-heading.x, -heading.z)
	position = next
	var flap := 0.2 + absf(sin(_time * flap_speed)) * 1.1
	_left.rotation.z = -flap
	_right.rotation.z = flap
