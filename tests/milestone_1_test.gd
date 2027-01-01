extends "res://tests/playthrough.gd"
## Milestone 1: movement, gathering, building, moving buildings, and saving.


func get_parts() -> Dictionary:
	return {
		"movement": test_movement,
		"gathering": test_gathering,
		"building": test_building,
		"moving": test_moving,
		"saving": test_saving,
	}


func test_inventory() -> void:
	var bag := Inventory.new(2)
	check(bag.add(wood, 60) == 0 and bag.slots[0].amount == 50 and bag.slots[1].amount == 10, "stacks split at their limit")
	check(bag.add(wood, 45) == 5 and bag.space_for(stone) == 0, "a full inventory returns the leftovers")
	check(not bag.remove(wood, 101) and bag.count(wood) == 100, "removing too many changes nothing")
	check(bag.remove(wood, 60) and bag.count(wood) == 40, "removing works across stacks")


func test_save_ids() -> void:
	var ids := {}
	var nodes := get_tree().get_nodes_in_group(&"resource_nodes")
	for node: ResourceNode in nodes:
		ids[node.save_id] = true
	check(ids.size() == nodes.size() and not ids.has(&""), "every resource has its own save ID (%d)" % nodes.size())


func test_movement() -> void:
	await shot("1_start")
	test_save_ids()
	test_inventory()
	var camera := get_viewport().get_camera_3d()
	for action: String in ["move_up", "move_down", "move_left", "move_right"]:
		var start := player.global_position
		Input.action_press(action)
		await wait(0.4)
		if action == "move_right":
			await shot("2_walking")
		Input.action_release(action)
		var moved := camera.unproject_position(player.global_position) - camera.unproject_position(start)
		var expected: Vector2 = {"move_up": Vector2.UP, "move_down": Vector2.DOWN, "move_left": Vector2.LEFT, "move_right": Vector2.RIGHT}[action]
		check(moved.normalized().dot(expected) > 0.99 and moved.length() > 50.0, "%s moves that way on screen" % action)
		await wait(0.2)
	await teleport(Vector3(35, 0, 0))
	Input.action_press("move_right")
	Input.action_press("move_down")
	await wait(1.0)
	Input.action_release("move_right")
	Input.action_release("move_down")
	check(player.position.x < 36.6 and player.is_on_floor(), "the world edge stops the player")
	await teleport(Vector3(20, 3, -15))
	check(absf(player.position.y - world.get_node("Terrain").height_at(20, -15)) < 0.1, "the player stands on hills")


func test_gathering() -> void:
	var tree: ResourceNode = world.get_node("Resources/Tree01")
	await teleport(Vector3(0, 0, 0))
	await point_at(tree.global_position + Vector3.UP * 0.9)
	check(player.interactor.target == tree, "pointing at a tree targets it")
	await shot("3_tree_targeted")
	await click()
	check(player.inventory.count(wood) == 0 and last_notice.begins_with("Too far"), "a distant tree can't be harvested")
	await harvest("Tree01")
	check(tree.hits_left == 0 and player.inventory.count(wood) == 6, "holding the button harvests the whole tree")
	check(not tree.visual.visible and tree.get_node("DepletedVisual").visible, "the tree leaves a stump")
	await harvest("Rock01")
	check(player.inventory.count(stone) == 6, "a rock gives stone")
	var mushroom: ResourceNode = world.get_node("Resources/Mushroom01")
	await teleport(mushroom.global_position + Vector3(0.8, 0, 0.8))
	await point_at(mushroom.global_position + Vector3.UP * 0.15)
	await shot("5_mushroom")
	await click()
	check(player.inventory.count(GameData.items[&"mushroom"]) == 1 and not mushroom.visual.visible, "a mushroom can be picked")
	await key("toggle_inventory")
	await wait(0.5)
	await shot("5_mushroom_picked")
	placer.start(GameData.buildings[&"house"])
	var other: ResourceNode = world.get_node("Resources/Mushroom02")
	await teleport(other.global_position + Vector3(4, 0, 4))
	await point_at(other.global_position)
	check(placer.problem == "Pick the mushroom here first.", "a house can't cover a mushroom (%s)" % placer.problem)
	placer.cancel()


