# Isometric Sandbox Civilization RPG

## Game Design Document and AI Development Brief

**Document purpose:** A shared design reference for planning and
implementing the game with an AI coding assistant such as Claude.

**Working title:** Untitled --- A Living World\
**Genre:** Isometric 3D sandbox, survival RPG, farming, crafting, city
building and economy simulation\
**Engine direction:** Godot 4.x\
**World structure:** One persistent, handcrafted open world\
**Player control:** Direct character control with mouse-based
interaction and management interfaces\
**Building placement:** Free placement on valid terrain, with optional
snapping/alignment aids\
**Visual direction:** Cute, soft, pastel low-poly 3D style based on the
supplied reference image

------------------------------------------------------------------------

# 1. High-level vision

The player begins as a lone survivor in a quiet wilderness. They gather
resources, hunt, farm, craft tools and build a shelter. Over time, they
can attract inhabitants, establish production buildings, trade goods,
develop infrastructure, explore distant biomes and grow a small
settlement into a thriving town.

The game is a **sandbox**, not a linear campaign. There should be no
mandatory sequence of quests that dictates how the player must develop.
Progression comes from player goals, discoveries, skills, available
resources and optional technology unlocks.

The central fantasy is:

> Start with almost nothing, shape the land, build an economy, explore a
> living world and create a civilization in your own way.

## Design pillars

1.  **Player freedom:** The player chooses what to build, where to
    settle and which activities to pursue.
2.  **A living world:** Crops grow, NPCs work, merchants trade, seasons
    change and the settlement evolves.
3.  **Interconnected systems:** Gathering supports crafting; crafting
    supports construction; farming supports food and trade; exploration
    provides rare materials.
4.  **Two complementary play styles:** Directly control the character in
    the world, then use management interfaces to organize the
    settlement.
5.  **Approachable visual design:** Friendly, readable, stylized
    low-poly art rather than gritty realism.

## What the game is not

-   Not a strict survival game that constantly punishes the player.
-   Not a purely top-down menu-based city simulator.
-   Not a linear story-driven RPG.
-   Not a realistic construction or vehicle physics simulator.
-   Not multiplayer in the initial scope.

------------------------------------------------------------------------

# 2. Visual direction and art bible

## Reference image

Use the supplied image `visual_style_reference.webp` as the primary
visual reference. Keep it beside this Markdown file when giving the
brief to Claude so the image can be inspected.

The reference shows a small character in a bright forest clearing,
surrounded by chunky trees, rocks, stumps, flowers and simple
vegetation.

## Style characteristics to preserve

-   **Low-poly geometry:** Simple meshes with deliberately limited
    geometric detail.
-   **Soft, rounded silhouettes:** Trees, bushes, rocks and characters
    should have friendly, simplified shapes.
-   **Pastel and natural palette:** Light grass green, muted forest
    green, warm brown trunks, soft grey rocks and restrained flower
    accents.
-   **Matte materials:** Avoid metallic shine, realistic surface noise
    and photorealistic textures.
-   **Simple shading:** Broad, clean colour regions with soft, readable
    shadows.
-   **Cute character proportions:** Slightly oversized head, compact
    body, simple face and readable silhouette.
-   **Whimsical environment:** Small flowers, mushrooms, bushes, stumps
    and scattered natural details.
-   **Low visual clutter:** Important interactive objects must remain
    easy to identify.
-   **Consistent asset language:** Buildings, tools, animals, monsters
    and UI illustrations should look as though they belong to the same
    game.

## Camera and composition

-   Use a 3D elevated isometric-style camera.
-   Prefer an orthographic camera for a consistent city-builder look.
-   Allow zoom in and out.
-   Camera rotation can be added later, preferably in 90-degree
    increments.
-   Keep the player and nearby interactable objects visible.
-   Use soft shadows to communicate height and ground contact.
-   Avoid extreme camera angles that hide the character or make building
    placement hard to judge.

## Colour and lighting guidance

Use a cheerful, natural palette. The world should feel welcoming in
daylight. Nighttime can be darker, but should remain readable rather
than becoming visually oppressive.

