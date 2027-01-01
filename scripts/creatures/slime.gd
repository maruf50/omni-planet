class_name Slime
extends Interactable
## Wanders about, hops after the player when close, and bumps into them.

@export var max_health := 30.0
@export var damage := 10.0
@export var hop_speed := 2.6
@export var sight := 7.0
@export var drop: ItemData
@export var drop_amount := 1

var health: float

var _home: Vector3
var _heading := Vector3.ZERO
var _think := 0.0
var _attack_wait := 0.0
var _phase := randf() * TAU
var _dying := false

## This script sits on a CharacterBody3D, which Interactable doesn't know about.
@onready var _body: CharacterBody3D = (self as Node) as CharacterBody3D


func _ready() -> void:
	add_to_group(&"creatures")
	health = max_health
	_home = global_position


func prompt() -> String:
	return "%s  (%d/%d)\nClick to attack" % [display_name, ceili(health), int(max_health)]


func can_interact(_player: Player) -> bool:
	return not _dying


func action_name(_player: Player) -> String:
	return "Attack %s  (%d/%d)" % [display_name, ceili(health), int(max_health)]


func interact(player: Player) -> void:
	if _dying or not player.try_work():
		return
	player.use_tool(&"axe", global_position)
	take_damage(player.attack_damage(), player.global_position)
	if _dying and drop:
		var left := player.inventory.add(drop, drop_amount)
		if left < drop_amount:
			EventBus.item_collected.emit(drop, drop_amount - left, global_position)


func take_damage(amount: float, from: Vector3) -> void:
	health -= amount
	var push := global_position - from
	push.y = 0.0
	_body.velocity = push.normalized() * 6.0 + Vector3.UP * 2.0
	_think = 0.35
	_attack_wait = maxf(_attack_wait, 0.5)
	if health <= 0.0:
		vanish()


## Shrinks away, when beaten or when the sun comes up.
func vanish() -> void:
	if _dying:
		return
	_dying = true
	pick_area.set_deferred(&"collision_layer", 0)
	var tween := create_tween()
	tween.tween_property(visual, ^"scale", Vector3(1.4, 0.1, 1.4), 0.15)
	tween.tween_property(visual, ^"scale", Vector3.ONE * 0.01, 0.12)
	tween.tween_callback(queue_free)


func chase(player: Player, delta: float) -> void:
	_think -= delta
	_attack_wait -= delta
	var offset := player.global_position - global_position
	var distance := Vector2(offset.x, offset.z).length()
	if _dying:
		_heading = Vector3.ZERO
	elif distance < sight:
		_heading = Vector3(offset.x, 0.0, offset.z).normalized() if distance > 0.7 else Vector3.ZERO
		if distance < 1.0 and absf(offset.y) < 1.5 and _attack_wait <= 0.0:
			_attack_wait = 1.3
			player.hurt(damage, global_position)
	elif _think <= 0.0:
		_think = randf_range(1.0, 2.5)
		var wander := _home + Vector3(randf_range(-4.0, 4.0), 0.0, randf_range(-4.0, 4.0)) - global_position
		_heading = Vector3(wander.x, 0.0, wander.z).normalized() if randf() < 0.6 else Vector3.ZERO
	_move(delta)


func _move(delta: float) -> void:
	# Forward speed follows the hop, so it moves in the air and rests on landing.
	_phase = fmod(_phase + delta * 7.0, TAU)
	var hop := maxf(sin(_phase), 0.0) if _heading else 0.0
	var wanted := _heading * hop_speed * (0.35 + hop)
	var flat := Vector3(_body.velocity.x, 0.0, _body.velocity.z).move_toward(wanted, 18.0 * delta)
	_body.velocity = Vector3(flat.x, _body.velocity.y, flat.z) + _body.get_gravity() * delta
	_body.move_and_slide()
	if not _dying:
		visual.position.y = hop * 0.35
		var squash := 1.0 + hop * 0.18 if _heading else 1.0 + sin(_phase) * 0.05
		visual.scale = Vector3(1.0 / sqrt(squash), squash, 1.0 / sqrt(squash))
		if _heading:
			visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-_heading.x, -_heading.z), 8.0 * delta)