func test_building() -> void:
	await harvest("Tree01")
	await harvest("Rock01")
	await teleport(Vector3(0, 0, 2))
	await key("toggle_build_menu")
	await shot("5_build_menu")
	var button: Button = world.ui.get_node("%Buildings").get_child(0)
	await move_mouse(button.get_global_rect().get_center())
	await click()
	check(placer.is_active(), "choosing a building starts placement")
	await point_at(Vector3(3.9, 0, 3.3))
	check(placer.problem == "You still need 4 Wood.", "an unaffordable house is refused (%s)" % placer.problem)
	await key("cancel")
	check(not placer.is_active(), "cancel stops placement")

	await harvest("Tree02")
	await teleport(Vector3(0, 0, 2))
	placer.start(GameData.buildings[&"house"])
	await point_at(Vector3(0, 0, 2))
	check(placer.problem == "You are standing in the way.", "can't build on the player (%s)" % placer.problem)
	await point_at(Vector3(7.5, 0, 2))
	check(placer.problem == "Something is in the way.", "can't build on a rock")
	await shot("6_invalid_spot")
	await click()
	check(placer.is_active() and buildings().is_empty(), "clicking an invalid spot builds nothing")
	await teleport(Vector3(-20, 4.5, -13))
	await point_at(Vector3(-20, world.get_node("Terrain").height_at(-20, -16.5), -16.5))
	check(placer.problem == "The ground is too steep here.", "can't build on a steep slope (%s)" % placer.problem)
	await teleport(Vector3(0, 0, 2))
	await point_at(Vector3(3.9, 0, 3.3))
	var ghost: Building = placer.get_child(0)
	var camera := get_viewport().get_camera_3d()
	var zoom := camera.size
	await key("rotate_building")
	check(is_equal_approx(ghost.rotation.y, PI / 4.0), "R turns the building")
	await wheel(MOUSE_BUTTON_WHEEL_DOWN)
	check(is_equal_approx(ghost.rotation.y, PI / 6.0), "the wheel turns it back the other way")
	await wheel(MOUSE_BUTTON_WHEEL_UP)
	await wheel(MOUSE_BUTTON_WHEEL_UP)
	check(is_equal_approx(ghost.rotation.y, PI / 3.0) and is_equal_approx(camera.size, zoom), "the wheel doesn't zoom while placing")
	check(placer.problem == "", "open ground is valid (%s)" % placer.problem)
	await shot("7_valid_spot")
	await click()
	check(buildings().size() == 1 and not placer.is_active(), "the house is built")
	check(is_equal_approx(buildings()[0].rotation.y, PI / 3.0), "the built house keeps its rotation")
	await wheel(MOUSE_BUTTON_WHEEL_UP)
	await wait(0.3)
	check(camera.size < zoom - 0.5, "the wheel zooms again after building")
	await wheel(MOUSE_BUTTON_WHEEL_DOWN)
	check(player.inventory.count(wood) == 2 and player.inventory.count(stone) == 0, "the cost is paid")
	check(player.interactor.enabled, "gathering works again after building")
	await wait(0.3)
	await shot("8_house")
	var roof: MeshInstance3D = buildings()[0].get_node("Visual/Roof")
	await teleport(Vector3(2.3, 0, 1.4))
	await wait(0.5)
	check(roof.has_meta(&"solid_material"), "a house hiding the player turns see-through")
	await shot("9_behind_house")
	await teleport(Vector3(-3, 0, 0))
	await wait(0.5)
	check(not roof.has_meta(&"solid_material"), "it turns solid again afterwards")


func test_moving() -> void:
	var start := Vector3(3.9, 0, 3.3)
	var house := placer.spawn(GameData.buildings[&"house"], start, 0.0, "test")
	await teleport(Vector3(0, 0, 2))
	await point_at(start + Vector3.UP * 1.5)
	check(placer.hovered == house, "pointing at a house selects it")
	await shot("11_house_selected")
	await key("move_building")
	check(placer.is_moving(), "M picks the house up")
	await point_at(Vector3(7.5, 0, 2))
	await click()
	check(placer.is_moving() and house.position == start, "a house can't be moved onto a rock")
	await point_at(start + Vector3(0.5, 0, 0))
	check(placer.problem == "", "its own old spot doesn't block it, and it's free (%s)" % placer.problem)
	await key("cancel")
	check(house.position == start and house.rotation.y == 0.0 and not placer.is_active(), "cancelling leaves it where it was")

	await point_at(start + Vector3.UP * 1.5)
	await key("move_building")
	await point_at(Vector3(-3.2, 0, 0.9))
	await key("rotate_building")
	await shot("12_moving")
	await key("quick_save")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	check(saved.buildings.size() == 1 and is_equal_approx(saved.buildings[0].position[0], start.x), "saving halfway keeps the house safe")
	await click()
	check(buildings().size() == 1 and house.position.distance_to(Vector3(-3.2, 0, 0.9)) < 0.2
			and is_equal_approx(house.rotation.y, PI / 4.0), "the house moves and turns (%s)" % house.position)
	var roof: MeshInstance3D = house.get_node("Visual/Roof")
	await wait(0.4)
	check(not roof.has_meta(&"solid_material"), "it's solid again")
	await shot("13_moved")
	await key("quick_load")
	await wait(0.2)
	check(buildings().size() == 1 and buildings()[0].position.distance_to(start) < 0.01, "loading after a move works")


func test_saving() -> void:
	await harvest("Tree01")
	player.inventory.add(wood, 6)
	player.inventory.add(stone, 6)
	await teleport(Vector3(0, 0, 2))
	placer.start(GameData.buildings[&"house"])
	await key("rotate_building")
	await point_at(Vector3(3.9, 0, 3.3))
	await click()
	check(buildings().size() == 1, "a house is ready to save")
	var house: Building = buildings()[0]
	var at := house.position
	var angle := house.rotation.y
	var uid := house.uid
	var player_at := player.position
	await key("quick_save")
	check(last_notice == "Game saved.", "F5 saves")

	# A fresh world stands in for restarting the game.
	await open_world()
	check(buildings().is_empty() and player.inventory.count(wood) == 0, "a new game starts empty")
	await key("quick_load")
	check(last_notice == "Game loaded.", "F9 loads")
	check(player.position.distance_to(player_at) < 0.1, "the player's position is restored")
	check(player.inventory.count(wood) == 2, "the inventory is restored")
	check(buildings().size() == 1 and buildings()[0].position.distance_to(at) < 0.01
			and is_equal_approx(buildings()[0].rotation.y, angle) and buildings()[0].uid == uid, "the house is restored")
	check(world.get_node("Resources/Tree01").hits_left == 0 and world.get_node("Resources/Tree03").hits_left == 3, "harvested trees stay harvested")
	await key("quick_load")
	check(buildings().size() == 1, "loading twice doesn't duplicate the house")
	await key("toggle_inventory")
	await shot("10_loaded_with_inventory")
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string("{\"version\": 1, \"player\": {}}")
	file.close()
	check(not world.save_manager.load_game() and buildings().size() == 1, "a damaged save is refused and changes nothing")
