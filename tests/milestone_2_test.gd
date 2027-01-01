extends "res://tests/playthrough.gd"
## Milestone 2: needs, food, crafting, farming, night creatures, and saving them.


func get_parts() -> Dictionary:
	return {
		"needs": test_needs,
		"farming": test_farming,
		"night": test_night,
		"saving2": test_saving,
		"fireflies": test_fireflies,
		"clock": test_clock,
	}


func item(id: StringName) -> ItemData:
	return GameData.items[id]


func has(id: StringName) -> int:
	return player.inventory.count(item(id))


func test_needs() -> void:
	check(GameData.recipes.size() == 3 and GameData.crops.size() == 2, "recipes and crops are found")
	# Sprinting.
	Input.action_press("move_right")
	await wait(0.3)
	var walking := player.velocity.length()
	Input.action_press("sprint")
	await wait(0.5)
	check(player.velocity.length() > walking + 1.5 and player.vitals.stamina < 97.0, "Shift runs and uses stamina")
	player.vitals.stamina = 1.0
	await wait(0.5)
	check(player.velocity.length() < walking + 0.5, "running stops when out of breath")
	Input.action_release("sprint")
	Input.action_release("move_right")
	await wait(1.5)
	check(player.vitals.stamina > 5.0, "stamina comes back after a rest")
	# Eating.
	player.inventory.add(item(&"mushroom"), 2)
	await key("eat")
	check(has(&"mushroom") == 2, "food isn't wasted when you're full")
	player.vitals.hunger = 40.0
	await key("eat")
	check(has(&"mushroom") == 1 and player.vitals.hunger > 54.0, "E eats the selected food")
	var before := player.vitals.hunger
	await wait(1.0)
	check(player.vitals.hunger < before, "hunger goes down over time")
	# Hotbar and swapping.
	player.inventory.add(wood, 4)
	player.inventory.add(stone, 2)
	await key("slot_2")
	check(player.held_item() == wood, "number keys choose a slot")
	await key("toggle_inventory")
	var slots: Node = world.ui.get_node("%Slots")
	await click_control(slots.get_child(1))
	await click_control(slots.get_child(9))
	check(player.held_item() == null and player.inventory.slots[9].item == wood, "clicking two slots swaps them")
	await shot("m2_1_inventory")
	await key("toggle_inventory")
	# Crafting.
	await key("toggle_craft_menu")
	await shot("m2_2_crafting")
	await click_control(world.ui.get_node("%Recipes").get_child(0))
	check(has(&"hoe") == 1 and has(&"wood") == 0 and has(&"stone") == 0, "a hoe can be crafted")
	await click_control(world.ui.get_node("%Recipes").get_child(0))
	check(has(&"hoe") == 1 and last_notice.begins_with("You still need"), "crafting needs materials")
	# Tired.
	await key("toggle_craft_menu")
	var tree: ResourceNode = world.get_node("Resources/Tree01")
	await teleport(tree.global_position + Vector3(1, 0, 1))
	var regen := player.vitals.stamina_regen
	player.vitals.stamina_regen = 0.0
	player.vitals.stamina = 0.0
	await point_at(tree.global_position + Vector3.UP * 0.5)
	await click()
	check(tree.hits_left == 3, "too tired to chop")
	player.vitals.stamina_regen = regen
	# Fainting.
	player.hurt(500.0, player.global_position + Vector3.RIGHT)
	await wait(0.2)
	check(player.position.distance_to(player.home) < 1.0 and player.vitals.health >= 50.0, "fainting brings you back to camp")
	check(has(&"hoe") == 1, "nothing is lost")


