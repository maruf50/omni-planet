class_name PlayerVisual
extends Node3D
## Moves the placeholder character's parts. A rigged model can replace this
## as long as it keeps walk(), swing(), hold(), flash(), pose(), set_first_person() and is_swinging().

const HURT := preload("res://materials/hurt.tres")

## Where the hands sit in front of the camera in first person.
const HAND_POSITION := Vector3(0.34, -0.36, -0.22)
const HAND_TURN := Vector3(0.0, 0.3, -0.12)

## How far the character rocks from side to side at walking speed, in radians. Running rocks more.
@export var sway := 0.1
## How much the character flattens when a hit lands. 0 turns it off.
@export_range(0.0, 0.5) var squash := 0.2

var _phase := 0.0
## Above 0 is short and wide, below 0 is tall and thin.
var _squash := 0.0:
	set(value):
		_squash = value
		var width := 1.0 / sqrt(1.0 - value)
		scale = Vector3(width, 1.0 - value, width)
var _squash_tween: Tween
var _swing: Tween
var _held_tool := &"axe"
var _first_person := false

@onready var _body: Node3D = $Body
@onready var _arms: Node3D = $Body/Arms
@onready var _arms_home := _arms.position
@onready var _left_leg: Node3D = $LeftLeg
@onready var _right_leg: Node3D = $RightLeg
@onready var _tools: Dictionary[StringName, Node3D] = {
	&"axe": $Body/Arms/Axe,
	&"pickaxe": $Body/Arms/Pickaxe,
	&"hoe": $Body/Arms/Hoe,
}


## Amount is 0 when standing still and 1 at full speed.
func walk(amount: float, delta: float) -> void:
	_phase = fmod(_phase + delta * 13.0 * amount, TAU)
	var step := sin(_phase) * 0.7 * amount
	_left_leg.rotation.x = step
	_right_leg.rotation.x = -step
	if _first_person:
		_arms.position = HAND_POSITION + Vector3(sin(_phase) * 0.012, -absf(sin(_phase)) * 0.02, 0.0) * amount
	_body.position.y = absf(sin(_phase)) * 0.06 * amount
	# Rock over whichever foot is on the ground, with the upper body leaning a little further.
	var lean := cos(_phase) * sway * minf(amount, 1.6)
	rotation.z = lean
	_body.rotation.z = lean * 0.4


## Swings a tool, or reaches down with empty hands when the tool is empty.
func swing(tool: StringName) -> void:
	_show_tool(tool)
	if _swing:
		_swing.kill()
	_arms.rotation.x = 0.0
	_play_squash(0.12 if tool != &"" else 0.0)
	_swing = create_tween()
	if tool != &"":
		_swing.tween_property(_arms, ^"rotation:x", 1.3, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	_swing.tween_property(_arms, ^"rotation:x", -0.5, 0.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_swing.tween_property(_arms, ^"rotation:x", 0.0, 0.16)
	_swing.tween_callback(func() -> void: _show_tool(_held_tool))


## Stretches up during the wind-up, flattens as the hit lands, then springs back.
func _play_squash(wind_up: float) -> void:
	if _squash_tween:
		_squash_tween.kill()
	_squash_tween = create_tween()
	if wind_up > 0.0:
		_squash_tween.tween_property(self, ^"_squash", -squash * 0.4, wind_up).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	_squash_tween.tween_property(self, ^"_squash", squash, 0.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_squash_tween.tween_property(self, ^"_squash", 0.0, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## Sets the tool carried between swings.
func hold(tool: StringName) -> void:
	_held_tool = tool
	if not is_swinging():
		_show_tool(tool)


## Shows only the hands, in front of the given camera. Pass null to go back to normal.
func set_first_person(camera: Camera3D) -> void:
	_first_person = camera != null
	_arms.reparent(camera if camera else _body, false)
	_arms.position = HAND_POSITION if camera else _arms_home
	_arms.rotation = HAND_TURN if camera else Vector3.ZERO
	# The rest is hidden from view but still casts its shadow.
	for mesh in VisualTools.meshes(self):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if camera else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Sits, lies on their back, or goes back to normal when empty.
func pose(kind: StringName) -> void:
	rotation.x = PI / 2.0 if kind == &"lie" else 0.0
	rotation.z = 0.0
	_body.position.y = 0.0
	_body.rotation.z = 0.0
	var legs := PI / 2.0 if kind == &"sit" else 0.0
	_left_leg.rotation.x = legs
	_right_leg.rotation.x = legs
	if _swing:
		_swing.kill()
	_arms.rotation.x = 0.0
	_show_tool(&"" if kind else _held_tool)


## Blinks when hurt.
func flash() -> void:
	VisualTools.set_overlay(self, HURT)
	await get_tree().create_timer(0.15).timeout
	VisualTools.set_overlay(self, null)


func _show_tool(tool: StringName) -> void:
	for id in _tools:
		_tools[id].visible = id == tool


func is_swinging() -> bool:
	return _swing != null and _swing.is_running()
