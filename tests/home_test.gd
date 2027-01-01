extends "res://tests/playthrough.gd"
## Going inside a house: sleeping, sitting, reading, storing things, and saving it all.

const HOUSE_AT := Vector3(3.9, 0, 3.3)
const CORNER := Vector2(1200, 150)

var interiors: Interiors


func get_parts() -> Dictionary:
	return {"home": test_home, "home_storage": test_storage, "home_first_person": test_first_person}


func build_house(angle := 0.0, uid := "home") -> Building:
	interiors = world.get_node("Interiors")
	var house := placer.spawn(GameData.buildings[&"house"], HOUSE_AT, angle, uid)
	await wait(0.1)
	return house


func stand_at_door(house: Building) -> void:
	await teleport(house.to_global(Vector3(-0.6, 0, 2.6)))
	await move_mouse(CORNER)


func go_in(house: Building) -> void:
	await stand_at_door(house)
	await right_click()
	await wait(0.3)


## Stands next to something in the room.
func stand_by(piece: String, offset: Vector3) -> Interactable:
	var found: Interactable = interiors.current.get_node(piece)
	player.visual.rotation.y = atan2(offset.x, offset.z)
	await teleport(found.global_position + offset)
	await move_mouse(CORNER)
	return found


func test_home() -> void:
	var house := await build_house()
	await stand_at_door(house)
	check(player.interactor.nearby == house.get_node("Door"), "the door can be used from in front")
	await shot("h_1_door")
	var before := player.position
	# Walk into the door. North on the map is up and to the right.
	Input.action_press("move_up")
	Input.action_press("move_left")
	Input.action_release("move_left")
	Input.action_press("move_right")
	await wait(1.2)
	check(interiors.is_inside(), "walking into the door goes inside")
	await wait(1.0)
	check(interiors.is_inside(), "holding the keys doesn't leave again")
	Input.action_release("move_up")
	Input.action_release("move_right")
	await wait(0.2)
	check(absf(player.position.y) < 0.1, "there's a floor to stand on")
	await stand_by("Door", Vector3(0, 0, -1.2))
	await shot("h_2_inside")
	await key("toggle_build_menu")
	check(last_notice == "You can only build outside." and not world.ui.get_node("%BuildMenu").visible, "no building indoors")

	# Sit.
	var chair := await stand_by("Chair", Vector3(0.9, 0, 0.2))
	check(player.interactor.nearby == chair, "the chair is chosen")
	await right_click()
	check(player.is_resting, "right click sits down")
	await shot("h_3_sitting")
	await right_click()
	check(not player.is_resting and player.interactor.enabled, "another click stands up")
	await right_click()
	Input.action_press("move_right")
	await wait(0.4)
	Input.action_release("move_right")
	check(not player.is_resting and player.position.distance_to(chair.global_position) > 0.6, "walking also stands up")

	# Read.
	var shelf := await stand_by("Bookshelf", Vector3(0, 0, 0.9))
	await right_click()
	var books: Control = world.ui.get_node("%BookPanel")
	check(player.interactor.nearby == shelf and books.visible and GameData.books.size() == 4, "the shelf opens the books")
	var list: Control = world.ui.get_node("%BookList")
	await move_mouse(list.get_child(3).get_global_rect().get_center())
	await click()
	check(world.ui.get_node("%BookTitle").text == GameData.books[3].title, "another book can be chosen")
	await shot("h_4_reading")
	await teleport(player.position + Vector3(0, 0, 3))
	check(not books.visible, "walking away closes the book")

	# Sleep.
	WorldClock.set_time(22.0)
	player.vitals.health = 30.0
	player.vitals.stamina = 10.0
	await stand_by("Bed", Vector3(1.1, 0, 0.3))
	await shot("h_5_night")
	await right_click()
	check(player.is_resting and interiors.busy, "right click goes to bed")
	await shot("h_6_bed")
	await key("quick_save")
	check(not FileAccess.file_exists(save_path), "saving waits until they wake")
	await wait(1.8)
	check(WorldClock.day() == 2 and absf(WorldClock.hour_of_day() - 7.0) < 0.3, "they wake at seven the next morning")
	check(player.vitals.health > 99.0 and player.vitals.stamina > 99.0 and player.vitals.hunger < 90.0, "rested, and hungrier")
	check(not player.is_resting and not player.frozen, "and up again")

	# Leave.
	await stand_by("Door", Vector3(0, 0, -1.0))
	Input.action_press("move_down")
	Input.action_press("move_left")
	await wait(1.2)
	Input.action_release("move_down")
	Input.action_release("move_left")
	await wait(0.3)
	check(not interiors.is_inside() and player.position.distance_to(before) < 3.0, "walking out of the door goes outside")
	await shot("h_7_outside")