Suggested palette direction (guidance, not mandatory exact values):

-   Grass: light yellow-green and soft sage.
-   Tree foliage: several muted greens.
-   Tree trunks: warm reddish or earthy brown.
-   Rocks: muted grey with simple facet variation.
-   Buildings: warm wood, cream plaster, muted stone and restrained
    accent colours.
-   UI: warm off-white or lightly tinted panels with dark readable text.

Do not add outlines to every object unless a later visual test proves
they are needed. Prefer shape, colour and lighting for readability.

## Asset production rules

-   Build reusable modular assets in Blender.
-   Keep pivots/origins sensible for placement and rotation.
-   Use simple collision shapes rather than detailed mesh collision
    wherever possible.
-   Use shared materials and texture atlases where practical.
-   Keep scale consistent across trees, characters, buildings, props and
    resources.
-   Make resource nodes visually distinguishable: a harvestable tree
    should read differently from decorative foliage.
-   Use simple LOD or visibility-distance strategies for large
    quantities of environmental props.

------------------------------------------------------------------------

# 3. Core gameplay loop

The game should support several loops that feed into one another.

## Early loop

1.  Explore the starting area.
2.  Gather wood, stone, berries and other basic resources.
3.  Hunt small animals or fish for food.
4.  Craft basic tools.
5.  Build a shelter and storage.
6.  Prepare a small field and grow crops.

## Settlement loop

1.  Build houses and production buildings.
2.  Attract or invite NPC residents.
3.  Assign residents to jobs.
4.  Produce food and manufactured goods.
5.  Store, consume or sell production.
6.  Earn money and reinvest it into the settlement.

## Exploration and combat loop

1.  Travel away from the settlement.
2.  Discover new resources, landmarks and dangerous locations.
3.  Fight creatures or avoid them.
4.  Collect rare materials and rewards.
5.  Return to craft equipment, unlock recipes or sell valuable finds.

## Long-term loop

Develop a settlement that can support itself, then expand its
capabilities through better infrastructure, specialized production,
trade routes and exploration.

These loops must remain optional and flexible. A player who prefers
farming and decorating should not be forced to fight bosses to enjoy the
game.

------------------------------------------------------------------------

# 4. World structure

## One persistent handcrafted world

The world is a single connected environment. It should not be divided
into separate levels for each biome. Use a handcrafted layout with
deliberately placed landmarks, paths, rivers, resource areas and points
of interest.

Procedural placement may be used for small details such as grass,
flowers, rocks or resource variants, but the overall geography and
important locations should be authored by the developer.

## Suggested regions

### Greenlands --- starting region

-   Gentle hills, grassland, forest and rivers.
-   Fertile land and accessible basic resources.
-   Low-threat wildlife and beginner creatures.
-   Suitable for the first settlement.

### Highlands

-   Rocky slopes, caves and mineral deposits.
-   Iron, copper, coal and stone.
-   More dangerous creatures.
-   Opportunities for mining and industrial expansion.

### Drylands

-   Sandy ground, sparse vegetation and oasis areas.
-   Sand, special minerals and desert plants.
-   Heat or water-management challenges may be introduced later.

### Swamplands

-   Wet ground, shallow water and dense vegetation.
-   Herbs, medicinal plants and alchemy ingredients.
-   Poisonous creatures and rare monster materials.

### Frostlands

-   Snow, frozen lakes and pine forests.
-   Fur, ice-related materials and rare timber.
-   Cold-weather equipment may be useful.

These regions are long-term content targets. The first prototype only
needs a small section of the Greenlands.

## Exploration and map discovery

-   Start with the nearby area visible.
-   Reveal the map as the player explores.
-   Allow players to place map markers.
-   Add landmarks such as caves, ruins, lakes, mines and abandoned
    structures.
-   Keep discovered locations persistent in the save.
-   Avoid making every region inaccessible behind a level gate.
    Geography, equipment and danger can provide softer progression.

------------------------------------------------------------------------

# 5. Player character

## Controls

Initial control direction:

-   WASD: move the character relative to the camera.
-   Mouse: point at objects and interact with them.
-   Left mouse button: primary interaction or selected action.
-   Keyboard shortcuts: inventory, construction, map and management
    screens.
-   Optional controller support can be added later.

Movement should feel responsive and comfortable. Character movement must
account for the isometric camera so that pressing up moves toward the
top of the screen rather than an unexpected world axis.

## Player needs

Keep survival mechanics lightweight and adjustable.

-   Health: reduced by attacks and hazards.
-   Stamina: used for demanding actions such as sprinting, heavy attacks
    and some gathering actions.
-   Hunger: can encourage food production, but should not become a
    constant chore.
-   Inventory capacity: creates meaningful decisions about what to
    carry.

Do not add thirst, temperature, disease and many other survival meters
to the first prototype.

## Skills

Use separate skills rather than making every action depend only on a
global character level.

-   Gathering: improves harvesting and resource collection.
-   Farming: improves crop yield and farming efficiency.
-   Crafting: unlocks recipes and improves crafting efficiency.
-   Combat: improves weapon handling and combat abilities.
-   Exploration: improves discovery and resource awareness.

Skills should increase through use or through clearly defined experience
rewards. Avoid excessive grinding.

## Equipment

-   Tools: axe, pickaxe, hoe, fishing rod and other gathering tools.
-   Weapons: sword, club, bow and later specialised weapons.
-   Armour: basic protection and region-specific equipment.
-   Accessories: optional bonuses such as carrying capacity or gathering
    efficiency.

------------------------------------------------------------------------

# 6. Gathering and resource nodes

The world contains interactive resource nodes.

## Basic resources

-   Trees: wood and, in some cases, seeds or fruit.
-   Rocks: stone.
-   Ore deposits: metal ores.
-   Bushes: berries, fibre or herbs.
-   Animals: meat, hide, fur and other drops.
-   Water: fish and a source for irrigation.
-   Ground deposits: clay, sand and other materials.

## Interaction rules

-   Resources should have clear visual states.
-   Harvesting should require an appropriate tool when relevant.
-   Some nodes can be depleted and later regenerate.
-   Decorative scenery must not accidentally behave like a resource
    node.
-   Use readable feedback for successful gathering.
-   Resource respawn should be controlled and saved where necessary.

------------------------------------------------------------------------

# 7. Farming and animals

Farming is a major economic and creative activity.

## Farming process

1.  Select a suitable patch of land.
2.  Prepare soil using a hoe or farming tool.
3.  Select and plant seeds.
4.  Water crops when required.
5.  Wait for growth.
6.  Harvest the crop.
7.  Store, consume, process or sell the result.

## Crop data

Each crop should be data-driven and define:

-   Display name and icon.
-   Seed item.
-   Harvest item.
-   Growth duration.
-   Growth stages.
-   Season compatibility.
-   Water requirement.
-   Yield range.
-   Selling value.
-   Optional processing recipes.

Example crops:

  Crop      Main purpose
  --------- ----------------------
  Wheat     Flour and bread
  Carrot    Food
  Potato    Food
  Corn      Food and animal feed
  Cotton    Cloth production
  Herbs     Medicine and potions
  Pumpkin   Food and trade

The values and growth times should be balanced during playtesting rather
than treated as final design numbers.

## Seasons and weather

A later system can add spring, summer, autumn and winter. Seasons can
influence crop suitability and appearance.

Weather can include sunshine, rain, storms, snow and fog. Rain may water
outdoor crops. Weather should add atmosphere and planning choices
without repeatedly ruining the player's progress.

## Animal husbandry

Potential animals:

-   Chickens: eggs.
-   Cows: milk.
-   Sheep: wool.
-   Pigs: meat.
-   Goats: milk.
-   Horses: transportation.

Animals need appropriate shelter and food. Begin with one or two animal
types rather than implementing all of them immediately.

------------------------------------------------------------------------

# 8. Building and construction

## Placement philosophy

The chosen direction is **free placement** on valid terrain. The player
should not be forced to build on a rigid tile grid.

The placement system should support:

