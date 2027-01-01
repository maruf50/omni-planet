extends Node
## Shared helpers for automated playthroughs using simulated input.
## Run one: godot --path . res://tests/milestone_1_test.tscn
## Options go after "--":
##   --only=<part>      run one part. Parts are independent, so they can run at the same time.
##   --shots=<folder>   save screenshots there
## Never touches the player's real save.

const WORLD := preload("res://scenes/world/world.tscn")

var save_path := "user://test_save.json"
var world: Node3D
var player: Player
var placer: BuildingPlacer
var wood: ItemData
var stone: ItemData
var failures := 0
var shots_dir := ""
var last_notice := ""


## Part names and the functions that run them.
func get_parts() -> Dictionary:
	return {}


func _ready() -> void:
	# Keep the real mouse from disturbing the simulated one.
	get_window().mouse_passthrough = true
	var parts := get_parts()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots_dir = arg.trim_prefix("--shots=")
		elif arg.begins_with("--only="):
			var only := arg.trim_prefix("--only=")
			parts = {only: parts[only]}
			save_path = "user://test_save_%s.json" % only
	wood = GameData.items[&"wood"]
	stone = GameData.items[&"stone"]
	EventBus.notice.connect(func(text: String) -> void: last_notice = text)
	for part: String in parts:
		DirAccess.remove_absolute(save_path)
		await open_world()
		await parts[part].call()
	DirAccess.remove_absolute(save_path)
	print("RESULT: %s" % ("ALL PASSED" if failures == 0 else "%d FAILED" % failures))
	get_tree().quit(mini(failures, 1))


func open_world() -> void:
	if world:
		world.queue_free()
		await world.tree_exited
	world = WORLD.instantiate()
	add_child(world)
	player = world.player
	placer = world.placer
	world.save_manager.save_path = save_path
	world.get_node("FirstPerson").capture_mouse = false
	await wait(0.5)


func check(passed: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if passed else "FAIL", what])
	if not passed:
		failures += 1


func buildings() -> Array[Node]:
	return world.get_node("Buildings").get_children()


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func teleport(to: Vector3) -> void:
	player.position = to + Vector3.UP * 0.05
	player.velocity = Vector3.ZERO
	await wait(0.3)
	world.get_node("CameraRig").snap_to_target()
	await wait(0.1)


func harvest(node_name: String) -> void:
	var node: ResourceNode = world.get_node("Resources/" + node_name)
	await teleport(node.global_position + Vector3(1, 0, 1).normalized() * (node.radius + 1.0))
	await point_at(node.global_position + Vector3.UP * 0.5)
	mouse_button(true)
	await wait(0.65)
	await shot("4_harvest_" + node_name)
	await wait(1.2)
	mouse_button(false)
	await wait(0.1)


func point_at(at: Vector3) -> void:
	await move_mouse(get_viewport().get_camera_3d().unproject_position(at))


func move_mouse(to: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = to
	get_viewport().push_input(event, true)
	set_meta(&"mouse", to)
	await wait(0.1)


func mouse_button(pressed: bool, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.position = get_meta(&"mouse")
	get_viewport().push_input(event, true)


func wheel(button: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	event.position = get_meta(&"mouse")
	get_viewport().push_input(event, true)
	await wait(0.1)


func right_click() -> void:
	mouse_button(true, MOUSE_BUTTON_RIGHT)
	await get_tree().process_frame
	mouse_button(false, MOUSE_BUTTON_RIGHT)
	await wait(0.6)


func click() -> void:
	mouse_button(true)
	await get_tree().process_frame
	mouse_button(false)
	await wait(0.1)


func key(action: String) -> void:
	var event: InputEvent = InputMap.action_get_events(action)[0].duplicate()
	event.set(&"pressed", true)
	get_viewport().push_input(event)
	await wait(0.1)


func shot(shot_name: String) -> void:
	if shots_dir == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots_dir.path_join(shot_name + ".png"))
