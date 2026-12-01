class_name PlacedBuilding
extends RefCounted
## One building standing in the world.

## Unique per world; handy for saves and for telling two chests apart.
var uid: int
var def: BuildingDef
## Top-left tile of the footprint.
var origin: Vector2i
## One of the Facing constants.
var facing: int
## Storage, for buildings with inventory slots; otherwise null.
var inventory: Inventory
## Input, output and progress, for crafting machines; otherwise null.
var machine: MachineState
## A per-building choice: for an item source, the id of the item it makes.
## (Machines will use it for their recipe.)
var setting: StringName = &""
## Contract boards: item id -> how many the active contract still needs.
var wanted: Dictionary[StringName, int] = {}
## What an inserter holds in its hand, or null.
var hand: ItemDef
## Inserter phase: see InserterSystem (0 waiting to pick ... 3 swinging back).
var phase := 0
## Ticks into the current swing.
var progress := 0
## Fluid buildings: the fluid and amount this building contributed when its
## network was last rebuilt (see FluidSystem). Saved with the building.
var fluid: FluidDef
var fluid_amount := 0.0


func _init(p_uid: int, p_def: BuildingDef, p_origin: Vector2i, p_facing: int) -> void:
	uid = p_uid
	def = p_def
	origin = p_origin
	facing = p_facing
	if def.inventory_slots > 0:
		inventory = Inventory.new(def.inventory_slots)
	if not def.crafting_categories.is_empty():
		machine = MachineState.new()


## Footprint size in tiles, after rotation.
func size() -> Vector2i:
	return def.footprint(facing)


## The tile just in front of the building's facing side (for 1x1 buildings).
func front_tile() -> Vector2i:
	return origin + Facing.to_vector(facing)


## Every tile this building covers.
func tiles() -> Array[Vector2i]:
	return BuildingGrid.footprint_tiles(origin, size())