-   Preview/ghost model.
-   Rotation.
-   Valid and invalid placement feedback.
-   Terrain slope checks.
-   Collision and overlap checks.
-   Resource cost display.
-   Confirm and cancel.
-   Optional snapping/alignment assistance.
-   Building removal or relocation, with clear rules.

Buildings should align naturally with the ground. The system must
prevent placement inside trees, rocks, water or other blocked objects
unless the building type explicitly allows it.

## Building categories

### Residential

-   Small hut.
-   Cottage.
-   House.
-   Larger residence.
-   Inn.

### Agriculture

-   Farm plot.
-   Barn.
-   Animal shelter.
-   Windmill.
-   Storage silo.

### Industry

-   Sawmill.
-   Furnace.
-   Blacksmith.
-   Bakery.
-   Textile workshop.

### Commercial

-   Marketplace.
-   Shop.
-   Trading post.
-   Warehouse.

### Infrastructure

-   Roads and paths.
-   Bridges.
-   Wells.
-   Ponds.
-   Irrigation channels.
-   Lamps and decorations.

### Defence

-   Watchtower.
-   Barracks.
-   Wall.
-   Gate.
-   Traps.

## Construction workflow

1.  Open the build menu.
2.  Choose a building.
3.  Show a placement preview.
4.  Rotate and position it.
5.  Validate terrain and collisions.
6.  Show required resources.
7.  Confirm placement.
8.  Deduct materials or create a construction site.
9.  Complete construction instantly in the prototype; add construction
    time and workers later.

Do not implement a complicated construction-worker simulation before
basic placement works.

## Building upgrades

Buildings may later have levels that improve capacity, output,
appearance or efficiency. Upgrades should require materials and should
visibly change the building where practical.

------------------------------------------------------------------------

# 9. Inventory, storage and items

Use a consistent item model across player inventory, containers,
buildings, NPCs and trading.

## Item categories

-   Raw materials.
-   Food.
-   Seeds and crops.
-   Tools.
-   Weapons and armour.
-   Crafted goods.
-   Monster drops.
-   Quest or discovery items.

Each item should define:

-   Unique ID.
-   Display name.
-   Description.
-   Icon.
-   Category.
-   Stack limit.
-   Optional weight.
-   Optional base value.
-   Optional equipment or crafting properties.

## Storage

-   Player inventory.
-   Small storage chest.
-   Barn or farm storage.
-   General warehouse.
-   Specialised storage where useful.

The player should be able to transfer stacks between inventories.
Storage capacity should be visible and easy to understand.

------------------------------------------------------------------------

# 10. Crafting and production chains

Crafting turns gathered resources into useful goods.

  Building/station   Input                         Output
  ------------------ ----------------------------- -------------------
  Sawmill            Wood                          Planks
  Furnace            Ore and fuel                  Metal ingots
  Windmill           Wheat                         Flour
  Bakery             Flour and ingredients         Bread
  Loom               Wool or cotton                Cloth
  Blacksmith         Metal and wood                Tools and weapons
  Alchemy table      Herbs and monster materials   Potions

Recipes should be data-driven. Do not write separate hardcoded logic for
every recipe.

Buildings should have input storage, output storage and production
settings. Later, NPC workers can operate them automatically.

------------------------------------------------------------------------

# 11. Economy and trading

The economy should connect player activity to settlement development.

## Currency

Use a simple currency such as gold coins.

The player can earn money by: - Selling crops. - Selling crafted
goods. - Trading raw resources. - Selling animal products. - Selling
rare monster drops. - Completing optional requests.

Money can be spent on: - Seeds. - Tools and equipment. - Building
materials. - Land or property. - Merchant goods. - Services and
upgrades.

## Trading systems

### Local marketplace

The player's settlement offers goods for sale. Residents or visiting
buyers can purchase them.

### Visiting merchants

Merchants arrive with selected goods and offers. They can provide
resources that are difficult to obtain locally.

### Dynamic prices

Prices may respond to supply and demand, but start with a simple stable
pricing model. Add dynamic prices only after the basic trade loop is
reliable.

## Financial separation

