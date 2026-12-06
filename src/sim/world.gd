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
## Pipes, tanks, pumps and sprinklers.
var fluids: FluidSystem
## Roads, truck stops and trucks.
var trucks: TruckSystem
## Rail track.
var rails: RailSystem
## Trains on the rails.
var trains: TrainSystem
## Pests, wildlife and contamination (off unless `threats.level` is set).
var threats: ThreatSystem
## Technologies, labs and what's unlocked.
var research: ResearchSystem
## Shaft power: water wheels, drive shafts, cranking.
var power: PowerSystem
## Machine outputs onto belts, and chutes.
var ports: PortSystem
## Towns that buy by truck, and their freight depots.
var towns: TownSystem
## Shipyards and the ships that carry sea contracts over the water.
var shipping: ShippingSystem
## Airstrips and the planes that fly air contracts to far towns.
var air: AirSystem
## Manure spreaders putting the animals' manure back on the fields.
var livestock: LivestockSystem
## What the farm makes and uses per minute.
var stats: ProductionStats
## Irrigation trenches.
var trenches: TrenchSystem
## The new-player tutorial.
var tutorial: TutorialSystem
## Achievement checks (unlocks are kept outside saves).
var achievements: AchievementSystem
## Gathering trees, stone and clay by hand.
var gathering := GatherSystem.new()
## The farmer: position, walking and hand crafting. Carries `pockets`.
var player: Player
## The generated land: height, ground type and natural soil, from a seed.
var terrain: Terrain
## Tilled farm fields and their soil.
var fields: FieldGrid
## Crops growing on the fields.
var crops: CropSystem
## Slots in the farmer's pockets before any upgrade.
const POCKET_SLOTS := 30
## The farmer's inventory ("pockets"): seeds, harvests, gathered resources,
## crafts. Carried by `player`. Contract upgrades add slots.
var pockets := Inventory.new(POCKET_SLOTS)
## Money and research points.
var economy := Economy.new()
## Market stalls.
var markets: MarketSystem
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
	ports = PortSystem.new(buildings, belts)
	add_system(ports)
	fluids = FluidSystem.new(buildings, terrain, fields)
	power = PowerSystem.new(buildings, terrain)
	add_system(power)
	machines = MachineSystem.new(buildings, data, fluids)
	machines.power = power
	add_system(machines)
	add_system(fields)
	trenches = TrenchSystem.new(buildings, terrain, fields)
	add_system(trenches)
	crops = CropSystem.new(fields)
	add_system(crops)
	add_system(fluids)
	trucks = TruckSystem.new(buildings)
	add_system(trucks)
	rails = RailSystem.new(buildings)
	trains = TrainSystem.new(buildings, rails)
	add_system(trains)
	inserters.trains = trains
	field_tools = FieldToolSystem.new(buildings, fields, crops, belts, data)
	add_system(field_tools)
	for a in data.starting_items:
		pockets.insert(a.item, a.amount)
	player = Player.new(pockets)
	add_system(player)
	contracts = ContractSystem.new(data, buildings, pockets)
	contracts.economy = economy
	economy.money = data.starting_money
	markets = MarketSystem.new(buildings, economy)
	markets.fluids = fluids
	add_system(markets)
	add_system(contracts)
	add_system(gathering)
	research = ResearchSystem.new(data, buildings)
	research.contracts = contracts
	trucks.contracts = contracts
	towns = TownSystem.new(data, buildings, terrain, fields, contracts)
	trucks.towns = towns
	trains.contracts = contracts
	trains.towns = towns
	add_system(towns)
	shipping = ShippingSystem.new(data, buildings, terrain, towns, contracts)
	add_system(shipping)
	air = AirSystem.new(data, buildings, towns, contracts)
	add_system(air)
	contracts.completed.connect(_on_contract_done)
	research.researched.connect(_on_researched)
	add_system(research)
	threats = ThreatSystem.new(crops, fields, terrain, machines, buildings)
	add_system(threats)
	tutorial = TutorialSystem.new(data.tutorial)
	add_system(tutorial)
	achievements = AchievementSystem.new(data.achievements)
	add_system(achievements)
	livestock = LivestockSystem.new(data, buildings, fields)
	add_system(livestock)
	stats = ProductionStats.new()
	add_system(stats)
	# Plain method connections: a lambda here would hold the world and leak it.
	machines.crafted.connect(stats.on_crafted)
	crops.harvested_crop.connect(stats.on_made)
	gathering.gathered.connect(stats.on_gathered)
	contracts.delivered.connect(stats.on_used)


