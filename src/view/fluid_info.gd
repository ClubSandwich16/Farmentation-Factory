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
			if b.def.overflow_level > 0.0:
				out.append("Passes fluid on only while the pipe behind is over %d%% full" % roundi(b.def.overflow_level * 100))
				out.append("Overflowing" if b.phase == 1 else "Closed: the pipe behind isn't full enough")
			else:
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


## Fluid lines for a machine with pipe ports: what it draws in at the back
## and pushes out at the front, and whether pipes are connected.
static func machine_lines(world: World, b: PlacedBuilding) -> PackedStringArray:
	var out := PackedStringArray()
	var r := b.machine.recipe
	if r == null or not b.def.fluid_ports:
		return out
	var fin := r.fluid_in()
	if fin:
		var net := world.fluids.input_network(b)
		var note := "" if net else "  (pipe it into the back)"
		if net and net.fluid and net.fluid != fin.fluid:
			note = "  (the back pipe holds %s)" % net.fluid.display_name
		out.append("%s in: %d / %d%s" % [fin.fluid.display_name, roundi(b.machine.fluid_in), roundi(fin.amount * MachineSystem.FLUID_BUFFER_CRAFTS), note])
	var fin2 := r.fluid_side_in()
	if fin2:
		var net2 := world.fluids.side_input_network(b)
		var note2 := "" if net2 else "  (pipe it into the right side)"
		if net2 and net2.fluid and net2.fluid != fin2.fluid:
			note2 = "  (the right-side pipe holds %s)" % net2.fluid.display_name
		out.append("%s in (right side): %d / %d%s" % [fin2.fluid.display_name, roundi(b.machine.fluid_in2), roundi(fin2.amount * MachineSystem.FLUID_BUFFER_CRAFTS), note2])
	var fout := r.fluid_out()
	if fout:
		var net := world.fluids.output_network(b)
		var full := b.machine.fluid_out + fout.amount > fout.amount * MachineSystem.FLUID_BUFFER_CRAFTS
		var note := "  (pipe it away from the front)" if net == null else ("  (stuck: the front pipe is full)" if full else "")
		out.append("%s out: %d%s" % [fout.fluid.display_name, roundi(b.machine.fluid_out), note])
	var side := r.fluid_side_out()
	if side:
		var net := world.fluids.side_network(b)
		var full := b.machine.fluid_side + side.amount > side.amount * MachineSystem.FLUID_BUFFER_CRAFTS
		var note := ("  (let off into the air: pipe it to capture it)" if side.fluid.vents else "  (pipe it away from the left side)") if net == null else ("  (stuck: the side pipe is full)" if full else "")
		out.append("%s out (side): %d%s" % [side.fluid.display_name, roundi(b.machine.fluid_side), note])
	return out
