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


## Footprint in tiles after rotating (east and west swap width and height).
func footprint(rotation: int) -> Vector2i:
	return Facing.rotate_size(size, rotation)