func test_storage() -> void:
	# A turned house, so the door faces another way.
	var house := await build_house(PI / 2.0)
	player.inventory.add(wood, 20)
	player.inventory.add(stone, 5)
	await go_in(house)
	check(interiors.is_inside(), "right click goes inside")
	await stand_by("Chest", Vector3(0, 0, 1.0))
	await right_click()
	var panel: Control = world.ui.get_node("%StoragePanel")
	check(panel.visible, "the chest opens")
	await move_mouse(world.ui.get_node("%CarriedSlots").get_child(0).get_global_rect().get_center())
	await click()
	check(house.storage.count(wood) == 20 and player.inventory.count(wood) == 0, "clicking a stack stores it")
	await shot("h_8_storage")
	await move_mouse(world.ui.get_node("%CarriedSlots").get_child(1).get_global_rect().get_center())
	await click()
	await move_mouse(world.ui.get_node("%StoredSlots").get_child(1).get_global_rect().get_center())
	await click()
	check(house.storage.count(stone) == 0 and player.inventory.count(stone) == 5, "clicking it again takes it back")
	house.storage.slots.fill(Inventory.Stack.new(stone, stone.stack_limit))
	check(not player.inventory.move_to(0, house.storage) and player.inventory.count(stone) == 5, "a full chest loses nothing")
	house.storage.slots.fill(null)
	house.storage.add(wood, 20)
	await key("cancel")
	check(not panel.visible, "Esc closes it")

	# Save indoors, and come back in a fresh world.
	var at := player.position
	await key("quick_save")
	await open_world()
	await key("quick_load")
	await wait(0.3)
	interiors = world.get_node("Interiors")
	house = buildings()[0]
	check(interiors.is_inside() and interiors.building == house and player.position.distance_to(at) < 0.1, "loading comes back indoors")
	check(house.storage.count(wood) == 20, "the chest is saved")
	var outside := interiors.outside
	await stand_by("Door", Vector3(0, 0, -1.0))
	await right_click()
	await wait(0.4)
	check(not interiors.is_inside() and player.position.distance_to(outside) < 0.3, "and the way out still works")
	check(get_viewport().get_camera_3d().size > 8.9, "the outdoor view returns")

	# Each house has its own chest.
	var second := placer.spawn(GameData.buildings[&"house"], Vector3(-3.2, 0, 0.9), 0.0, "second")
	check(second.storage.count(wood) == 0, "each house has its own chest")

	# A Milestone 2 save.
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 2, "time": 9.0, "resources": {}, "farm": [],
		"player": {"position": [1.0, 0.0, 1.0], "rotation": 0.5, "inventory": [], "slot": 0, "vitals": {}},
		"buildings": [{"uid": "a", "id": "house", "position": [3.9, 0.0, 3.3], "rotation": 0.0}]}))
	file.close()
	check(world.save_manager.load_game() and buildings().size() == 1, "older saves still load")


func test_first_person() -> void:
	var house := await build_house()
	await stand_at_door(house)
	var view: FirstPerson = world.get_node("FirstPerson")
	await key("toggle_view")
	view.face(0.0)
	await wait(0.2)
	await shot("h_9_fp_door")
	Input.action_press("move_up")
	await wait(1.2)
	Input.action_release("move_up")
	check(interiors.is_inside(), "walking in works in first person")
	await wait(0.4)
	await teleport(interiors.to_global(Vector3(1.8, 0, 1.8)))
	view.face(0.7)
	await wait(0.2)
	check(interiors.current.get_node("NearWalls").visible, "all four walls are there")
	await shot("h_10_fp_inside")
	view.face(PI - 0.3)
	await wait(0.2)
	await shot("h_11_fp_exit")
	await teleport(interiors.to_global(Vector3(0.3, 0, -1.2)))
	view.face(0.0)
	await wait(0.2)
	check(player.interactor.target == interiors.current.get_node("Bookshelf"), "the crosshair finds the shelf")
	await key("toggle_view")
	check(not interiors.current.get_node("NearWalls").visible, "the near walls open up from above")