func test_farming() -> void:
	var farm: Farm = world.get_node("Farm")
	# Seeds come from wild plants, which grow back.
	var wild: ResourceNode = world.get_node("Resources/WildCarrot01")
	await teleport(wild.global_position + Vector3(1, 0, 1))
	await point_at(wild.global_position + Vector3.UP * 0.2)
	await shot("m2_3_wild_carrot")
	await click()
	check(has(&"carrot") == 1 and has(&"carrot_seeds") == 2, "a wild carrot gives food and seeds")
	WorldClock.advance(47.0)
	check(wild.hits_left == 0, "it takes two days to grow back")
	WorldClock.advance(1.5)
	await wait(0.1)
	check(wild.hits_left == 1, "then it grows back")
	WorldClock.set_time(10.0)

	# Till.
	player.inventory.add(item(&"wheat_seeds"), 1)
	player.inventory.add(item(&"hoe"), 1)
	await teleport(Vector3(0.5, 0, 1.5))
	await key("slot_4")
	check(player.held_item() == item(&"hoe"), "the hoe is in hand")
	await point_at(Vector3(5.0, 0, 2.0))
	check(farm.problem.begins_with("Too far"), "can't till from far away")
	for x: float in [-0.5, 0.5, 1.5]:
		await point_at(Vector3(x, 0, 3.5))
		if x == 0.5:
			await shot("m2_4_tilling")
		await click()
		await wait(0.6)
	check(farm.plots().size() == 3, "the hoe tills soil (%d)" % farm.plots().size())

	# Plant.
	await key("slot_2")
	for x: float in [-0.5, 0.5]:
		await point_at(Vector3(x, 0.1, 3.5))
		await click()
		await wait(0.6)
	await key("slot_3")
	await point_at(Vector3(1.5, 0.1, 3.5))
	await click()
	await wait(0.5)
	check(has(&"carrot_seeds") == 0 and has(&"wheat_seeds") == 0, "planting uses seeds")
	WorldClock.advance(8.0)
	WorldClock.set_time(WorldClock.hours)
	await wait(0.2)
	await shot("m2_5_growing")
	await point_at(Vector3(0.5, 0.1, 3.5))
	await click()
	await wait(0.5)
	check(has(&"carrot") == 1, "unripe crops can't be harvested")

	# Crops block buildings; empty soil doesn't.
	player.inventory.add(wood, 10)
	player.inventory.add(stone, 6)
	placer.start(GameData.buildings[&"house"])
	await point_at(Vector3(0.5, 0, 5.0))
	check(placer.problem == "Crops are growing here.", "can't build over crops (%s)" % placer.problem)
	placer.cancel()

	# Harvest.
	WorldClock.advance(13.0)
	await wait(0.2)
	await shot("m2_6_ripe")
	WorldClock.set_time(34.0)
	for x: float in [-0.5, 0.5, 1.5]:
		await point_at(Vector3(x, 0.1, 3.5))
		await click()
		await wait(0.6)
	check(has(&"carrot") >= 5 and has(&"carrot_seeds") == 2, "ripe carrots give food and seeds back (%d)" % has(&"carrot"))
	check(has(&"wheat") >= 3 and has(&"wheat_seeds") == 1, "ripe wheat can be harvested (%d)" % has(&"wheat"))
	check(GameData.recipes[&"bread"].craft(player.inventory) == "" and has(&"bread") == 1, "wheat becomes bread")
	placer.start(GameData.buildings[&"house"])
	await teleport(Vector3(0.5, 0, 0))
	await point_at(Vector3(0.5, 0, 4.2))
	check(placer.problem == "", "can build over empty soil (%s)" % placer.problem)
	await click()
	check(buildings().size() == 1 and farm.plots().is_empty(), "the house replaces the soil")


func test_night() -> void:
	var night: NightCreatures = world.get_node("NightCreatures")
	check(night.get_child_count() == 0, "no slimes by day")
	WorldClock.set_time(18.9)
	await wait(0.3)
	await shot("m2_7_sunset")
	WorldClock.set_time(21.5)
	night._wait = 0.0
	await wait(0.5)
	check(night.get_child_count() == 1, "slimes come out at night")
	night.enabled = false
	night.clear()
	await wait(0.1)
	var slime := night.spawn(Vector3(3.5, 0.1, 0))
	await wait(0.5)
	await shot("m2_8_night_slime")
	var health := player.vitals.health
	await wait(3.0)
	check(player.vitals.health < health - 5.0, "a slime chases and hurts you")
	check(player.vitals.health > health - 45.0, "but not too much")
	for i in 8:
		if not is_instance_valid(slime) or slime.health <= 0.0:
			break
		await point_at(slime.global_position + Vector3.UP * 0.4)
		if i == 1:
			await shot("m2_9_fighting")
		if slime.global_position.distance_to(player.global_position) < 2.0:
			await click()
		await wait(0.45)
	await wait(0.4)
	check(not is_instance_valid(slime) and has(&"slime_gel") == 1, "slimes can be beaten for gel")
	night.spawn(Vector3(8, 0.1, 0))
	WorldClock.set_time(30.5)
	await wait(0.7)
	check(night.get_child_count() == 0, "slimes leave at dawn")
	player.inventory.add(item(&"slime_gel"), 1)
	player.inventory.add(item(&"mushroom"), 1)
	check(GameData.recipes[&"salve"].craft(player.inventory) == "", "gel becomes a salve")
	player.vitals.health = 30.0
	await key("eat")
	check(player.vitals.health > 70.0, "a salve heals")


## How many pixels away from the interface are brighter because of the fireflies.
## Swaying plants add a few of their own.
func glowing_pixels() -> int:
	get_tree().paused = true
	process_mode = PROCESS_MODE_ALWAYS
	world.process_mode = PROCESS_MODE_PAUSABLE
	var lit := await picture()
	set_fireflies(false)
	var unlit := await picture()
	set_fireflies(true)
	get_tree().paused = false
	var found := 0
	for y in range(lit.get_height() / 6, lit.get_height() * 3 / 4, 2):
		for x in range(lit.get_width() / 4, lit.get_width(), 2):
			if lit.get_pixel(x, y).get_luminance() > unlit.get_pixel(x, y).get_luminance() + 0.15:
				found += 1
	return found


