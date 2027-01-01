extends Node3D
## Connects the main systems. The systems themselves live in their own scripts.

@onready var player: Player = $Player
@onready var placer: BuildingPlacer = $BuildingPlacer
@onready var save_manager: SaveManager = $SaveManager
@onready var ui: GameUI = $GameUI


func _ready() -> void:
	WorldClock.set_time(WorldClock.START_HOUR)
	ui.setup(player, placer, $Farm, $FirstPerson, $Interiors)


func _unhandled_input(event: InputEvent) -> void:
	if $Interiors.busy:
		return
	if event.is_action_pressed("quick_save"):
		save_manager.save_game()
	elif event.is_action_pressed("quick_load"):
		save_manager.load_game()
