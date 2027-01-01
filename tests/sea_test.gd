extends "res://tests/playthrough.gd"
## The coast, the boat, the island, and saving at sea.

const CORNER := Vector2(1200, 300)

var terrain: Terrain
var boat: Boat


func get_parts() -> Dictionary:
	return {"coast": test_coast, "sailing": test_sailing, "island": test_island, "sea_saving": test_saving}


func look_up() -> void:
	terrain = world.get_node("Terrain")
	boat = world.get_node("Boat")


func to_boat() -> void:
	# Wherever it is moored along the beach.
	var at := boat.position - Vector3(2.4, 0.0, 0.0)
	await teleport(Vector3(at.x, terrain.height_at(at.x, at.z), at.z))
	await move_mouse(CORNER)


## Sails towards a point until close, or until time is up.
func sail_to(goal: Vector3, close := 1.0, seconds := 20.0) -> void:
	var until := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < until:
		var offset := goal - boat.position
		offset.y = 0.0
		if offset.length() < close:
			break
		press_towards(offset)
		await get_tree().physics_frame
	press_towards(Vector3.ZERO)


func press_towards(direction: Vector3) -> void:
	var local := direction.rotated(Vector3.UP, -get_viewport().get_camera_3d().global_rotation.y).normalized()
	for action: String in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)
	if local.x:
		Input.action_press("move_right" if local.x > 0.0 else "move_left", absf(local.x))
	if local.z:
		Input.action_press("move_down" if local.z > 0.0 else "move_up", absf(local.z))


func test_coast() -> void:
	look_up()
	var flat := true
	for z in range(-36, 37, 2):
		flat = flat and terrain.height_at(36.0, z) > -0.01 and terrain.is_playable(Vector3(36, 0, z))
	check(flat, "all the old land is still there")
	await teleport(Vector3(39, 0.1, 8))
	await shot("s_1_beach")
	press_towards(Vector3.RIGHT)
	await wait(2.5)
	press_towards(Vector3(1, 0, 1))
	await wait(1.0)
	press_towards(Vector3.ZERO)
	check(player.position.x < 44.0 and terrain.is_land(player.position.x, player.position.z), "deep water stops you (%s)" % player.position)
	check(player.position.y < terrain.sea_level + 0.1, "but you can wade")
	await shot("s_2_wading")
	player.inventory.slots[0] = Inventory.Stack.new(GameData.items[&"hoe"], 1)
	var farm: Farm = world.get_node("Farm")
	check(farm.check_cell(Vector2i(39, 8)) == "Nothing grows in sand.", "sand can't be tilled")
	check(not terrain.is_playable(Vector3(60, 0, 0)) and terrain.is_playable(Vector3(100, 0, -4)), "you can build on the island but not the sea")


func test_sailing() -> void:
	look_up()
	await to_boat()
	check(player.interactor.nearby == boat, "the boat can be boarded from the beach")
	await shot("s_3_boat")
	await right_click()
	check(player.boat == boat and not player.interactor.enabled, "right click sets sail")
	await key("toggle_build_menu")
	check(last_notice == "Go ashore to build.", "no building from the boat")
	await sail_to(Vector3(60, 0, 0))
	await shot("s_4_sailing")
	await right_click()
	check(player.boat == boat and last_notice == "Sail closer to the shore first.", "you can't step off at sea")
	# Keep pushing at the island: the shore has to stop the boat.
	await sail_to(Vector3(100, 0, -4), 1.0, 11.0)
	check(boat.position.x > 78.0 and terrain.height_at(boat.position.x, boat.position.z) < terrain.sea_level, "it reaches the island and stays afloat (%s)" % boat.position)
	await shot("s_5_arriving")
	await right_click()
	check(player.boat == null and terrain.is_on_island(player.position), "click steps ashore")
	await wait(0.3)
	check(player.is_on_floor() and player.interactor.enabled, "and you can walk about")
	await move_mouse(CORNER)
	player.visual.rotation.y = boat.rotation.y + PI
	var beached := boat.position
	boat.interact(player)
	await sail_to(beached - Vector3(12, 0, 0))
	check(boat.position.distance_to(beached) > 8.0, "it gets away from the shore again")
	await key("toggle_view")
	world.get_node("FirstPerson").face(-PI / 2.0)
	await wait(0.4)
	await shot("s_6_first_person")
	await key("toggle_view")
	# Out to sea.
	boat.place(Vector3(60, 0, 40), 0.0)
	await sail_to(Vector3(60, 0, 100), 1.0, 3.0)
	check(boat.position.z <= 46.0, "it can't leave the map")
	# Fainting.
	player.vitals.hurt(500.0)
	await wait(0.3)
	check(player.boat == null and player.position.distance_to(player.home) < 1.0 and boat.position.x < 44.0, "fainting brings you and the boat home")


