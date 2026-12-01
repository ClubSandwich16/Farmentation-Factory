class_name BuildingDef
extends Resource
## Data definition of one kind of building (what it is, how big, how it looks).
##
## One `.tres` file per building lives in `data/buildings/`. Behaviour (recipes,
## inventories, belts) is added in later milestones; for now a building is just
## a footprint on the grid.

## Stable id used in saves and code, e.g. &"chest".
@export var id: StringName
## Name shown to the player.
@export var display_name: String
## Footprint in tiles when facing north (rotation 0).
@export var size: Vector2i = Vector2i.ONE
## Whether R turns it. Chests look the same every way, so they don't rotate.
@export var rotatable: bool = true
## Main body colour for the flat vector look.
@export var color: Color = Color(0.6, 0.5, 0.4)
## Which simple drawing the view uses for its details, e.g. &"crate".
@export var look: StringName = &"box"
## Which recipe categories it can run, e.g. [&"milling"]. Empty = no crafting.
@export var crafting_categories: Array[StringName] = []
## Belt speed in tiles per second; above 0 makes this building a belt.
@export var belt_speed: float = 0.0
## For underpasses: the furthest an exit can be from its entrance, in tiles
## (5 = up to 4 tiles of tunnel in between). 0 for everything else.
@export var underground_reach: int = 0


## True if this building is a belt.
func is_belt() -> bool:
	return belt_speed > 0.0


## Storage slots (chests). 0 means it stores nothing.
@export var inventory_slots: int = 0
## A testing building that makes items from nothing and pushes them out its front.
@export var item_source: bool = false


## True if this building is an underpass (a belt that goes underground).
func is_underpass() -> bool:
	return underground_reach > 0


## Belt speed in BeltLane units per simulation tick (at least 1 for belts).
func belt_units_per_tick() -> int:
	return maxi(1, roundi(belt_speed * BeltLane.UNITS_PER_TILE / SimClock.TICK_RATE)) if is_belt() else 0


## Footprint in tiles after rotating (east and west swap width and height).
func footprint(rotation: int) -> Vector2i:
	return Facing.rotate_size(size, rotation)
