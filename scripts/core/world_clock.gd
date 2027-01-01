extends Node
## The one source of game time. Crops, hunger, regrowth and daylight all read it.

## Sent every ten game minutes, and after the time is changed by a save.
signal ticked

const START_HOUR := 8.0
const DAWN := 6.0
const DUSK := 20.0
const TICK_HOURS := 1.0 / 6.0
## Where skipping ahead stops.
const SKIP_TO_DAY := 8.0
const SKIP_TO_NIGHT := 21.0
## Game hours per real second while skipping.
const SKIP_SPEED := 16.0

## Real minutes in one game day.
var day_length := 8.0
## Game hours since midnight on day 1.
var hours := START_HOUR

var _next_tick := 0.0
var _skip_left := 0.0


func _process(delta: float) -> void:
	var skipped := minf(_skip_left, SKIP_SPEED * delta)
	_skip_left -= skipped
	advance(hours_for(delta) + skipped)


## Game hours that pass in this many real seconds.
func hours_for(seconds: float) -> float:
	return seconds * 24.0 / (day_length * 60.0)


func advance(amount: float) -> void:
	hours += amount
	if hours >= _next_tick:
		_next_tick = hours + TICK_HOURS
		ticked.emit()


## Runs quickly forward to night, or to morning if it is night already.
func skip_ahead() -> void:
	if _skip_left <= 0.0:
		_skip_left = fposmod((SKIP_TO_DAY if is_night() else SKIP_TO_NIGHT) - hour_of_day(), 24.0)


func set_time(value: float) -> void:
	hours = value
	_skip_left = 0.0
	_next_tick = 0.0


func hour_of_day() -> float:
	return fmod(hours, 24.0)


func day() -> int:
	return int(hours / 24.0) + 1


func is_night() -> bool:
	return hour_of_day() >= DUSK or hour_of_day() < DAWN


func text() -> String:
	var hour := hour_of_day()
	return "Day %d   %02d:%02d" % [day(), int(hour), int(fmod(hour, 1.0) * 6.0) * 10]