## Removes the building on `tile` (not town depots), putting what it held (items on its belt,
## a machine's ingredients and products, a chest's contents, an inserter's
## hand) into `into` as far as there is room. Returns the building or null.
func deconstruct(tile: Vector2i, into: Inventory) -> PlacedBuilding:
	var b := buildings.building_at(tile)
	if b == null or not b.def.player_built:
		return null
	if b.def.is_belt():
		for t in b.tiles():
			var item := belts.take(t)
			while item != null:
				into.insert(item, 1)
				item = belts.take(t)
	for inv: Inventory in [b.inventory, b.machine.input if b.machine else null, b.machine.output if b.machine else null]:
		if inv == null:
			continue
		for pair: Array in inv.summary():
			into.insert(pair[0], pair[1])
	if b.hand:
		into.insert(b.hand, 1)
	economy.earn(b.def.price)
	return buildings.remove_at(tile)


func _on_contract_done(_c: ContractDef) -> void:
	contracts.apply_upgrades(player, gathering)


## A finished technology hands over what it grants (a new crop's first seeds).
func _on_researched(r: ResearchDef) -> void:
	for a in r.grants:
		pockets.insert(a.item, a.amount)


## True if `def` can be built at `origin`: the footprint must be free of
## buildings and fields, and on land you can build on (not water or trees).
func can_place(def: BuildingDef, origin: Vector2i, facing: int) -> bool:
	if not research.is_building_unlocked(def) or not def.player_built:
		return false
	if def.train_part != &"":
		return trains.can_place(def, origin, facing)
	if not buildings.can_place(def, origin, facing):
		return false
	for tile in BuildingGrid.footprint_tiles(origin, def.footprint(facing if def.rotatable else Facing.NORTH)):
		if fields.has(tile) or not terrain.can_build(tile):
			return false
	if (def.fluid_role == &"water_pump" or def.power_role == &"wheel") \
			and terrain.ground_at(origin - Facing.to_vector(facing)) != Terrain.Ground.WATER:
		return false  # Water pumps and wheels stand on the shore with their back to the water.
	if def.shipyard and not terrain.is_navigable(TownSystem.berth_at(origin, facing)):
		return false  # Shipyards face water a ship can sail on.
	return true


## Puts a locomotive or wagon on the rail at `tile` (see TrainSystem.place).
func place_car(def: BuildingDef, tile: Vector2i, facing: int) -> TrainSystem.Train:
	if not research.is_building_unlocked(def) or not economy.can_afford(def.price):
		return null
	var t := trains.place(def, tile, facing)
	if t:
		economy.spend(def.price)
	return t


## Takes a train off the rails, paying back what its cars cost.
func remove_train(t: TrainSystem.Train) -> void:
	var refund := 0
	for c in t.cars:
		refund += c.def.price
	trains.remove(t)
	economy.earn(refund)


## Builds `def` if the space is free (see can_place). Returns it or null.
func place(def: BuildingDef, origin: Vector2i, facing: int) -> PlacedBuilding:
	if not can_place(def, origin, facing) or not economy.can_afford(def.price):
		return null
	economy.spend(def.price)
	return buildings.place(def, origin, facing)


## Tills `tile` into a field if no building stands there and it isn't rock.
func till(tile: Vector2i) -> bool:
	if buildings.building_at(tile) != null or not terrain.can_till(tile):
		return false
	return fields.till(tile)


## True if the farmer can't walk onto `tile`: water (streams can be waded),
## or a building that isn't a belt, underpass, road, rail or gate.
func blocks_walking(tile: Vector2i) -> bool:
	var b := buildings.building_at(tile)
	if b != null and not b.def.is_belt() and not b.def.trench and not b.def.road and not b.def.rail and b.def.defense != &"gate":
		return true
	return terrain.ground_at(tile) == Terrain.Ground.WATER and not terrain.is_stream(tile)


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