func test_island() -> void:
	look_up()
	var night: NightCreatures = world.get_node("NightCreatures")
	night.enabled = false
	var palm: ResourceNode = world.get_node("Resources/IslandPalm01")
	await teleport(palm.global_position + Vector3(0.6, 0.1, 0.6))
	await move_mouse(CORNER)
	await shot("s_7_palm")
	player.visual.rotation.y = PI / 4.0
	await right_click()
	var coconut: ItemData = GameData.items[&"coconut"]
	check(player.inventory.count(coconut) == 2, "palms give coconuts")
	check(palm.get_node("DepletedVisual").visible and not palm.get_node("CollisionShape3D").disabled, "the palm stays standing")
	player.vitals.hunger = 40.0
	player.selected_slot = 0
	await key("eat")
	check(player.vitals.hunger > 65.0, "coconuts are food")
	WorldClock.advance(50.0)
	await wait(0.2)
	check(palm.hits_left == 1, "coconuts grow back")
	WorldClock.set_time(10.0)
	# Crabs.
	var crabs := get_tree().get_nodes_in_group(&"crabs")
	check(crabs.size() == 11, "there are crabs")
	var crab: Crab = crabs[0]
	await teleport(crab.global_position + Vector3(1.0, 0.2, 0.0))
	await shot("s_8_crab")
	await wait(2.0)
	check(crab.global_position.distance_to(player.global_position) > 2.0, "crabs run from you")
	var dry := true
	for other: Crab in crabs:
		dry = dry and terrain.sand_at(other.position.x, other.position.z) > 0.4 and other.position.y > terrain.sea_level
	check(dry, "and stay on the sand")
	# The forest.
	var trees := 0
	for node: ResourceNode in get_tree().get_nodes_in_group(&"resource_nodes"):
		if terrain.is_on_island(node.global_position):
			trees += int(node.item == wood)
			if absf(node.global_position.y - terrain.height_at(node.global_position.x, node.global_position.z)) > 0.05:
				check(false, "%s isn't on the ground" % node.name)
	check(trees == 14, "there is a small forest")
	await teleport(Vector3(95.5, terrain.height_at(95.5, -4.5) + 0.1, -4.5))
	var rig: CameraRig = world.get_node("CameraRig")
	rig.set_zoom(22.0)
	await wait(0.3)
	await shot("s_9_island")
	WorldClock.set_time(22.0)
	await wait(0.3)
	await shot("s_10_island_night")


func test_saving() -> void:
	look_up()
	await to_boat()
	boat.interact(player)
	await sail_to(Vector3(55, 0, 5))
	var at := boat.position
	await key("quick_save")
	await open_world()
	look_up()
	check(player.boat == null and boat.position.x < 44.0, "a new game starts with the boat moored")
	await key("quick_load")
	await wait(0.2)
	check(player.boat == boat and boat.position.distance_to(at) < 0.5, "loading carries on sailing")
	await sail_to(Vector3(60, 0, 5))
	check(boat.position.x > 58.0, "and it still steers")
	# A save from before the sea.
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 3, "time": 9.0, "resources": {}, "farm": [], "indoors": null,
		"player": {"position": [1.0, 0.0, 1.0], "rotation": 0.5, "inventory": [], "slot": 0, "vitals": {}},
		"buildings": [{"uid": "a", "id": "house", "position": [33.0, 0.0, 15.0], "rotation": 0.0, "storage": []}]}))
	file.close()
	check(world.save_manager.load_game() and player.boat == null and boat.position.x < 44.0, "older saves still load, with the boat moored")
	await wait(0.3)
	check(player.is_on_floor() and player.interactor.enabled, "and you're back on land")
