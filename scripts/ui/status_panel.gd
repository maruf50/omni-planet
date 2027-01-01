class_name StatusPanel
extends PanelContainer
## Health, stamina and hunger bars.

var _vitals: Vitals

@onready var _health: ProgressBar = %Health
@onready var _stamina: ProgressBar = %Stamina
@onready var _hunger: ProgressBar = %Hunger


func setup(vitals: Vitals) -> void:
	_vitals = vitals


func _process(_delta: float) -> void:
	_health.value = _vitals.health
	_stamina.value = _vitals.stamina
	_hunger.value = _vitals.hunger
