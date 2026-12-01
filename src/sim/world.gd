class_name World
extends RefCounted
## Everything that makes up one game world. Grows as systems land
## (belts, fields, machines); saves will serialise this object.
##
## Time only moves through `step()`, one fixed tick at a time, so the same
## inputs always give the same result whatever the frame rate.

## Emitted after each tick.
signal ticked(tick: int)

## All content definitions: items, recipes, buildings.
var data: GameData
## Which buildings stand where.
var buildings := BuildingGrid.new()
## Moves items along belts.
var belts: BeltSystem
## Runs the testing item sources.
var sources: SourceSystem
## Runs inserters.
var inserters: InserterSystem
## Runs crafting machines.
var machines: MachineSystem
## Runs seed drills and harvesters.
var field_tools: FieldToolSystem
## Delivery contracts (early goals).
var contracts: ContractSystem
## Gathering trees, stone and clay by hand.
var gathering := GatherSystem.new()
## The generated land: height, ground type and natural soil, from a seed.
var terrain: Terrain
## Tilled farm fields and their soil.
var fields: FieldGrid
## Crops growing on the fields.
var crops: CropSystem
## The farmer's pockets: seeds to plant and what they harvest by hand.
## (Becomes the player inventory when the player character arrives in M3.)
var pockets := Inventory.new(20)
## Ticks run since the world began.
var tick := 0

var _systems: Array[SimSystem] = []


## Makes a world with `p_seed`'s land (the same seed always gives the same land).
func _init(p_data: GameData = null, p_seed: int = 0) -> void:
	data = p_data if p_data else GameData.load_default()
	terrain = Terrain.new(p_seed)
	fields = FieldGrid.new(terrain)
	belts = BeltSystem.new(buildings)
	add_system(belts)
	sources = SourceSystem.new(buildings, belts, data)
	add_system(sources)
	inserters = InserterSystem.new(buildings, belts)
	add_system(inserters)
	machines = MachineSystem.new(buildings, data)
	add_system(machines)
	add_system(fields)
	crops = CropSystem.new(fields)
	add_system(crops)
	field_tools = FieldToolSystem.new(buildings, fields, crops, belts, data)
	add_system(field_tools)
	for a in data.starting_items:
		pockets.insert(a.item, a.amount)
	contracts = ContractSystem.new(data, buildings, pockets)
	add_system(contracts)
	add_system(gathering)


## True if `def` can be built at `origin`: the footprint must be free of
## buildings and fields, and on land you can build on (not water or trees).
func can_place(def: BuildingDef, origin: Vector2i, facing: int) -> bool:
	if not buildings.can_place(def, origin, facing):
		return false
	for tile in BuildingGrid.footprint_tiles(origin, def.footprint(facing if def.rotatable else Facing.NORTH)):
		if fields.has(tile) or not terrain.can_build(tile):
			return false
	return true


## Builds `def` if the space is free (see can_place). Returns it or null.
func place(def: BuildingDef, origin: Vector2i, facing: int) -> PlacedBuilding:
	if not can_place(def, origin, facing):
		return null
	return buildings.place(def, origin, facing)


## Tills `tile` into a field if no building stands there and it isn't rock.
func till(tile: Vector2i) -> bool:
	if buildings.building_at(tile) != null or not terrain.can_till(tile):
		return false
	return fields.till(tile)


## Registers a system to run every tick, after those already added.
func add_system(system: SimSystem) -> void:
	_systems.append(system)


## Advances the world by exactly one tick.
func step() -> void:
	tick += 1
	for system in _systems:
		system.tick(self)
	ticked.emit(tick)


## Game time since the world began, in seconds.
func seconds() -> float:
	return tick * SimClock.TICK_SECONDS
