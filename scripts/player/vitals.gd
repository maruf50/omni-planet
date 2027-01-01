class_name Vitals
extends Node
## Health, stamina and hunger. Being hungry slows recovery but never kills.

signal fainted

const MAX := 100.0
## Below this, hunger starts to slow recovery.
const HUNGRY := 25.0

@export var hunger_per_hour := 2.8
@export var stamina_regen := 20.0
@export var stamina_delay := 0.7
@export var health_regen := 1.0

var health := MAX
var stamina := MAX
var hunger := MAX

var _rest := 0.0


func _process(delta: float) -> void:
	hunger = maxf(hunger - hunger_per_hour * WorldClock.hours_for(delta), 0.0)
	_rest -= delta
	if _rest <= 0.0:
		stamina = minf(stamina + stamina_regen * (1.0 if hunger > HUNGRY else 0.5) * delta, MAX)
	if hunger > HUNGRY:
		health = minf(health + health_regen * delta, MAX)


## Uses stamina if there is enough, and returns whether there was.
func spend(amount: float) -> bool:
	if stamina < amount:
		return false
	stamina -= amount
	_rest = stamina_delay
	return true


func hurt(amount: float) -> void:
	if health <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	if health == 0.0:
		fainted.emit()


## A night's rest. Hunger falls at half speed while asleep.
func sleep(hours: float) -> void:
	hunger = maxf(hunger - hunger_per_hour * hours * 0.5, 0.0)
	health = MAX
	stamina = MAX


func can_use(item: ItemData) -> bool:
	return (item.hunger_restored > 0.0 and hunger < MAX - 1.0) or (item.health_restored > 0.0 and health < MAX - 1.0)


func apply(item: ItemData) -> void:
	hunger = minf(hunger + item.hunger_restored, MAX)
	health = minf(health + item.health_restored, MAX)


func to_save() -> Dictionary:
	return {"health": health, "stamina": stamina, "hunger": hunger}


func from_save(data: Dictionary) -> void:
	health = clampf(data.get("health", MAX), 1.0, MAX)
	stamina = clampf(data.get("stamina", MAX), 0.0, MAX)
	hunger = clampf(data.get("hunger", MAX), 0.0, MAX)
