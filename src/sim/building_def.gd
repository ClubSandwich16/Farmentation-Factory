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
## What it costs to build (money); removing it gives this back.
@export var price: int = 0
## Footprint in tiles when facing north (rotation 0).
@export var size: Vector2i = Vector2i.ONE
## Whether R turns it. Chests look the same every way, so they don't rotate.
@export var rotatable: bool = true
## Main body colour for the flat vector look.
@export var color: Color = Color(0.6, 0.5, 0.4)
## Building menu tab it appears under, e.g. &"logistics".
@export var category: StringName = &"other"
## Which simple drawing the view uses for its details, e.g. &"crate".
@export var look: StringName = &"box"
## Which recipe categories it can run, e.g. [&"milling"]. Empty = no crafting.
@export var crafting_categories: Array[StringName] = []
## How fast it crafts: 1.0 runs recipes at their listed time, 0.5 takes twice as long.
@export var crafting_speed: float = 1.0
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


## For inserters: seconds for one half swing (pick-up side to drop side).
## 0 for everything else.
@export var inserter_swing: float = 0.0


## True if this building is an inserter.
func is_inserter() -> bool:
	return inserter_swing > 0.0


## Ticks for one half swing (at least 1 for inserters).
func swing_ticks() -> int:
	return maxi(1, roundi(inserter_swing * SimClock.TICK_RATE)) if is_inserter() else 0


## Splitters: 2 tiles wide; items from the two belts behind are shared
## out between the two belts in front, lane by lane.
@export var splitter: bool = false


## Field carts: &"seed_drill" or &"harvester"; empty for everything else.
@export var field_tool: StringName = &""
## How many field tiles in front a field cart works.
@export var row_length: int = 16
## Field cart speed in tiles per second.
@export var cart_speed: float = 2.0


## A contract board: takes items the active contract still needs.
@export var contract_board: bool = false


## True if this building is an underpass (a belt that goes underground).
func is_underpass() -> bool:
	return underground_reach > 0


## Belt speed in BeltLane units per simulation tick (at least 1 for belts).
func belt_units_per_tick() -> int:
	return maxi(1, roundi(belt_speed * BeltLane.UNITS_PER_TILE / SimClock.TICK_RATE)) if is_belt() else 0


## Footprint in tiles after rotating (east and west swap width and height).
func footprint(rotation: int) -> Vector2i:
	return Facing.rotate_size(size, rotation)


## Fluid handling: &"" (none), &"pipe", &"tank", &"water_pump" (draws water
## from the water behind it), &"pump" (moves fluid one way, back to front)
## or &"sprinkler" (uses water to irrigate fields around it).
@export var fluid_role: StringName = &""
## How much fluid the building holds as part of a pipe network (0 = none).
@export var fluid_capacity: float = 0.0
## Units per second: what a pump moves or a sprinkler uses.
@export var fluid_rate: float = 0.0
## What a water pump produces.
@export var fluid_output: FluidDef
## Sprinklers: how many tiles out from the sprinkler they water.
@export var irrigation_radius: int = 0


## Machines: true if pipes connect to it, fluid in at the back edge and
## fluid out at the front edge (for recipes with fluids).
@export var fluid_ports: bool = false
## Machines with fluid ports: a second fluid outlet on the left side (seen
## facing the way it faces), for a recipe's liquid co-product.
@export var side_fluid_port: bool = false


## Machines with fluid ports: a second fluid inlet on the right side, for a
## recipe's second fluid ingredient (steam into a jet cooker, wash water).
@export var side_fluid_in: bool = false


## Which way a machine's right side faces, as a tile step.
static func right_of(facing: int) -> Vector2i:
	return -left_of(facing)


## Which way a machine's left side faces, as a tile step.
static func left_of(facing: int) -> Vector2i:
	var f := Facing.to_vector(facing)
	return Vector2i(f.y, -f.x)


## True if this building is part of fluid handling at all.
func is_fluid() -> bool:
	return fluid_role != &""


## A road tile: trucks drive on it and the farmer can walk on it.
@export var road: bool = false
## A truck stop: storage that trucks load from and unload into. Must touch a road.
@export var truck_stop: bool = false
## A freight depot: a truck stop in a town where the buyer collects. Trucks
## sent here hand their cargo to that town's open truck contract. No trucks
## are based here and it stores nothing itself. Placed by TownSystem.
@export var freight_depot: bool = false
## False for buildings the world places itself (town depots and goods yards): not on the
## toolbar, and the player can't build or remove them.
@export var player_built: bool = true


