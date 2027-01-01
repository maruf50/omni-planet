# Omni Planet

A cosy isometric sandbox, built with Godot 4.7. The full design is in
[docs/isometric_sandbox_game_design.md](docs/isometric_sandbox_game_design.md).

**Status:** Milestone 2, survival and farming.

## Controls

| Input | Action |
|---|---|
| WASD, Shift | Move, run |
| Left click (hold) | Gather, pick, till, plant, harvest, attack, or place a building |
| 1 to 8 | Choose an item from the bar |
| E | Eat or use the chosen item |
| C | Crafting |
| Mouse wheel | Zoom, or rotate while placing |
| B / I | Build menu / inventory |
| M | Move the building under the mouse |
| R, Ctrl | Rotate by 45° / snap while placing |
| Right click (hold) | Use the nearest thing, wherever the mouse is |
| V | First person on or off |
| Right click or Esc | Cancel placing, close menus |
| Click the clock | Skip to night, or to morning |
| F5 / F9 | Save / load |

## Look and camera

- **Pixel size, blur and sharp area:** open `scenes/world/world.tscn`, select `PixelView` and change
  `rows`, `blur` and `focus`.
- **Outlines:** `outline` on `PixelView` is how dark they are (0 is off). Colour and softness are in `materials/outline.tres`.
- **Character movement:** `sway` (rocking while walking) and `squash` (on hits) are on the root of `assets/characters/player_model.tscn`.
- **First person:** `FirstPerson` has eye height and mouse sensitivity.
- **Camera angle:** move or rotate `CameraRig/Camera3D`.
- **Fireflies:** `amount` and heights are on `Fireflies` in `scenes/world/meadow.tscn`; colour and glow size are in `materials/firefly.tres`.
- **Flower meadows:** copy any meadow under `World/Meadows`, then change its radius, flowers or seed.

## Folders

| Folder | Contents |
|---|---|
| `assets/` | How things look: models and the UI theme |
| `data/` | Item and building definitions |
| `scenes/` | Gameplay objects, the world and the UI |
| `scripts/` | Code, grouped by system |
| `materials/`, `shaders/` | The shared colours and flat two-tone look |
| `tests/` | Automated playthrough |
| `docs/` | Design brief and visual reference (not imported by Godot) |

## Replacing placeholder models

Each object's look is its own scene in `assets/`, separate from how it behaves.

1. Import your model into the matching folder, such as `assets/environment/`.
2. Open the placeholder, such as `tree_model.tscn`, and replace its parts with your model.
   Keep the base at ground level (y = 0) and the front facing -Z. Buildings face +Z.
3. Put a material that uses `shaders/toon.gdshader` in **Geometry > Material Override**.
   This gives the shared look and lets the object turn see-through when it hides the player.
4. If the size changed, adjust the collision shapes in the gameplay scene, such as
   `scenes/resources/tree.tscn`.

The character's parts are animated by `scripts/player/player_visual.gd`. A rigged model needs its
own version of that script with the same `walk()`, `swing()` and `is_swinging()` functions.

## How survival works

- **Hunger** falls slowly. Below a quarter, health stops recovering and stamina returns at half speed.
  It never kills you.
- **Stamina** is used by running, tools and fighting.
- **Fainting** takes you back to camp at half health. You keep everything.
- **Farming:** pick wild carrots and wheat for seeds, craft a hoe, till, plant, wait, harvest.
- **Slimes** come out from 20:00 to 06:00. Turn off `enabled` on `World/NightCreatures` for a peaceful world.
- **Day length** is `day_length` in `scripts/core/world_clock.gd`, in real minutes.

## Inside houses

- Walk into the front door, or right click near it. The room is `scenes/interiors/house_interior.tscn`,
  a scene of its own that is loaded when you go in. Time and crops carry on outside.
- **Bed:** sleeps until 07:00, with full health and stamina. **Chair:** sit; walk or click to stand up.
- **Bookshelf:** reads the books in `data/books/`. **Chest:** 24 slots, separate for each house.
- Near walls and the ceiling are in the `cutaway` group: hidden from above, shown in first person.

## The sea and the island

- The coast is along the **east** side: walk right from the start. Sand can't be farmed.
- **Boat:** click it from the beach to set sail, steer with WASD, and click near land to step ashore.
  If you faint, it goes back to its mooring. Speed and turning are on `World/Boat`.
- **Island:** coconut palms (food, regrow after two days), a small forest, and crabs that run from you.
- Coast, sea level and the island's place and size are on `World/Terrain`, under **Sea**. Things standing on
  the island are placed by hand, so move them if you move it. Water colours are in `materials/water.tres`.

## Adding content

- **Book:** add a `BookData` resource to `data/books/`.
- **Furniture:** open the interior scene and copy a piece. Its look is in `assets/furniture/`.
- **Interior for a new building:** make a scene like `house_interior.tscn`, choose it as `interior` in the
  building's data, and give the building a `Door` like the one in `scenes/buildings/house.tscn`.
- **Item:** add an `ItemData` resource to `data/items/`.
- **Crop:** add a seed item, a harvest item and growth models, then a `CropData` resource in `data/crops/`.
- **Recipe:** add a `RecipeData` resource to `data/recipes/`.
- **Building:** make a scene like `scenes/buildings/house.tscn`, then add a `BuildingData`
  resource to `data/buildings/`. It appears in the build menu automatically.
- **Tree, rock or mushroom:** place the scene under `World/Resources` and give it a unique `save_id`.
- **Hills:** edit the `hills` list on `World/Terrain`.

Don't rename IDs once saves exist, because saves refer to them.

## Tests

```
godot --path . res://tests/milestone_1_test.tscn
godot --path . res://tests/milestone_2_test.tscn
godot --path . res://tests/controls_test.tscn
godot --path . res://tests/home_test.tscn
godot --path . res://tests/sea_test.tscn
```
