class_name WorldStats
extends RefCounted
## Measures a world for goals shared by the tutorial and achievements.
##   fields     — tilled field tiles
##   crops      — crops growing
##   item       — `target` items in the farmer's pockets
##   harvested  — crop items harvested this game
##   building   — buildings with id `target`
##   contracts  — contracts finished
##   research   — technologies researched


## The current value of `goal` in `world` (0 for an unknown goal).
static func measure(world: World, goal: StringName, target: StringName = &"") -> int:
	match goal:
		&"fields":
			return world.fields.fields.size()
		&"crops":
			return world.crops.crops.size()
		&"item":
			var item := world.data.item(target)
			return world.pockets.count(item) if item else 0
		&"harvested":
			return world.crops.harvested
		&"building":
			return count_buildings(world, target)
		&"contracts":
			return world.contracts.done
		&"research":
			return world.research.done.size()
		&"planes":
			return world.air.built_count()
		&"ships":
			var n := 0
			for pair: Array in world.shipping.fleet():
				if (pair[1] as ShippingSystem.Ship).state != ShippingSystem.State.BUILDING:
					n += 1
			return n
	return 0


## How many buildings with id `id` are placed.
static func count_buildings(world: World, id: StringName) -> int:
	var n := 0
	for b: PlacedBuilding in world.buildings.buildings.values():
		if b.def.id == id:
			n += 1
	return n