Keep personal funds and settlement funds conceptually separate. This
allows the player to manage personal equipment and the town's operating
budget without confusion.

------------------------------------------------------------------------

# 12. NPCs and settlement management

NPCs should make the settlement feel alive and reduce repetitive player
work.

## Initial NPC roles

-   Farmer.
-   Hunter.
-   Miner.
-   Builder.
-   Blacksmith.
-   Merchant.
-   Guard.
-   Fisher.

## NPC behaviour

NPCs may eventually: - Live in houses. - Have a job. - Travel to a
workplace. - Perform a work routine. - Consume food. - Earn wages. - Use
paths and roads. - React to danger. - Contribute to settlement
production.

## Worker assignment

A building management panel should allow the player to: - Assign or
remove workers. - Choose production settings. - Set resource
priorities. - Choose storage destinations. - View output and operating
status.

## Population needs

Keep the first simulation simple. Potential needs include food, housing,
safety, employment and recreation.

Settlement happiness can influence productivity, migration and
population growth. Begin with a small number of aggregated settlement
values rather than complex individual psychology.

## Performance rule

Do not run expensive AI logic for every NPC at all times. Use
distance-based behaviour and simplified simulation for NPCs away from
the player.

------------------------------------------------------------------------

# 13. Combat and monsters

Combat is an optional but rewarding part of the sandbox.

## Combat style

Use real-time action combat with: - Basic attacks. - Heavy attacks. -
Dodging. - Blocking. - Weapon-specific abilities. - Potions and
consumables. - Armour and equipment.

## Creature examples

  Creature         Region       Potential drops
  ---------------- ------------ --------------------------
  Slime            Greenlands   Gel and experience
  Wolf             Greenlands   Meat and fur
  Goblin           Highlands    Coins and equipment
  Giant spider     Swamplands   Silk and poison material
  Troll            Highlands    Hide and rare material
  Frost creature   Frostlands   Frost material

Monster drops should connect to crafting and the economy.

## Settlement threats

Optional raids can introduce defence gameplay. Players can build walls,
gates, watchtowers and guard posts.

Provide sandbox settings for peaceful play, normal threats or more
dangerous worlds. Do not force combat on players who mainly enjoy
building.

------------------------------------------------------------------------

# 14. Transportation and logistics

Transportation is a later-stage system.

Potential vehicles: - Handcart. - Horse. - Horse-drawn wagon. - Boat. -
Larger trade wagon.

Potential uses: - Faster travel. - Carrying larger quantities. - Moving
resources between settlements or buildings. - Establishing trade
routes. - Accessing water routes.

A later logistics system can let the player define routes such as:

`Mine -> Warehouse -> Blacksmith`

Route efficiency can depend on distance, road quality, vehicle capacity
and available workers.

Do not begin with advanced vehicle physics. Simple movement and
capacity-based transport are sufficient.

------------------------------------------------------------------------

# 15. Time, world simulation and persistence

## World clock

A day/night cycle should affect lighting, ambience and NPC schedules.
Some creatures may be more active at night.

## World simulation

The game may need to update: - Crop growth. - Animal production. -
Building production. - NPC schedules. - Resource regeneration. -
Merchant availability. - Weather and seasons.

Use a central time system so these features remain consistent.

## Save system

A save must eventually preserve: - Player position and status. -
Inventory and equipment. - Built structures and their transforms. -
Storage contents. - Crop type and growth state. - Animal state. - NPC
assignments. - Settlement resources and finances. - Discovered map
locations. - World time and settings.

Do not save every frame. Save at appropriate intervals and when the
player requests it. Use versioned save data so future updates can
migrate older saves.

------------------------------------------------------------------------

# 16. User interface

The game has two connected UI layers.

## Character HUD

Display: - Health. - Stamina. - Hunger. - Quick-access item slots. -
Equipped tool or weapon. - Interaction prompts. - Experience or skill
feedback. - Minimap or compact map indicator.

## Management UI

Provide screens or panels for: - Construction. - Inventory and
storage. - Farming. - Building management. - Worker assignments. -
Economy. - Trading. - Technology and skills. - World map.

