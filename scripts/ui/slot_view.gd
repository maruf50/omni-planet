class_name SlotView
extends Panel
## One inventory slot, used by the hotbar and the inventory panel.

signal pressed

const SIZE := Vector2(92, 64)


static func create(stack: Inventory.Stack, selected := false, key := "") -> SlotView:
	var slot := SlotView.new()
	slot.custom_minimum_size = SIZE
	slot.theme_type_variation = &"SelectedSlotPanel" if selected else &"SlotPanel"
	if key:
		slot._add_label(key, Vector2(7, 2), HORIZONTAL_ALIGNMENT_LEFT)
	if stack:
		slot._show_stack(stack)
	return slot


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()


func _show_stack(stack: Inventory.Stack) -> void:
	tooltip_text = "%s\n%s" % [stack.item.display_name, stack.item.description]
	var icon: Control
	if stack.item.icon:
		icon = TextureRect.new()
		icon.texture = stack.item.icon
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	else:
		icon = ColorRect.new()
		icon.color = stack.item.placeholder_color
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = Vector2(32, 10)
	icon.size = Vector2(28, 28)
	add_child(icon)
	_add_label(stack.item.display_name, Vector2(0, 41), HORIZONTAL_ALIGNMENT_CENTER)
	if stack.item.stack_limit > 1:
		_add_label(str(stack.amount), Vector2(-6, 2), HORIZONTAL_ALIGNMENT_RIGHT)


func _add_label(text: String, at: Vector2, alignment: HorizontalAlignment) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"SmallLabel"
	label.horizontal_alignment = alignment
	label.position = at
	label.size = Vector2(SIZE.x, 20)
	add_child(label)
