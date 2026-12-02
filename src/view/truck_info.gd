class_name TruckInfo
extends RefCounted
## Readable lines about a truck stop and its trucks, shared by the hover
## card and the details panel.


static func lines_for(world: World, stop: PlacedBuilding) -> PackedStringArray:
	var out := PackedStringArray()
	var ts := world.trucks
	if stop.def.freight_depot:
		return _depot_lines(world, stop)
	if ts.road_tile_of(stop) == null:
		out.append("Not on a road: build a road next to it")
	var dest := ts.destination_of(stop)
	out.append("Trucks from here deliver to: %s" % (ts.stop_name(dest) if dest else "nowhere yet"))
	var mine := ts.trucks_of(stop)
	if mine.is_empty():
		out.append("No trucks based here")
	for i in mine.size():
		var t := mine[i]
		out.append("  Truck %d: %s, carrying %d" % [i + 1, TruckSystem.STATE_NAMES[t.state], t.cargo.total()])
	out.append("Holds %d / %d slots" % [stop.inventory.used_slots(), stop.inventory.size()])
	for pair: Array in stop.inventory.summary().slice(0, 5):
		out.append("  %s × %d" % [pair[0].display_name, pair[1]])
	return out


## Lines for a freight depot: what it takes and who is coming.
static func _depot_lines(world: World, depot: PlacedBuilding) -> PackedStringArray:
	var out := PackedStringArray()
	var ts := world.trucks
	if ts.road_tile_of(depot) == null:
		out.append("Not on a road: build a road next to it")
	var town := world.towns.town_of(depot)
	if town:
		out.append(town.description)
	var c := ts.buyer_at(depot)
	if c == null:
		out.append("No open contract here right now")
	else:
		out.append("Buyer collecting: %s" % c.title)
		for a in c.requirements:
			var left := world.contracts.still_needed(a.item, c)
			out.append("  %s: %d / %d" % [a.item.display_name, a.amount - left, a.amount])
	var coming := 0
	for st in ts.stops():
		if ts.destination_of(st) == depot:
			coming += ts.trucks_of(st).size()
	out.append("%d truck(s) deliver here" % coming if coming > 0 else "Click a truck stop and send its trucks here")
	return out