func picture() -> Image:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func set_fireflies(shown: bool) -> void:
	for meadow in get_tree().get_nodes_in_group(&"meadows"):
		meadow.get_node("Fireflies").visible = shown


func test_fireflies() -> void:
	world.get_node("NightCreatures").enabled = false
	await teleport(Vector3(0.5, 0, 3.5))
	WorldClock.set_time(12.0)
	await wait(0.3)
	var by_day := await glowing_pixels()
	WorldClock.set_time(22.0)
	await wait(0.3)
	var at_night := await glowing_pixels()
	check(at_night > 200 and at_night > by_day * 5, "fireflies glow at night (%d, by day %d)" % [at_night, by_day])
	await shot("f_1_night")
	await wait(1.5)
	await shot("f_2_night")
	await key("toggle_view")
	world.get_node("FirstPerson").face(PI)
	await wait(0.3)
	await shot("f_3_first_person")
	await key("toggle_view")
	WorldClock.set_time(32.0)
	await wait(0.3)
	var in_morning := await glowing_pixels()
	check(at_night > in_morning * 5, "they're gone in the morning (%d)" % in_morning)
	await shot("f_4_morning")


func test_clock() -> void:
	world.get_node("NightCreatures").enabled = false
	var plot: SoilPlot = world.get_node("Farm").add_plot(Vector2i(2, 2))
	plot.plant(GameData.crops[&"carrot"], WorldClock.hours)
	var hunger := player.vitals.hunger
	var panel: Control = world.ui.get_node("%ClockPanel")
	await click_control(panel)
	await wait(0.1)
	await click()
	await wait(1.2)
	check(WorldClock.day() == 1 and absf(WorldClock.hour_of_day() - 21.0) < 0.3, "clicking the clock skips to night (%s)" % WorldClock.text())
	check(plot.growth() > 0.85, "crops grow meanwhile")
	await shot("k_night")
	await click()
	await wait(1.2)
	check(WorldClock.day() == 2 and absf(WorldClock.hour_of_day() - 8.0) < 0.3, "clicking again skips to morning (%s)" % WorldClock.text())
	check(player.vitals.hunger > hunger - 2.0, "skipping doesn't make you hungry")


func test_saving() -> void:
	var farm: Farm = world.get_node("Farm")
	farm.add_plot(Vector2i(2, 2)).plant(GameData.crops[&"wheat"], WorldClock.hours)
	farm.add_plot(Vector2i(3, 2))
	player.inventory.add(item(&"carrot"), 7)
	player.selected_slot = 5
	WorldClock.set_time(19.0)
	player.vitals.hunger = 62.0
	player.vitals.health = 50.0
	await key("quick_save")
	await open_world()
	check(WorldClock.hours < 9.0 and farm_plots().is_empty(), "a new game starts on the first morning")
	await key("quick_load")
	check(last_notice == "Game loaded.", "the save loads")
	check(absf(WorldClock.hours - 19.0) < 0.2, "the time is restored")
	check(absf(player.vitals.hunger - 62.0) < 1.0 and absf(player.vitals.health - 50.0) < 2.0, "health and hunger are restored")
	check(player.selected_slot == 5 and has(&"carrot") == 7, "the hotbar is restored")
	check(farm_plots().size() == 2, "the field is restored")
	var planted := farm_plots().filter(func(plot: SoilPlot) -> bool: return plot.crop != null)
	check(planted.size() == 1 and planted[0].crop.id == &"wheat" and absf(planted[0].growth() - 0.55) < 0.05, "crops keep their growth")

	# A save from Milestone 1.
	write_save({
		"version": 1,
		"player": {"position": [1.0, 0.0, 1.0], "rotation": 0.5, "inventory": [{"item": "wood", "amount": 9}]},
		"resources": {"tree_01": 0, "rock_01": 2},
		"buildings": [{"uid": "a", "id": "house", "position": [3.5, 0.0, 4.5], "rotation": 0.0}],
	})
	await key("quick_load")
	check(last_notice == "Game loaded." and has(&"wood") == 9 and buildings().size() == 1, "older saves still load")
	check(world.get_node("Resources/Tree01").hits_left == 0 and world.get_node("Resources/Rock01").hits_left == 2
			and farm_plots().is_empty() and player.vitals.health == 100.0, "older saves get sensible values")
	write_save({"version": 2, "time": 9.0, "player": {"position": [0, 0]}, "resources": {}, "buildings": [], "farm": []})
	await key("quick_load")
	check(last_notice == "This save can't be read." and has(&"wood") == 9, "a damaged save changes nothing")


func farm_plots() -> Array[SoilPlot]:
	return world.get_node("Farm").plots()


func write_save(data: Dictionary) -> void:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))


func click_control(control: Control) -> void:
	await move_mouse(control.get_global_rect().get_center())
	await click()
