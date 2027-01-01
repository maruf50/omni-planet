class_name Interactor
extends Node
## Lets the player act on things. Left click uses what is being pointed at;
## right click uses the best thing within reach, wherever the mouse is.

@export var reach := 1.6
@export var action_interval := 0.5
## How much being in front of the player counts when choosing the nearest thing, in metres.
@export var facing_bonus := 0.8

var enabled := true:
	set(value):
		enabled = value
		if not enabled:
			_use.clear()
			_auto.clear()
			_set_targets(null, null)
## What is being pointed at, however far away.
var target: Interactable
## What right click would act on.
var nearby: Interactable
## Whether left click is being held.
var held: bool:
	get:
		return _use.held
## Set while in first person, where the middle of the screen does the pointing.
var aim_at_centre := false

var _use := HeldButton.new()
var _auto := HeldButton.new()
var _cooldown := 0.0
var _mouse := Vector2.ZERO
var _highlighted: Interactable

@onready var _player: Player = get_parent()


func _ready() -> void:
	_mouse = get_viewport().get_mouse_position()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse = event.position
	elif event.is_action_released("interact"):
		_use.release()
	elif event.is_action_released("auto_interact"):
		_auto.release()


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	if event.is_action_pressed("interact"):
		_use.press()
		if target and not in_reach(target):
			EventBus.notice.emit("Too far away. Move closer.")
	elif event.is_action_pressed("auto_interact"):
		_auto.press()


func _physics_process(delta: float) -> void:
	_use.tick()
	_auto.tick()
	_cooldown -= delta
	if not enabled:
		return
	var pointed := _find_pointed()
	_set_targets(pointed, _find_nearby(pointed))
	if _cooldown > 0.0:
		return
	if _use.held and target and in_reach(target):
		_cooldown = action_interval
		target.interact(_player)
	elif _auto.held and nearby:
		_cooldown = action_interval
		nearby.interact(_player)


## Where on screen the player is pointing.
func aim_position() -> Vector2:
	return get_viewport().get_visible_rect().size * 0.5 if aim_at_centre else _mouse


func is_over_ui() -> bool:
	return not aim_at_centre and get_viewport().gui_get_hovered_control() != null


func in_reach(object: Interactable) -> bool:
	return _gap(object) <= reach


## Distance along the ground to an object's edge.
func _gap(object: Interactable) -> float:
	var offset := object.global_position - _player.global_position
	return Vector2(offset.x, offset.z).length() - object.radius


func _find_pointed() -> Interactable:
	if is_over_ui():
		return null
	var hit := MouseRay.cast(get_viewport().get_camera_3d(), aim_position(), Layers.INTERACTABLE, true)
	return hit.collider.get_parent() as Interactable if hit else null


## The pointed object if it can be used now, otherwise the closest useful one in reach.
func _find_nearby(pointed: Interactable) -> Interactable:
	if pointed and in_reach(pointed) and pointed.can_interact(_player):
		return pointed
	var ball := SphereShape3D.new()
	ball.radius = reach + 1.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = _player.global_position + Vector3.UP * 0.5
	query.collision_mask = Layers.INTERACTABLE
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var best: Interactable = null
	var best_score := INF
	var forward := -_player.visual.global_basis.z
	for hit in _player.get_world_3d().direct_space_state.intersect_shape(query, 64):
		var object := hit.collider.get_parent() as Interactable
		if object == null or not in_reach(object) or not object.can_interact(_player):
			continue
		var direction := object.global_position - _player.global_position
		direction.y = 0.0
		var score := maxf(_gap(object), 0.0) - direction.normalized().dot(forward) * facing_bonus - object.urgency
		if score < best_score:
			best = object
			best_score = score
	return best


func _set_targets(pointed: Interactable, near: Interactable) -> void:
	target = pointed
	nearby = near
	var wanted := target if target else nearby
	if wanted == _highlighted:
		return
	if is_instance_valid(_highlighted):
		_highlighted.set_highlighted(false)
	_highlighted = wanted
	if _highlighted:
		_highlighted.set_highlighted(true)
