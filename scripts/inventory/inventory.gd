class_name Inventory
extends RefCounted
## A fixed number of slots holding item stacks. Used by the player and by storage.

signal changed


class Stack:
	var item: ItemData
	var amount: int

	func _init(p_item: ItemData, p_amount: int) -> void:
		item = p_item
		amount = p_amount


## One entry per slot; empty slots are null.
var slots: Array[Stack] = []


func _init(size := 20) -> void:
	slots.resize(size)


func count(item: ItemData) -> int:
	var total := 0
	for stack in slots:
		if stack and stack.item == item:
			total += stack.amount
	return total


func space_for(item: ItemData) -> int:
	var space := 0
	for stack in slots:
		if stack == null:
			space += item.stack_limit
		elif stack.item == item:
			space += item.stack_limit - stack.amount
	return space


## Adds as many as fit and returns how many did not.
func add(item: ItemData, amount: int) -> int:
	var left := amount
	for stack in slots:
		if left > 0 and stack and stack.item == item:
			var moved := mini(left, item.stack_limit - stack.amount)
			stack.amount += moved
			left -= moved
	for i in slots.size():
		if left > 0 and slots[i] == null:
			var moved := mini(left, item.stack_limit)
			slots[i] = Stack.new(item, moved)
			left -= moved
	if left != amount:
		changed.emit()
	return left


## Removes the whole amount, or nothing if there isn't enough.
func remove(item: ItemData, amount: int) -> bool:
	if count(item) < amount:
		return false
	var left := amount
	for i in range(slots.size() - 1, -1, -1):
		var stack := slots[i]
		if left > 0 and stack and stack.item == item:
			var taken := mini(left, stack.amount)
			stack.amount -= taken
			left -= taken
			if stack.amount == 0:
				slots[i] = null
	changed.emit()
	return true


## Uses up one item from a particular slot.
func take_one(slot: int) -> void:
	var stack := slots[slot]
	if stack:
		stack.amount -= 1
		if stack.amount == 0:
			slots[slot] = null
		changed.emit()


func swap(a: int, b: int) -> void:
	var stack := slots[a]
	slots[a] = slots[b]
	slots[b] = stack
	changed.emit()


## Moves a stack into another inventory. Returns false if none of it fits.
func move_to(slot: int, other: Inventory) -> bool:
	var stack := slots[slot]
	var left := other.add(stack.item, stack.amount)
	if left == stack.amount:
		return false
	stack.amount = left
	if left == 0:
		slots[slot] = null
	changed.emit()
	return true


## What is still needed to pay a cost, e.g. "4 Wood, 2 Stone". Empty when affordable.
func missing_text(costs: Array[ItemAmount]) -> String:
	var parts: PackedStringArray = []
	for cost in costs:
		var short := cost.amount - count(cost.item)
		if short > 0:
			parts.append("%d %s" % [short, cost.item.display_name])
	return ", ".join(parts)


func pay(costs: Array[ItemAmount]) -> bool:
	if missing_text(costs) != "":
		return false
	for cost in costs:
		remove(cost.item, cost.amount)
	return true


func to_save() -> Array:
	var data := []
	for stack in slots:
		data.append({"item": String(stack.item.id), "amount": stack.amount} if stack else null)
	return data


func from_save(data: Array, items: Dictionary[StringName, ItemData]) -> void:
	slots.fill(null)
	for i in mini(data.size(), slots.size()):
		if data[i] is Dictionary:
			var item: ItemData = items.get(StringName(data[i].get("item", "")))
			if item:
				slots[i] = Stack.new(item, int(data[i].get("amount", 1)))
	changed.emit()