Management panels should be readable and should not obscure more of the
world than necessary. The world should remain visible behind the
interface where practical.

## UX principles

-   Use clear icons and labels.
-   Show why an action is unavailable.
-   Show resource costs before confirmation.
-   Give immediate feedback for gathering and construction.
-   Keep important information visible without filling the screen with
    permanent panels.
-   Use consistent UI styling that matches the soft, friendly art
    direction.

------------------------------------------------------------------------

# 17. Godot 4 implementation direction

Build the project as small, testable systems. Avoid creating one
enormous player or world script.

## Suggested scene structure

This is a starting proposal, not a requirement to create every scene
immediately.

``` text
res://
  assets/
    characters/
    environment/
    buildings/
    items/
    creatures/
    ui/
    audio/
  data/
    items/
    crops/
    recipes/
    buildings/
    creatures/
  scenes/
    world/
      World.tscn
      Terrain.tscn
    player/
      Player.tscn
    resources/
      ResourceNode.tscn
    buildings/
      BuildingBase.tscn
    farming/
      Crop.tscn
    npc/
      NPC.tscn
    ui/
      HUD.tscn
      InventoryUI.tscn
      BuildMenu.tscn
  scripts/
    player/
    world/
    inventory/
    building/
    farming/
    economy/
    npc/
    combat/
    save/
  materials/
  shaders/
```

## Suggested system responsibilities

  -----------------------------------------------------------------------
  System                              Responsibility
  ----------------------------------- -----------------------------------
  Player controller                   Movement, animation and player
                                      actions

  Interaction system                  Detect and interact with nearby or
                                      targeted objects

  Inventory system                    Item stacks and inventory transfers

  Resource system                     Harvestable resource nodes

  Building system                     Preview, placement, validation and
                                      construction

  Farming system                      Soil, crop growth and harvesting

  Crafting system                     Recipes and production

  Economy system                      Currency, prices and trading

  NPC system                          Jobs, navigation and schedules

  Combat system                       Damage, enemies and equipment

  World time system                   Time, seasons and weather

  Save system                         Persistent world and player state
  -----------------------------------------------------------------------

## Data-driven design

Prefer Godot Resources or another clear data-driven approach for item,
crop, building and recipe definitions.

For example, a crop definition should contain its ID, display name, seed
item, harvest item, growth duration, growth stages and environmental
requirements.

Avoid scattering item names and numeric values throughout scripts.

## Architecture principles

-   Keep gameplay systems loosely coupled.
-   Use signals for events such as item collected, crop harvested,
    building placed and trade completed.
-   Keep UI separate from gameplay logic.
-   Reuse common inventory and item definitions.
-   Use stable IDs for saved entities.
-   Keep save/load responsibilities separate from gameplay scripts.
-   Add systems only when the current milestone needs them.

------------------------------------------------------------------------

# 18. Development roadmap

## Milestone 1 --- First playable prototype

**Goal:** The player can move around a small environment, gather
resources and place a basic building.

Implement: - Small handcrafted terrain. - Isometric orthographic
camera. - WASD player movement. - Mouse interaction. - A tree and rock
resource node. - Gathering feedback. - Basic item inventory. - Free
building placement with preview and validation. - One simple house. -
Basic save/load.

**Acceptance criteria:** - Player movement feels responsive. - Camera
framing is readable. - Trees and rocks can be harvested. - Collected
resources appear in inventory. - The player can place a house on valid
terrain. - Invalid placement is clearly rejected. - A saved game
restores the player and placed building.

## Milestone 2 --- Survival and farming

Implement: - Health, stamina and hunger. - Basic food items. - One or
two crops. - Soil preparation and crop growth. - Harvesting. - Basic
crafting. - Simple animal or monster encounter. - Day/night cycle.

**Acceptance criteria:** The player can gather food, grow a crop and use
resources to craft a basic item.

## Milestone 3 --- Settlement and economy

Implement: - More buildings. - Storage containers. - Production
recipes. - Basic marketplace. - Buy and sell flow. - A simple NPC. -
Worker assignment prototype.

