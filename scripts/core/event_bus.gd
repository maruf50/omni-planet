extends Node
## Game-wide events, so systems and UI don't need references to each other.

@warning_ignore_start("unused_signal")
signal item_collected(item: ItemData, amount: int, at: Vector3)
signal building_placed(building: Building)
signal player_fainted
signal doorway_used(door: Doorway)
## The bed's resting place.
signal sleep_requested(bed: Transform3D)
signal storage_opened(source: Interactable, inventory: Inventory)
signal books_opened(source: Interactable)
signal notice(text: String)
