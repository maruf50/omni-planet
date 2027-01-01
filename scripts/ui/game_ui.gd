class_name GameUI
extends CanvasLayer
## Top level of the interface: prompts, notices, and opening and closing panels.

const NOTICE_TIME := 2.2

var _placer: BuildingPlacer
var _first_person: FirstPerson
var _farm: Farm
var _interiors: Interiors
var _player: Player
## The chest or shelf whose panel is open.
var _panel_source: Interactable

@onready var _inventory_panel: InventoryPanel = %InventoryPanel
@onready var _build_menu: BuildMenu = %BuildMenu
@onready var _craft_menu: CraftMenu = %CraftMenu
@onready var _storage_panel: StoragePanel = %StoragePanel
@onready var _book_panel: BookPanel = %BookPanel
@onready var _clock: Label = %Clock
@onready var _prompt: PanelContainer = %Prompt
@onready var _prompt_label: Label = %PromptLabel
@onready var _notices: VBoxContainer = %Notices


func setup(player: Player, placer: BuildingPlacer, farm: Farm, first_person: FirstPerson, interiors: Interiors) -> void:
	interiors.screen_fade = %ScreenFade
	_placer = placer
	_player = player
	_farm = farm
	_first_person = first_person
	_interiors = interiors
	_interiors.changed.connect(_close_menus)
	%Status.setup(player.vitals)
	%Hotbar.setup(player)
	_craft_menu.setup(player.inventory)
	_inventory_panel.setup(player.inventory)
	_build_menu.setup(player.inventory)
	_storage_panel.setup(player.inventory)
	_build_menu.building_chosen.connect(_on_building_chosen)
	%ClockPanel.gui_input.connect(_on_clock_input)
	EventBus.notice.connect(show_notice)
	EventBus.item_collected.connect(_on_item_collected)
	EventBus.storage_opened.connect(_on_storage_opened)
	EventBus.books_opened.connect(_on_books_opened)


func _process(_delta: float) -> void:
	_clock.text = WorldClock.text()
	%ClockPanel.tooltip_text = "Skip to morning" if WorldClock.is_night() else "Skip to night"
	_first_person.menu_open = _is_menu_open()
	%Crosshair.visible = _first_person.active and not _is_menu_open()
	if (_storage_panel.visible or _book_panel.visible) and not (is_instance_valid(_panel_source) and _player.interactor.in_reach(_panel_source)):
		_storage_panel.hide()
		_book_panel.hide()
	var text := ""
	if _player.frozen:
		pass
	elif _player.boat:
		text = "Click to step ashore" if _player.boat.find_landing() != null else "WASD: sail"
	elif _player.is_resting:
		text = "Walk or click to stand up"
	elif _placer.is_active():
		text = _placer.problem if _placer.problem else ("Click to put it here" if _placer.is_moving() else "Click to build")
		text += "\nMouse wheel or R: rotate    Ctrl: snap    Right click: cancel"
	elif is_instance_valid(_player.interactor.target):
		text = _player.interactor.target.prompt()
	elif is_instance_valid(_placer.hovered):
		text = "%s\nM: move" % GameData.buildings[_placer.hovered.data_id].display_name
	elif _farm.is_aiming:
		text = _farm.problem if _farm.problem else "Hold left click to till"
	else:
		var lines: PackedStringArray = []
		var nearby := _player.interactor.nearby
		if is_instance_valid(nearby):
			lines.append("Right click: %s" % nearby.action_name(_player))
		if _player.held_item() and _player.held_item().is_edible():
			lines.append("E: eat %s" % _player.held_item().display_name)
		text = "\n".join(lines)
	_prompt.visible = text != "" and not (_build_menu.visible or _craft_menu.visible or _storage_panel.visible or _book_panel.visible)
	_prompt_label.text = text


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_inventory"):
		var opening := not _inventory_panel.visible
		_storage_panel.hide()
		_book_panel.hide()
		_inventory_panel.visible = opening
	elif event.is_action_pressed("toggle_build_menu"):
		if _interiors.is_inside():
			EventBus.notice.emit("You can only build outside.")
			return
		if _player.boat:
			EventBus.notice.emit("Go ashore to build.")
			return
		_placer.cancel()
		_craft_menu.hide()
		_storage_panel.hide()
		_book_panel.hide()
		var opening := not _build_menu.visible
		_build_menu.visible = opening
	elif event.is_action_pressed("toggle_craft_menu"):
		_placer.cancel()
		_build_menu.hide()
		_storage_panel.hide()
		_book_panel.hide()
		var opening := not _craft_menu.visible
		_craft_menu.visible = opening
	elif event.is_action_pressed("cancel") and _is_menu_open():
		_close_menus()
		# Closing a menu shouldn't also use something or leave first person.
		get_viewport().set_input_as_handled()


func _on_clock_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		%ClockPanel.accept_event()
		if not _interiors.busy:
			WorldClock.skip_ahead()


func _is_menu_open() -> bool:
	return _inventory_panel.visible or _build_menu.visible or _craft_menu.visible or _storage_panel.visible or _book_panel.visible


func _close_menus() -> void:
	for menu: Control in [_inventory_panel, _build_menu, _craft_menu, _storage_panel, _book_panel]:
		menu.hide()


func _on_storage_opened(source: Interactable, inventory: Inventory) -> void:
	_close_menus()
	_panel_source = source
	_storage_panel.open(source.display_name, inventory)


func _on_books_opened(source: Interactable) -> void:
	_close_menus()
	_panel_source = source
	_book_panel.open()


func show_notice(text: String) -> void:
	# Repeating the same message restarts it rather than stacking copies.
	for old: Node in _notices.get_children():
		if old.get_meta(&"text") == text:
			_notices.remove_child(old)
			old.queue_free()
	var panel := PanelContainer.new()
	panel.set_meta(&"text", text)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var label := Label.new()
	label.text = text
	panel.add_child(label)
	_notices.add_child(panel)
	var tween := panel.create_tween()
	tween.tween_interval(NOTICE_TIME)
	tween.tween_property(panel, ^"modulate:a", 0.0, 0.3)
	tween.tween_callback(panel.queue_free)


func _on_item_collected(item: ItemData, amount: int, at: Vector3) -> void:
	var label := FloatingLabel.new()
	label.text = "+%d %s" % [amount, item.display_name]
	label.world_position = at + Vector3.UP * 1.8
	$Root.add_child(label)


func _on_building_chosen(data: BuildingData) -> void:
	_build_menu.hide()
	if not _player.boat:
		_placer.start(data)
