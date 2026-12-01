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
## Ticks run since the world began.
var tick := 0

var _systems: Array[SimSystem] = []


func _init(p_data: GameData = null) -> void:
	data = p_data if p_data else GameData.load_default()
	belts = BeltSystem.new(buildings)
	add_system(belts)
	sources = SourceSystem.new(buildings, belts, data)
	add_system(sources)
	inserters = InserterSystem.new(buildings, belts)
	add_system(inserters)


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
