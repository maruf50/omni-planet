class_name DayCycle
extends Node
## Colours the view and dims the sun by time of day. Nights stay readable.

const NIGHT := Color(0.58, 0.66, 0.95)
const DAWN := Color(1.0, 0.87, 0.8)
const DAY := Color.WHITE
const SUNSET := Color(1.0, 0.88, 0.9)
const NIGHT_SUN := 0.45
## Houses stay warmly lit all night.
const INDOORS_DAY := Color(1.0, 0.98, 0.94)
const INDOORS_NIGHT := Color(1.0, 0.86, 0.7)
const SKY := preload("res://materials/sky.tres")
const FIREFLY := preload("res://materials/firefly.tres")

@export var sun: DirectionalLight3D
@export var pixel_view: PixelView

## Set by Interiors.
var indoors := false

## Hour and colour pairs, blended in between.
var _keys: Array = [
	[0.0, NIGHT], [4.5, NIGHT], [6.0, DAWN], [8.0, DAY],
	[17.0, DAY], [19.0, SUNSET], [20.5, NIGHT], [24.0, NIGHT],
]


func _ready() -> void:
	WorldClock.ticked.connect(_update_sky)
	_update_sky()


func _update_sky() -> void:
	SKY.set_shader_parameter(&"night", 1.0 - daylight(WorldClock.hour_of_day()))


func _process(_delta: float) -> void:
	var hour := WorldClock.hour_of_day()
	if indoors:
		pixel_view.tint = INDOORS_NIGHT.lerp(INDOORS_DAY, daylight(hour))
		pixel_view.keep_glow = 0.0
		sun.light_energy = 1.0
		return
	pixel_view.tint = _tint(hour)
	pixel_view.keep_glow = 1.0 - daylight(hour)
	FIREFLY.set_shader_parameter(&"night", 1.0 - daylight(hour))
	sun.light_energy = lerpf(NIGHT_SUN, 1.0, daylight(hour))


## 0 at night, 1 by day.
static func daylight(hour: float) -> float:
	return minf(smoothstep(4.5, 7.0, hour), 1.0 - smoothstep(18.5, 20.5, hour))


func _tint(hour: float) -> Color:
	for i in range(1, _keys.size()):
		if hour <= _keys[i][0]:
			var before: Array = _keys[i - 1]
			return (before[1] as Color).lerp(_keys[i][1], inverse_lerp(before[0], _keys[i][0], hour))
	return NIGHT
