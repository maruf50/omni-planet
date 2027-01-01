extends "res://tests/playthrough.gd"
## Right click on whatever is near, the first-person view, and how the character moves.


func get_parts() -> Dictionary:
	return {"auto": test_auto, "first_person": test_first_person, "motion": test_motion, "outlines": test_outlines}


func look(pixels: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = Vector2(640, 360)
	event.relative = pixels
	get_viewport().push_input(event, true)
	set_meta(&"mouse", event.position)
	await wait(0.15)


func test_auto() -> void:
	var far_corner := Vector2(900, 200)
	var tree: ResourceNode = world.get_node("Resources/Tree01")
	await teleport(tree.global_position + Vector3(1, 0, 1))
	await move_mouse(far_corner)
	check(player.interactor.target == null and player.interactor.nearby == tree, "the tree beside you is chosen")
	await shot("c_1_nearby")
	await right_click()
	check(tree.hits_left == 2, "right click chops it without pointing at it")
	mouse_button(true, MOUSE_BUTTON_RIGHT)
	await wait(1.4)
	mouse_button(false, MOUSE_BUTTON_RIGHT)
	await wait(0.1)
	check(tree.hits_left == 0 and player.inventory.count(wood) == 6, "holding it keeps going")

	var mushroom: ResourceNode = world.get_node("Resources/Mushroom01")
	await teleport(mushroom.global_position + Vector3(0.7, 0, 0.7))
	await move_mouse(far_corner)
	await right_click()
	check(mushroom.hits_left == 0, "right click picks a mushroom")

	# Farming, including skipping plants that aren't ready.
	await teleport(Vector3(0, 0, 2))
	await move_mouse(far_corner)
	var farm: Farm = world.get_node("Farm")
	var plot := farm.add_plot(Vector2i(0, 3))
	await wait(0.1)
	check(player.interactor.nearby == null, "empty soil is ignored without seeds")
	player.inventory.slots[0] = Inventory.Stack.new(GameData.items[&"carrot_seeds"], 2)
	await right_click()
	check(plot.crop != null, "right click plants held seeds")
	check(player.interactor.nearby == null, "growing crops are ignored")
	WorldClock.advance(15.0)
	await right_click()
	check(plot.crop == null or plot.growth() < 0.1, "right click harvests")

	# A slime matters more than a closer plant.
	farm.add_plot(Vector2i(-1, 3)).plant(GameData.crops[&"carrot"], WorldClock.hours - 20.0)
	var slime: Slime = world.get_node("NightCreatures").spawn(player.position + Vector3(1.5, 0.1, 0))
	await wait(0.1)
	check(player.interactor.nearby == slime, "slimes come first")
	world.get_node("NightCreatures").clear()
	await wait(0.1)

	# Right click still cancels and closes.
	placer.start(GameData.buildings[&"house"])
	await right_click()
	check(not placer.is_active(), "right click still cancels placing")
	await key("toggle_inventory")
	var ripe: SoilPlot = farm.plots()[1]
	mouse_button(true, MOUSE_BUTTON_RIGHT)
	mouse_button(false, MOUSE_BUTTON_RIGHT)
	await wait(0.3)
	check(not world.ui.get_node("%InventoryPanel").visible and ripe.is_ripe(), "closing a menu does nothing else")


func test_first_person() -> void:
	var view: FirstPerson = world.get_node("FirstPerson")
	var tree: ResourceNode = world.get_node("Resources/Tree01")
	await teleport(Vector3(0, 0, 0))
	await key("toggle_view")
	var camera := get_viewport().get_camera_3d()
	check(view.active and camera.projection == Camera3D.PROJECTION_PERSPECTIVE, "V switches to first person")
	await shot("c_2_first_person")
	var yaw := camera.rotation.y
	await look(Vector2(200, 0))
	check(camera.rotation.y < yaw - 0.3, "moving the mouse right looks right")
	await look(Vector2(0, -5000))
	check(camera.rotation.x < 1.5 and camera.rotation.x > 1.2, "you can't tip over backwards")
	await shot("c_3_sky")
	await look(Vector2(0, 560))
	var start := player.position
	Input.action_press("move_up")
	await wait(0.4)
	Input.action_release("move_up")
	var moved := (player.position - start).normalized()
	check(moved.dot(-camera.global_basis.z.slide(Vector3.UP).normalized()) > 0.98, "W walks where you look")

	# Look straight at a tree and chop it.
	await teleport(tree.global_position + Vector3(1.2, 0, 1.2))
	await aim(view, tree.global_position + Vector3.UP * 0.8)
	check(player.interactor.target == tree, "the crosshair points at things")
	mouse_button(true)
	await wait(0.1)
	await shot("c_4_chopping")
	await wait(1.4)
	mouse_button(false)
	check(tree.hits_left == 0, "left click uses what the crosshair is on")

	# Farming and building work too.
	await teleport(Vector3(0, 0, 2))
	player.inventory.slots[0] = Inventory.Stack.new(GameData.items[&"hoe"], 1)
	player.selected_slot = 0
	await aim(view, Vector3(1.5, 0, 3.5))
	await click()
	await wait(0.5)
	check(world.get_node("Farm").plots().size() == 1, "soil can be tilled")
	await shot("c_5_soil")
	player.inventory.add(wood, 10)
	player.inventory.add(stone, 6)
	await key("toggle_build_menu")
	check(view.menu_open, "menus free the mouse")
	await move_mouse(world.ui.get_node("%Buildings").get_child(0).get_global_rect().get_center())
	await click()
	check(placer.is_active() and not view.menu_open, "a building can be chosen")
	await aim(view, Vector3(-4, 0, -2))
	await shot("c_6_placing")
	if placer.problem != "":
		await aim(view, Vector3(5.5, 0, 6.5))
	check(placer.problem == "", "and placed (%s)" % placer.problem)
	await click()
	check(buildings().size() == 1, "the house is built")
	await shot("c_7_house")
	WorldClock.set_time(22.0)
	await aim(view, player.position + Vector3(-5, 3.5, -5))
	await shot("c_8_night")

	check(Engine.get_frames_per_second() > 50.0, "it runs smoothly (%d FPS)" % Engine.get_frames_per_second())
	await key("toggle_view")
	check(not view.active and get_viewport().get_camera_3d().projection == Camera3D.PROJECTION_ORTHOGONAL, "V switches back")
	check(player.visual.get_node("Body/Arms") != null and world.get_node("PixelView").blur > 0.0, "the normal look returns")
	await wait(0.3)
	await shot("c_9_back")


func aim(view: FirstPerson, at: Vector3) -> void:
	var offset := at - (player.position + Vector3.UP * view.eye_height)
	view._yaw = atan2(-offset.x, -offset.z)
	view._pitch = atan2(offset.y, Vector2(offset.x, offset.z).length())
	await look(Vector2.ZERO)


## Watches the character for a while. Returns the lowest and highest lean and height.
func watch(seconds: float, shot_name := "") -> Dictionary:
	var seen := {"left": 0.0, "right": 0.0, "low": 1.0, "high": 1.0}
	var until := Time.get_ticks_msec() + seconds * 1000.0
	var left_taken := false
	var right_taken := false
	var low_taken := false
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		var visual := player.visual
		seen.left = maxf(seen.left, visual.rotation.z)
		seen.right = minf(seen.right, visual.rotation.z)
		seen.low = minf(seen.low, visual.scale.y)
		seen.high = maxf(seen.high, visual.scale.y)
		if shot_name == "":
			continue
		if not left_taken and visual.rotation.z > 0.09:
			left_taken = true
			await shot(shot_name + "_left")
		elif not right_taken and visual.rotation.z < -0.09:
			right_taken = true
			await shot(shot_name + "_right")
		elif not low_taken and visual.scale.y < 0.84:
			low_taken = true
			await shot(shot_name + "_squash")
	return seen


func test_motion() -> void:
	var visual := player.visual
	await teleport(Vector3(0, 0, 0))
	await shot("d_still")
	Input.action_press("move_down")
	await wait(0.2)
	var walking := await watch(0.8, "d_walk")
	check(walking.left > 0.07 and walking.right < -0.07, "walking rocks to both sides (%.2f, %.2f)" % [walking.left, walking.right])
	Input.action_press("sprint")
	await wait(0.2)
	var running := await watch(0.7)
	Input.action_release("sprint")
	Input.action_release("move_down")
	check(running.left > walking.left * 1.2, "running rocks more (%.2f)" % running.left)
	await wait(0.4)
	check(absf(visual.rotation.z) < 0.001, "standing still is upright")

	var tree: ResourceNode = world.get_node("Resources/Tree01")
	await teleport(tree.global_position + Vector3(1, 0, 1))
	await move_mouse(Vector2(900, 200))
	mouse_button(true, MOUSE_BUTTON_RIGHT)
	var hitting := await watch(1.3, "d_hit")
	mouse_button(false, MOUSE_BUTTON_RIGHT)
	check(hitting.low < 0.85, "hitting squashes the character (%.2f)" % hitting.low)
	check(hitting.high > 1.04, "winding up stretches them (%.2f)" % hitting.high)
	await wait(0.8)
	check(visual.scale.is_equal_approx(Vector3.ONE), "they return to normal size")


## Average brightness around the tree trunk and rocks, away from the interface.
func brightness() -> float:
	await wait(0.1)
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var total := 0.0
	var counted := 0
	for y in range(image.get_height() / 6, image.get_height() * 3 / 4, 3):
		for x in range(image.get_width() / 4, image.get_width(), 3):
			total += image.get_pixel(x, y).get_luminance()
			counted += 1
	return total / counted


func test_outlines() -> void:
	var view: PixelView = world.get_node("PixelView")
	var house := placer.spawn(GameData.buildings[&"house"], Vector3(3.9, 0, 3.3), 0.0, "outlined")
	await teleport(Vector3(3.5, 0, 6.3))
	await move_mouse(Vector2(1000, 500))
	get_tree().paused = true
	var strength := view.outline
	process_mode = PROCESS_MODE_ALWAYS
	world.process_mode = PROCESS_MODE_PAUSABLE
	view.process_mode = PROCESS_MODE_ALWAYS
	view.outline = 0.0
	var plain := await brightness()
	await shot("o_1_off")
	view.outline = strength
	var outlined := await brightness()
	await shot("o_2_on")
	check(outlined < plain - 0.001 and outlined > plain - 0.05, "outlines show, but gently (%.4f to %.4f)" % [plain, outlined])
	get_tree().paused = false
	await teleport(Vector3(2.3, 0, 1.4))
	await wait(0.5)
	await shot("o_3_see_through")
	await teleport(Vector3(-0.5, 0, 6.5))
	await key("toggle_view")
	world.get_node("FirstPerson").face(-0.9)
	await wait(0.4)
	await shot("o_4_first_person")
	check(Engine.get_frames_per_second() > 50.0, "it still runs smoothly (%d FPS)" % Engine.get_frames_per_second())
	await key("toggle_view")
	var interiors: Interiors = world.get_node("Interiors")
	interiors.open(house, player.position)
	player.place(interiors.current.entrance.global_position, 0.0)
	world.get_node("CameraRig").snap_to_target()
	await wait(0.4)
	await shot("o_5_indoors")
	interiors.close()
	player.place(Vector3(0.5, 0, 3.5), 0.0)
	world.get_node("CameraRig").snap_to_target()
	WorldClock.set_time(22.0)
	await wait(0.4)
	await shot("o_6_night")