**Acceptance criteria:** The player can produce a good, store it and
sell it.

## Milestone 4 --- Living settlement

Implement: - More NPC roles. - Housing and population. - Automated
farming. - Automated building production. - Settlement resource
overview. - Basic happiness and needs. - Better roads and paths.

**Acceptance criteria:** A small settlement can produce some resources
without the player manually performing every action.

## Milestone 5 --- Exploration and expansion

Implement: - Additional handcrafted regions. - More resource types. -
Dungeons and monsters. - Advanced crafting. - Transportation. - Trading
routes. - More building types.

## Milestone 6 --- Polish and content

Implement: - More animals and creatures. - Seasonal visuals. -
Weather. - Audio and environmental ambience. - UI polish. - Performance
optimisation. - Balancing and bug fixing.

------------------------------------------------------------------------

# 19. Scope control

## Must-have for the first prototype

-   Isometric camera.
-   Direct player movement.
-   Interaction.
-   Gathering.
-   Inventory.
-   Free building placement.
-   Basic terrain and props.
-   Save/load.

## Explicitly out of scope for the first prototype

-   Multiplayer.
-   Complex diplomacy.
-   Large-scale population simulation.
-   Advanced vehicle physics.
-   Full dynamic global economy.
-   Procedural world generation.
-   Large numbers of biomes.
-   Complex quest and story systems.

These are not rejected as future ideas; they are deferred until the core
game is enjoyable.

------------------------------------------------------------------------

# 20. Instructions for the AI coding assistant

Use this document as the project's design source of truth.

When helping implement the game:

1.  **Respect the established direction.** Do not turn the project into
    a linear RPG, a pure city builder or a hardcore survival game.
2.  **Use the reference image.** Preserve its friendly, pastel, rounded
    low-poly aesthetic.
3.  **Use Godot 4.x conventions.** Prefer maintainable GDScript and
    native Godot systems unless there is a clear reason otherwise.
4.  **Work incrementally.** Implement one milestone or a small feature
    at a time.
5.  **Do not build the entire game at once.** Start with Milestone 1.
6.  **Explain file placement.** For every new script or scene, state its
    exact suggested path and purpose.
7.  **Provide complete code when asked to implement a feature.** Include
    required scene setup, node hierarchy, input actions and inspector
    settings.
8.  **Avoid unnecessary dependencies and plugins.**
9.  **Keep systems modular and data-driven.**
10. **Do not silently invent major mechanics.** If a design choice
    materially affects architecture, explain the options and recommend
    one.
11. **Preserve working functionality.** Do not rewrite unrelated systems
    when implementing a small feature.
12. **Test the current milestone.** Give a short checklist of steps to
    verify the implementation in Godot.
13. **Prioritise a playable result.** A small working gameplay loop is
    more valuable than many unfinished systems.

## First task for Claude

Begin by reviewing this design document and the accompanying visual
reference image.

Then propose the exact Milestone 1 implementation plan for Godot 4:

-   Project settings.
-   Input map.
-   World scene hierarchy.
-   Player scene hierarchy.
-   Camera setup.
-   WASD movement relative to the isometric camera.
-   Mouse-based interaction.
-   One harvestable tree and one harvestable rock.
-   A basic inventory data structure.
-   Free-placement building preview and validation.
-   One placeable house.
-   Initial save/load approach.

Do not implement later milestones yet. First establish a clean, playable
foundation and explain how to test it.

------------------------------------------------------------------------

# 21. Open design questions for later

These decisions can be made after the first prototype:

-   Final game title.
-   Exact map dimensions.
-   Whether the world has a hard boundary or natural edge.
-   Whether camera rotation is included in the first release.
-   How land ownership and purchasing work.
-   Whether buildings require construction time.
-   Whether NPCs can reproduce or new residents only arrive.
-   How aggressive monster raids should be.
-   Whether the player can build multiple settlements.
-   Whether there is an endgame objective or completely open-ended play.

**Final design principle:** Build a small, beautiful, interactive world
first. Then make every new system deepen the relationship between the
player, the land and the civilization they create.
