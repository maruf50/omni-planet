class_name Player
extends CharacterBody3D
## Moves the character relative to the camera and carries their inventory.

signal selection_changed

const HOTBAR_SIZE := 8
const INVENTORY_SIZE := 24

@export var speed := 5.0
@export var sprint_speed := 7.5
## Stamina used per second of sprinting, and per swing of a tool.
@export var sprint_cost := 14.0
@export var swing_cost := 4.0
@export var acceleration := 40.0
@export var turn_speed := 14.0
## Where the player wakes up after fainting.
@export var home := Vector3.ZERO

var inventory := Inventory.new(INVENTORY_SIZE)
var selected_slot := 0:
	set(value):
		selected_slot = clampi(value, 0, HOTBAR_SIZE - 1)
		_on_selection_changed()

## Which way the player is trying to walk.
var move_direction := Vector3.ZERO
## Stops all control, for example while the screen fades.
var frozen := false:
	set(value):
		frozen = value
		update_interactor()
## Sitting or lying down.
var is_resting := false
## The boat being sailed, or null.
var boat: Boat

var _exhausted := false
## Where to stand after resting.
var _stand_at := Vector3.ZERO
## Whether the movement keys were let go since being placed or sitting down.
var _keys_released := true

@onready var visual: PlayerVisual = $Visual
@onready var interactor: Interactor = $Interactor
@onready var vitals: Vitals = $Vitals


func _ready() -> void:
	inventory.changed.connect(_on_selection_changed)
	vitals.fainted.connect(_on_fainted)


func _unhandled_input(event: InputEvent) -> void:
	if boat and (event.is_action_pressed("interact") or event.is_action_pressed("auto_interact")):
		go_ashore()
		get_viewport().set_input_as_handled()
		return
	if is_resting and not frozen and (event.is_action_pressed("interact") or event.is_action_pressed("auto_interact") or event.is_action_pressed("cancel")):
		stand_up()
		get_viewport().set_input_as_handled()
		return
	for i in HOTBAR_SIZE:
		if event.is_action_pressed("slot_%d" % (i + 1)):
			selected_slot = i
	if event.is_action_pressed("eat"):
		eat()


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var camera_yaw := get_viewport().get_camera_3d().global_rotation.y
	var direction := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, camera_yaw)
	move_direction = direction
	if not direction:
		_keys_released = true
	if boat:
		boat.steer(direction, delta)
		global_position = boat.seat.global_position
		visual.rotation.y = boat.rotation.y
		return
	if is_resting:
		if direction and _keys_released and not frozen:
			stand_up()
		return
	if frozen:
		velocity = Vector3.ZERO
		visual.walk(0.0, delta)
		return
	var top_speed := sprint_speed if direction and _try_sprint(delta) else speed

	var flat := Vector3(velocity.x, 0.0, velocity.z).move_toward(direction * top_speed, acceleration * delta)
	velocity = Vector3(flat.x, velocity.y, flat.z)
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()

	if direction and not visual.is_swinging():
		var yaw := atan2(-direction.x, -direction.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, yaw, 1.0 - exp(-turn_speed * delta))
	visual.walk(flat.length() / speed, delta)


## Puts the player somewhere else.
func place(at: Vector3, yaw: float) -> void:
	stand_up()
	position = at
	velocity = Vector3.ZERO
	visual.rotation.y = yaw
	_keys_released = false


## Sits or lies down. Walking or clicking gets up again.
func rest(at: Transform3D, pose: StringName) -> void:
	stand_up()
	_stand_at = position
	is_resting = true
	_keys_released = false
	velocity = Vector3.ZERO
	position = at.origin
	visual.rotation.y = at.basis.get_euler().y
	visual.pose(pose)
	update_interactor()


## Gets into a boat.
func ride(new_boat: Boat) -> void:
	stand_up()
	boat = new_boat
	velocity = Vector3.ZERO
	visual.pose(&"sit")
	update_interactor()


## Steps off the boat, if there's land close by.
func go_ashore() -> void:
	var landing: Variant = boat.find_landing()
	if landing == null:
		EventBus.notice.emit("Sail closer to the shore first.")
		return
	var away: Vector3 = landing - boat.position
	place(landing + Vector3.UP * 0.05, atan2(-away.x, -away.z))


## Ends sitting, lying down or sailing.
func stand_up() -> void:
	if boat:
		boat.speed = 0.0
		boat = null
		visual.pose(&"")
		update_interactor()
	if not is_resting:
		return
	is_resting = false
	position = _stand_at
	visual.pose(&"")
	update_interactor()


## Stops someone who keeps walking after going through a door from going straight back.
func can_walk_through_doors() -> bool:
	return _keys_released and not frozen and not is_resting


func update_interactor() -> void:
	interactor.enabled = not frozen and not is_resting and boat == null


## The item in the selected hotbar slot, or null.
func held_item() -> ItemData:
	var stack := inventory.slots[selected_slot]
	return stack.item if stack else null


## Uses up stamina for some work. Tells the player when they are too tired.
func try_work() -> bool:
	if vitals.spend(swing_cost):
		return true
	EventBus.notice.emit("You're out of breath. Rest a moment.")
	return false


## Damage per hit, better when holding a proper weapon.
func attack_damage() -> float:
	var item := held_item()
	return maxf(10.0, item.attack_damage if item else 0.0)


## Turns to a point and swings a tool at it.
func use_tool(tool: StringName, at: Vector3) -> void:
	var offset := at - global_position
	visual.rotation.y = atan2(-offset.x, -offset.z)
	visual.swing(tool)


func eat() -> void:
	var item := held_item()
	if item == null or not item.is_edible():
		EventBus.notice.emit("Select some food first, with keys 1 to 8.")
	elif not vitals.can_use(item):
		EventBus.notice.emit("You don't need that right now.")
	else:
		vitals.apply(item)
		inventory.take_one(selected_slot)
		EventBus.notice.emit("You had some %s." % item.display_name.to_lower())


func hurt(amount: float, from: Vector3) -> void:
	var push := global_position - from
	push.y = 0.0
	velocity += push.normalized() * 7.0
	visual.flash()
	vitals.hurt(amount)


## Keeps running until out of stamina, then needs a little back before starting again.
func _try_sprint(delta: float) -> bool:
	if not Input.is_action_pressed("sprint"):
		_exhausted = false
		return false
	if _exhausted:
		return false
	_exhausted = not vitals.spend(sprint_cost * delta)
	return not _exhausted


func _on_selection_changed() -> void:
	if is_node_ready():
		var item := held_item()
		visual.hold(item.tool if item and item.tool else &"axe")
		selection_changed.emit()


func _on_fainted() -> void:
	stand_up()
	position = home
	velocity = Vector3.ZERO
	vitals.health = Vitals.MAX * 0.5
	EventBus.player_fainted.emit()
	EventBus.notice.emit("You fainted, and woke up back at camp.")


func to_save() -> Dictionary:
	var at := _stand_at if is_resting else position
	return {
		"position": [at.x, at.y, at.z],
		"rotation": visual.rotation.y,
		"inventory": inventory.to_save(),
		"slot": selected_slot,
		"vitals": vitals.to_save(),
	}


func from_save(data: Dictionary) -> void:
	stand_up()
	var at: Array = data.position
	position = Vector3(at[0], at[1], at[2])
	velocity = Vector3.ZERO
	visual.rotation.y = data.rotation
	vitals.from_save(data.vitals)
	inventory.from_save(data.inventory, GameData.items)
	selected_slot = int(data.slot)
