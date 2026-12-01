class_name FluidInfo
extends RefCounted
## Readable lines about a fluid building, shared by the hover card and the
## details panel.


## What a fluid building holds or is doing, as short lines.
static func lines_for(world: World, b: PlacedBuilding) -> PackedStringArray:
	var out := PackedStringArray()
	var fluids := world.fluids
	match b.def.fluid_role:
		&"water_pump":
			var on_shore := world.terrain.ground_at(b.origin - Facing.to_vector(b.facing)) == Terrain.Ground.WATER
			out.append("Draws %d water/s from the water behind it" % roundi(b.def.fluid_rate))
			if not on_shore:
				out.append("Stopped: no water behind it")
			elif fluids.network_of(b) and fluids.network_of(b).members.size() == 1:
				out.append("Connect a pipe to its front")
			elif b.phase == 0:
				out.append("Stopped: the pipes are full")
			else:
				out.append("Pumping")
		&"pump":
			out.append("Moves up to %d/s from behind to in front (one way)" % roundi(b.def.fluid_rate))
			out.append("Pumping" if b.phase == 1 else "Idle: nothing behind, or no room in front")
		&"sprinkler":
			out.append("Uses %s water/s to keep fields within %d tiles moist" % [str(b.def.fluid_rate), b.def.irrigation_radius])
			out.append("Watering" if b.phase == 1 else "Dry: connect it to water")
	var net := fluids.network_of(b)
	if net:
		if net.fluid:
			out.append("%s: %d / %d  (%d%%)" % [net.fluid.display_name, roundi(net.amount), roundi(net.capacity), roundi(net.fill() * 100)])
		else:
			out.append("Empty  (holds %d)" % roundi(net.capacity))
		out.append("In %d/s · out %d/s · pipe network of %d" % [roundi(net.rate_in), roundi(net.rate_out), net.members.size()])
		out.append("Network can pass up to %d/s" % roundi(net.throughput()))
	return out