## A rail tile: trains run on it; it joins up with neighbouring rails.
@export var rail: bool = false


## Train cars: &"locomotive" or &"wagon". They go on rail as vehicles, not
## as buildings on the grid (see TrainSystem).
@export var train_part: StringName = &""

## A train station: stands beside rail; trains with it in their schedule stop
## with their head on the rail next to it.
@export var train_station: bool = false
## A goods yard: a train station in a town where the buyer collects. Trains
## stopping here hand the buyer whatever that town's open train contract
## still needs. Placed by TownSystem, with a loop of track around it.
@export var goods_yard: bool = false
## A quay: a coastal town's wharf, facing the sea, where your ships tie up
## and the buyer takes their cargo (see ShippingSystem). Placed by TownSystem.
@export var quay: bool = false
## A shipyard: stands on a shore facing water (its berth, in front, must be
## water a ship can use). Builds a ship from planks, holds goods like a
## contract board, and sends its ship to the open sea contract's quay.
@export var shipyard: bool = false
## An airfield: a far town's landing ground where your planes set down and the
## buyer takes their cargo (see AirSystem). Placed by TownSystem.
@export var airfield: bool = false
## An air base (airstrip or airport): builds planes of the kind `aircraft`
## names, one per stand, holds goods like a contract board, and flies them to
## the open air contract's airfield (see AirSystem).
@export var airstrip: bool = false
## The kind of plane an air base builds (AircraftDef).
@export var aircraft: Resource
## An air base's parking stands, in tiles from its top-left corner (a plane
## stands with its middle there); one plane each.
@export var stands: Array[Vector2] = []
## Which way planes point while parked on an air base's stands.
@export var stand_heading: Vector2 = Vector2.RIGHT


## A manure spreader: spreads the manure it's given on field tiles within this
## many tiles, raising their fertility (see LivestockSystem).
@export var fertilize_radius: int = 0


## True for buildings that only take what they ask for (`PlacedBuilding.wanted`):
## contract boards, labs, shipyards, airstrips and manure spreaders.
func takes_wanted_only() -> bool:
	return contract_board or lab or shipyard or airstrip or fertilize_radius > 0

## Rail signals: &"block" (let a train into the block ahead only if it's
## empty) or &"chain" (also only if it could leave that block again).
@export var rail_signal: StringName = &""

## A research lab: takes the items the current research needs and works
## through them (see ResearchSystem).
@export var lab: bool = false

## Co-products (every recipe output after the first) leave by the back side
## instead of the front, so they can go their own way on a second belt.
@export var back_output: bool = false

## An irrigation trench (see TrenchSystem). Walkable.
@export var trench: bool = false

## A market stall: sells what it's given for each item's value.
@export var market: bool = false
## Pumps: above 0, an overflow valve that passes fluid on only while the pipe
## behind it is fuller than this share (0..1), and never drains it below.
@export var overflow_level: float = 0.0
## A supply tank: a small tank on the pipes that buys this fluid in (a
## FluidDef, e.g. hexane for the solvent loop) at `supply_price` a unit, up to
## `fluid_rate` units a second, whenever the pipes have room (MarketSystem).
@export var fluid_supply: Resource
@export var supply_price: float = 0.0
## A fluid buyer: a small tank on the pipes that sells any fluid with a value
## (`FluidDef.value`) at up to `fluid_rate` units a second (see MarketSystem).
@export var fluid_market: bool = false

## A chute: drops items from the belt behind it into the building in front.
@export var chute: bool = false

## Turning power this machine needs while it works (0 = runs on its own).
## It must be cranked by the farmer or joined to a water wheel (PowerSystem).
@export var power_use: float = 0.0
## Part of shaft power: &"shaft" (carries it) or &"wheel" (makes it; back to water).
@export var power_role: StringName = &""
## Power a wheel gives.
@export var power_output: float = 0.0

## Chance scale of bacteria getting in after each craft (0 = never). Wet
## steeping is riskiest; see ThreatSystem.
@export var contamination_risk: float = 0.0

## Defences against wildlife: &"fence" (animals can't cross), &"gate" (a
## fence the farmer can walk through), &"trap"
## (catches an animal that steps on it).
@export var defense: StringName = &""
## How far (tiles) a sprayer reaches.
@export var defense_radius: int = 0
