class_name HeldButton
extends RefCounted
## Tracks a held button, keeping even the quickest click for one full physics step.

var held := false

var _release_wanted := false
var _ticks := 0


func press() -> void:
	held = true
	_release_wanted = false
	_ticks = 0


func release() -> void:
	_release_wanted = true


func clear() -> void:
	held = false
	_release_wanted = false


## Call once at the start of each physics step.
func tick() -> void:
	if _release_wanted and _ticks > 0:
		clear()
	_ticks += 1
