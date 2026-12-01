class_name TruckInfo
extends RefCounted
## Readable lines about a truck stop and its trucks, shared by the hover
## card and the details panel.


static func lines_for(world: World, stop: PlacedBuilding) -> PackedStringArray:
	var out := PackedStringArray()
	var ts := world.trucks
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
