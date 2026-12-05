class_name SaveGame
extends RefCounted
## Turns a World into a versioned dictionary (saved as JSON) and back.
##
## Every save carries `format`. When the format changes, bump FORMAT_VERSION and
## add a migration to `_migrate_step()` that upgrades the previous version's
## dictionary by one step, so old saves keep loading.

const FORMAT_VERSION := 32
const GAME_ID := "farmentation-factory"
const QUICKSAVE_PATH := "user://saves/quicksave.json"


## What happened during a load: an error stops the load, warnings don't.
class LoadReport:
	extends RefCounted
	var ok := false
	var error := ""
	var warnings := PackedStringArray()
	var loaded_from_version := 0


## The world as plain data, ready for JSON.
static func to_dict(world: World) -> Dictionary:
	var list: Array = []
	var uids := world.buildings.buildings.keys()
	uids.sort()  # Stable order so the same world always saves the same file.
	for uid: int in uids:
		var b: PlacedBuilding = world.buildings.buildings[uid]
		var entry := {
			"uid": b.uid,
			"id": String(b.def.id),
			"x": b.origin.x,
			"y": b.origin.y,
			"facing": b.facing,
		}
		if b.setting != &"":
			entry["setting"] = String(b.setting)
		if b.inventory and b.inventory.total() > 0:
			entry["inventory"] = b.inventory.to_data()
		if b.machine and (b.machine.crafting or b.machine.input.total() > 0 or b.machine.output.total() > 0 \
				or b.machine.fluid_in > 0.0 or b.machine.fluid_out > 0.0 or b.machine.fluid_side > 0.0 or b.machine.fluid_in2 > 0.0 or b.machine.contaminated or b.machine.crafts_since_clean > 0):
			entry["machine"] = {
				"in": b.machine.input.to_data(),
				"out": b.machine.output.to_data(),
				"crafting": b.machine.crafting,
				"progress": b.machine.progress,
			}
			if b.machine.contaminated or b.machine.crafts_since_clean > 0:
				entry["machine"]["dirty"] = [b.machine.contaminated, b.machine.crafts_since_clean]
			if b.machine.fluid_in > 0.0 or b.machine.fluid_out > 0.0 or b.machine.fluid_side > 0.0 or b.machine.fluid_in2 > 0.0:
				entry["machine"]["fluid"] = [snappedf(b.machine.fluid_in, 0.001), snappedf(b.machine.fluid_out, 0.001), snappedf(b.machine.fluid_side, 0.001), snappedf(b.machine.fluid_in2, 0.001)]
		if b.def.fluid_capacity > 0.0:
			var share := world.fluids.share_of(b)
			if share[0] != null and share[1] > 0.0:
				entry["fluid"] = [String(share[0].id), snappedf(share[1], 0.001)]
		if (b.def.is_inserter() or b.def.field_tool != &"") and (b.phase != 0 or b.hand != null):
			entry["arm"] = [b.phase, b.progress, String(b.hand.id) if b.hand else ""]
		list.append(entry)
	var belt_items: Array = []
	for e: Array in world.belts.all_items():
		var tile: Vector2i = e[0]
		belt_items.append({"x": tile.x, "y": tile.y, "lane": e[1], "offset": e[2], "item": String(e[3].id)})
	return {
		"game": GAME_ID,
		"format": FORMAT_VERSION,
		"seed": world.terrain.world_seed,
		"land": world.terrain.land_version,
		"mined": _mined_to_data(world.terrain),
		"tick": world.tick,
		"next_uid": world.buildings.next_uid(),
		"buildings": list,
		"belt_items": belt_items,
		"fields": _fields_to_data(world.fields),
		"crops": _crops_to_data(world.crops),
		"pockets": world.pockets.to_data(),
		"player": _player_to_data(world.player),
		"trucks": _trucks_to_data(world.trucks),
		"trains": _trains_to_data(world.trains),
		"ships": world.shipping.to_data(),
		"planes": world.air.to_data(),
		"research": _research_to_data(world.research),
		"threats": _threats_to_data(world),
		"contracts": _contracts_to_data(world.contracts),
		"economy": {"money": world.economy.money, "points": world.economy.points, "market": world.markets.earned},
		"tutorial": {"step": world.tutorial.index, "active": world.tutorial.active},
		"harvested": world.crops.harvested,
	}


## Replaces `world`'s state with the save in `d`. Checks everything first, so a
## broken save leaves the world untouched.
static func load_into(world: World, d: Dictionary) -> LoadReport:
	var report := LoadReport.new()
	if d.get("game") != GAME_ID:
		report.error = "This isn't a Farmentation Factory save."
		return report
	var version := _as_int(d.get("format"), -1)
	report.loaded_from_version = version
	if version < 1:
		report.error = "The save has no valid format version."
		return report
	if version > FORMAT_VERSION:
		report.error = "The save is from a newer version of the game (format %d, this build reads up to %d)." % [version, FORMAT_VERSION]
		return report
	d = d.duplicate(true)
	while version < FORMAT_VERSION:
		d = _migrate_step(d, version)
		version += 1
		d["format"] = version

	# Check and collect everything before touching the world.
	var check := BuildingGrid.new()
	var entries: Array = []
	var raw_list: Variant = d.get("buildings", [])
	if not raw_list is Array:
		report.error = "The save's building list is damaged."
		return report
	for raw: Variant in raw_list:
		if not raw is Dictionary:
			report.warnings.append("Skipped a damaged building entry.")
			continue
		var e: Dictionary = raw
		var def := world.data.building(StringName(str(e.get("id", ""))))
		if def == null:
			report.warnings.append("Skipped a '%s', which no longer exists in the game." % e.get("id", "?"))
			continue
		var origin := Vector2i(_as_int(e.get("x"), 0), _as_int(e.get("y"), 0))
		var facing := posmod(_as_int(e.get("facing"), 0), 4)
		var uid := _as_int(e.get("uid"), 0)
		if check.restore(def, origin, facing, uid) == null:
			report.warnings.append("Skipped a %s at %d, %d that overlapped another building." % [def.display_name, origin.x, origin.y])
			continue
		entries.append([def, origin, facing, uid, e])

	var raw_fields: Variant = d.get("fields", [])
	if not raw_fields is Array:
		report.error = "The save's field list is damaged."
		return report
	var raw_crops: Variant = d.get("crops", [])
	var raw_pockets: Variant = d.get("pockets", [])
	var starting_kit := raw_pockets == null
	if starting_kit:
		raw_pockets = []
	if not raw_crops is Array or not raw_pockets is Array:
		report.error = "The save's crops or pockets are damaged."
		return report
	var raw_items: Variant = d.get("belt_items", [])
	if not raw_items is Array:
		report.error = "The save's belt item list is damaged."
		return report

	var lost_stacks_pockets := 0
	var raw_mined: Variant = d.get("mined", [])
	if not raw_mined is Array:
		report.error = "The save's gathered-resources list is damaged."
		return report
	var land_seed := _as_int(d.get("seed"), 0)
	var land_version := clampi(_as_int(d.get("land"), Terrain.LAND_VERSION), 1, Terrain.LAND_VERSION)
	if land_seed != world.terrain.world_seed or land_version != world.terrain.land_version:
		world.terrain.reseed(land_seed, land_version)
	var mined: Dictionary[Vector2i, int] = {}
	for raw: Variant in raw_mined:
		if raw is Array and (raw as Array).size() == 3 and _as_int(raw[2], 0) > 0:
			mined[Vector2i(_as_int(raw[0], 0), _as_int(raw[1], 0))] = _as_int(raw[2], 0)
	world.terrain.restore_mined(mined)
	_load_player(world, d.get("player"))
	world.gathering.stop()
	world.buildings.clear()
	world.fluids.clear()
	world.belts.clear_items()
	world.fields.clear()
	for raw: Variant in raw_fields:
		if raw is Array and (raw as Array).size() == 4:
			var t := Vector2i(_as_int(raw[0], 0), _as_int(raw[1], 0))
			world.fields.till(t)
			world.fields.set_soil(t, float(raw[2]), float(raw[3]))
	world.crops.clear()
	for raw: Variant in raw_crops:
		if raw is Array and (raw as Array).size() == 4:
			var crop := world.data.crop(StringName(str(raw[2])))
			if crop:
				world.crops.restore(Vector2i(_as_int(raw[0], 0), _as_int(raw[1], 0)), crop, float(raw[3]))
	world.crops.changed.emit()
	world.pockets.clear()
	world.pockets.resize_slots(clampi((raw_pockets as Array).size(), World.POCKET_SLOTS, 200))  # Upgraded pockets.
	lost_stacks_pockets = _load_inventory(world.pockets, raw_pockets, world.data)
	if starting_kit:
		for a in world.data.starting_items:
			world.pockets.insert(a.item, a.amount)
	var lost_stacks := 0
	for e: Array in entries:
		var b := world.buildings.restore(e[0], e[1], e[2], e[3])
		var raw_e: Dictionary = e[4]
		b.setting = StringName(str(raw_e.get("setting", "")))
		var inv: Variant = raw_e.get("inventory")
		if b.inventory and inv is Array:
			lost_stacks += _load_inventory(b.inventory, inv, world.data)
		var mach: Variant = raw_e.get("machine")
		if b.machine and mach is Dictionary:
			var md: Dictionary = mach
			if md.get("in") is Array:
				lost_stacks += _load_inventory(b.machine.input, md["in"], world.data)
			if md.get("out") is Array:
				lost_stacks += _load_inventory(b.machine.output, md["out"], world.data)
			b.machine.recipe = world.machines.recipe_for(b)
			b.machine.crafting = md.get("crafting") == true and b.machine.recipe != null
			b.machine.progress = maxi(0, _as_int(md.get("progress"), 0)) if b.machine.crafting else 0
			var dirty: Variant = md.get("dirty")
			if dirty is Array and (dirty as Array).size() == 2:
				b.machine.contaminated = dirty[0] == true
				b.machine.crafts_since_clean = maxi(0, _as_int(dirty[1], 0))
			var mf: Variant = md.get("fluid")
			if mf is Array and (mf as Array).size() in [2, 3, 4] and b.machine.recipe:
				var fin := b.machine.recipe.fluid_in()
				var fout := b.machine.recipe.fluid_out()
				if fin and (mf[0] is float or mf[0] is int):
					b.machine.fluid_in = clampf(float(mf[0]), 0.0, fin.amount * MachineSystem.FLUID_BUFFER_CRAFTS)
				if fout and (mf[1] is float or mf[1] is int):
					b.machine.fluid_out = clampf(float(mf[1]), 0.0, fout.amount * MachineSystem.FLUID_BUFFER_CRAFTS)
				var side := b.machine.recipe.fluid_side_out()
				if side and (mf as Array).size() >= 3 and (mf[2] is float or mf[2] is int):
					b.machine.fluid_side = clampf(float(mf[2]), 0.0, side.amount * MachineSystem.FLUID_BUFFER_CRAFTS)
				var fin2 := b.machine.recipe.fluid_side_in()
				if fin2 and (mf as Array).size() == 4 and (mf[3] is float or mf[3] is int):
					b.machine.fluid_in2 = clampf(float(mf[3]), 0.0, fin2.amount * MachineSystem.FLUID_BUFFER_CRAFTS)
		var fl: Variant = raw_e.get("fluid")
		if b.def.fluid_capacity > 0.0 and fl is Array and (fl as Array).size() == 2:
			var fdef := world.data.fluid(StringName(str(fl[0])))
			if fdef and (fl[1] is float or fl[1] is int):
				world.fluids.restore_share(b, fdef, float(fl[1]))
		var arm: Variant = raw_e.get("arm")
		if b.def.field_tool != &"" and arm is Array and (arm as Array).size() == 3:
			b.phase = clampi(_as_int(arm[0], 0), 0, 2)
			b.progress = clampi(_as_int(arm[1], 0), 0, b.def.row_length * FieldToolSystem.UNITS)
		elif b.def.is_inserter() and arm is Array and (arm as Array).size() == 3:
			b.phase = clampi(_as_int(arm[0], 0), 0, 3)
			b.progress = clampi(_as_int(arm[1], 0), 0, b.def.swing_ticks())
			b.hand = world.data.item(StringName(str(arm[2])))
			if b.hand == null and b.phase in [1, 2]:
				b.phase = 3  # Lost its item: swing back empty.
	lost_stacks += lost_stacks_pockets
	_load_contracts(world, d.get("contracts"))
	_load_economy(world, d.get("economy"))
	world.towns.remove_orphans()
	world.towns.ensure()
	world.shipping.load_data(d.get("ships"))
	world.air.load_data(d.get("planes"))
	if lost_stacks > 0:
		report.warnings.append("%d stack(s) in chests or pockets couldn't be put back." % lost_stacks)
	_load_trucks(world, d.get("trucks"))
	_load_trains(world, d.get("trains"))
	_load_research(world, d.get("research"))
	_load_threats(world, d.get("threats"))
	world.crops.harvested = maxi(0, _as_int(d.get("harvested"), 0))
	var tut: Variant = d.get("tutorial")
	if tut is Dictionary:
		world.tutorial.restore(_as_int(tut.get("step"), 0), tut.get("active") == true)
	else:
		world.tutorial.restore(0, false)
	world.buildings.raise_next_uid(_as_int(d.get("next_uid"), 1))
	world.tick = maxi(0, _as_int(d.get("tick"), 0))
	var lost := 0
	for raw: Variant in raw_items:
		if not raw is Dictionary:
			lost += 1
			continue
		var it: Dictionary = raw
		var item := world.data.item(StringName(str(it.get("item", ""))))
		var tile := Vector2i(_as_int(it.get("x"), 0), _as_int(it.get("y"), 0))
		if item == null or not world.belts.add_item(tile, clampi(_as_int(it.get("lane"), 0), 0, 1), item, _as_int(it.get("offset"), 128)):
			lost += 1
	if lost > 0:
		report.warnings.append("%d item(s) on belts couldn't be put back." % lost)
	report.ok = true
	return report


## Writes `world` to `path` as JSON. Returns OK or an error code.
static func save_file(world: World, path: String = QUICKSAVE_PATH) -> Error:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	# Write to a temp file first, then swap it in, so a crash mid-write
	# never leaves a half-written save behind.
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(to_dict(world), "\t"))
	f.close()
	return DirAccess.rename_absolute(tmp, path)


## Reads the save at `path` into `world`.
static func load_file(world: World, path: String = QUICKSAVE_PATH) -> LoadReport:
	if not FileAccess.file_exists(path):
		var r := LoadReport.new()
		r.error = "No save found yet."
		return r
	var json := JSON.new()
	var parse_err := json.parse(FileAccess.get_file_as_string(path))
	var parsed: Variant = json.data if parse_err == OK else null
	if not parsed is Dictionary:
		var r := LoadReport.new()
		r.error = "The save file is damaged (not valid JSON)."
		return r
	return load_into(world, parsed)


## Upgrades a save dictionary from `from_version` to `from_version + 1`.
## Format 31 -> 32: drops enzyme reactors (refunding them) and restarts the
## crafts of machines whose recipes changed.
static func _rebuild_refinery(d: Dictionary) -> void:
	var changed := ["wet_grind", "separate_starch", "ferment_glucose", "ferment_lactic", "ferment_enzymes",
			"ferment_citric", "ferment_lysine", "grow_yeast", "ferment_with_yeast", "dry_maltodextrin"]
	var kept := []
	var refund := 0
	var buildings: Variant = d.get("buildings")
	if not buildings is Array:
		return
	for e: Variant in buildings:
		if e is Dictionary and str((e as Dictionary).get("id", "")) == "enzyme_reactor":
			refund += 400
			continue
		if e is Dictionary and str((e as Dictionary).get("setting", "")) in changed:
			var m: Variant = (e as Dictionary).get("machine")
			if m is Dictionary:
				(m as Dictionary).erase("fluid")
				(m as Dictionary)["crafting"] = false
				(m as Dictionary)["progress"] = 0
		kept.append(e)
	d["buildings"] = kept
	var eco: Variant = d.get("economy")
	if refund > 0 and eco is Dictionary:
		(eco as Dictionary)["money"] = int((eco as Dictionary).get("money", 0)) + refund


## Format 30 -> 31: steeped corn items become corn; wet-mill machines whose
## recipes changed drop their half-done craft and fluid buffers.
static func _steeped_to_corn(d: Dictionary) -> void:
	var swap := func(inv: Variant) -> void:
		if inv is Array:
			for slot: Variant in inv:
				if slot is Array and (slot as Array).size() == 2 and str(slot[0]) == "steeped_corn":
					slot[0] = "corn"
	var buildings: Variant = d.get("buildings")
	if buildings is Array:
		for e: Variant in buildings:
			if not e is Dictionary:
				continue
			swap.call((e as Dictionary).get("inventory"))
			var m: Variant = (e as Dictionary).get("machine")
			if m is Dictionary:
				swap.call((m as Dictionary).get("in"))
				swap.call((m as Dictionary).get("out"))
				if str((e as Dictionary).get("setting", "")) in ["steep_corn", "wet_grind", "separate_starch"]:
					(m as Dictionary).erase("fluid")
					(m as Dictionary)["crafting"] = false
					(m as Dictionary)["progress"] = 0
	swap.call(d.get("pockets"))
	var belt: Variant = d.get("belt_items")
	if belt is Array:
		for e: Variant in belt:
			if e is Dictionary and str((e as Dictionary).get("item", "")) == "steeped_corn":
				(e as Dictionary)["item"] = "corn"


static func _migrate_step(d: Dictionary, from_version: int) -> Dictionary:
	match from_version:
		1:
			# Format 2 added items on belts. Format 1 saves had none.
			d["belt_items"] = []
		2:
			# Format 3 added optional "setting" and "inventory" on buildings.
			# Format 2 saves had neither, so there is nothing to change.
			pass
		3:
			# Format 4 added optional "arm" (inserter phase, progress, held item).
			pass
		4:
			# Format 5 added tilled fields. Format 4 worlds had none.
			d["fields"] = []
		8:
			# Format 9 added contract progress. Older worlds start at the first contract.
			d["contracts"] = {"done": 0, "delivered": {}}
		7:
			# Format 8 lets "arm" also hold a field cart's trip (phase, position).
			pass
		6:
			# Format 7 added optional "machine" (input, output, progress) on buildings.
			pass
		5:
			# Format 6 added crops and the farmer's pockets. Format 5 worlds had
			# no crops; give their farmer the starting seeds.
			d["crops"] = []
			d["pockets"] = null
		31:
			# Format 32 rebuilt the wet mill and refinery as real unit operations
			# (germ hydrocyclones, fiber screens, cyclonettes, jet cookers,
			# holding and saccharification tanks, filters, carbon, evaporators).
			# The shortcut enzyme reactor is gone: remove it and refund it.
			# Machines whose recipes changed start their current craft over.
			_rebuild_refinery(d)
		30:
			# Format 31 moved the wet mill's steeped corn and gluten into pipes as
			# slurries. Steeped corn items (in machines, chests, on belts, in
			# pockets) become corn again, and the steep tanks, wet grinders and
			# centrifuges start their current craft over.
			_steeped_to_corn(d)
		29:
			# Format 30 let an air base keep several planes, of a kind named in
			# each entry ("craft", "stand"). Format 29 bases were all airstrips
			# with one biplane on their only stand.
			var planes: Variant = d.get("planes")
			if planes is Array:
				for e: Variant in planes:
					if e is Dictionary:
						(e as Dictionary)["craft"] = "biplane"
						(e as Dictionary)["stand"] = 0
		28:
			# Format 29 added airstrips' planes ("planes"). Older worlds had none.
			d["planes"] = []
		27:
			# Format 28 made new land (land version 2: a sea, streams, bigger lakes)
			# and replaced the harbour ship with ships built at shipyards. Older
			# worlds keep the land they were made with, and lose the old harbour
			# ship's state (its quay at Kingsport is removed on load).
			d["land"] = 1
			d["ships"] = []
		26:
			# Format 27 added harbour ships ("ships"). Older worlds had none.
			d["ships"] = []
		25:
			# Format 26 put freight depots in towns (placed by the game). Drop the
			# depots players built themselves and refund what they cost.
			var kept := []
			var refund := 0
			for e: Variant in d.get("buildings", []):
				if e is Dictionary and str((e as Dictionary).get("id", "")) == "freight_depot":
					refund += 200
				else:
					kept.append(e)
			d["buildings"] = kept
			var eco: Variant = d.get("economy")
			if eco is Dictionary and refund > 0:
				eco["money"] = _as_int(eco.get("money"), 0) + refund
		24:
			# Format 25 added money and research points. The loader gives older
			# worlds the starting money plus what their finished contracts paid.
			pass
		23:
			# Format 24 made contracts a tree: {"finished", "progress", "chosen"}.
			# The loader still reads the old {"done", "delivered"} (first N done).
			pass
		22:
			# Format 23 removed the scare turret: drop any.
			var kept := []
			for e: Variant in d.get("buildings", []):
				if not (e is Dictionary and str((e as Dictionary).get("id", "")) == "scare_turret"):
					kept.append(e)
			d["buildings"] = kept
		21:
			# Format 21 (one evening's build) had no wildlife and saved two threat
			# switches; wildlife is back, so put its switch back (on).
			var th: Variant = d.get("threats")
			if th is Dictionary:
				var k: Variant = (th as Dictionary).get("kinds")
				if k is Array and (k as Array).size() == 2:
					(th as Dictionary)["kinds"] = [k[0], true, k[1]]
		20:
			# Format 21 changed only the threat switches (see 21).
			pass
		19:
			# Format 20 added tutorial progress (older worlds are past it) and the
			# harvest count (older worlds start from 0).
			d["tutorial"] = {"step": 0, "active": false}
		18:
			# Format 19 added threats (pests, wildlife, contamination). Older
			# worlds keep playing without them.
			d["threats"] = {"level": 0.0}
		17:
			# Format 18 added research. Older worlds were built with everything
			# available, so they get every technology done.
			d["research"] = {"all": true}
		16:
			# Format 17 added train schedules (optional fields; none before).
			pass
		15:
			# Format 16 added trains. Older worlds had none.
			d["trains"] = []
		14:
			# Format 15 added trucks. Older worlds had none.
			d["trucks"] = []
		13:
			# Format 14 added optional machine "fluid" [in buffer, out buffer].
			pass
		12:
			# Format 13 added optional "fluid" [id, amount] on pipes and tanks.
			pass
		11:
			# Format 12 added the player character (position, hand-craft queue).
			# Older worlds put the farmer at the start.
			d["player"] = {"x": TileGrid.TILE_SIZE * 0.5, "y": TileGrid.TILE_SIZE * 0.5, "queue": []}
		10:
			# Format 11 added "mined" (how much of each deposit was gathered).
			d["mined"] = []
		9:
			# Format 10 added the world seed (generated terrain). Older worlds were
			# made before terrain existed; they get seed 0's land.
			d["seed"] = 0
		_:
			push_error("No migration from save format %d" % from_version)
	return d


## Fields as [[x, y, fertility, moisture], ...], sorted for stable files.
static func _fields_to_data(fields: FieldGrid) -> Array:
	var tiles := fields.fields.keys()
	tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var out := []
	for t: Vector2i in tiles:
		var v: Vector2 = fields.fields[t]
		out.append([t.x, t.y, snappedf(v.x, 0.0001), snappedf(v.y, 0.0001)])
	return out


## The farmer: position, facing and the hand-craft queue (recipe ids).
static func _player_to_data(p: Player) -> Dictionary:
	var q := []
	for r in p.queue:
		q.append(String(r.id))
	return {"x": snappedf(p.position.x, 0.01), "y": snappedf(p.position.y, 0.01), "queue": q, "progress": p.craft_progress}


## Puts the farmer back. A missing or damaged entry leaves them at the start.
static func _load_player(world: World, raw: Variant) -> void:
	var p := world.player
	p.teleport(Vector2(TileGrid.TILE_SIZE * 0.5, TileGrid.TILE_SIZE * 0.5))
	p.queue.clear()
	p.craft_progress = 0
	p.move_input = Vector2.ZERO
	if not raw is Dictionary:
		return
	var d: Dictionary = raw
	var x: Variant = d.get("x")
	var y: Variant = d.get("y")
	if (x is float or x is int) and (y is float or y is int) and is_finite(float(x)) and is_finite(float(y)):
		p.teleport(Vector2(float(x), float(y)))
	var q: Variant = d.get("queue")
	if q is Array:
		for id: Variant in q:
			var r := world.data.recipe(StringName(str(id)))
			if r and p.queue.size() < Player.MAX_QUEUE:
				p.queue.append(r)
	if not p.queue.is_empty():
		p.craft_progress = clampi(_as_int(d.get("progress"), 0), 0, p.my_craft_ticks(p.queue[0]))
	p.queue_changed.emit()


## Threats: difficulty level, pest-ridden crops and animals out raiding.
static func _threats_to_data(world: World) -> Dictionary:
	var th := world.threats
	var pests := []
	var tiles := world.crops.pests.keys()
	tiles.sort()
	for t: Vector2i in tiles:
		pests.append([t.x, t.y])
	var animals := []
	for a in th.animals:
		animals.append({"kind": String(a.kind), "x": snappedf(a.position.x, 0.01), "y": snappedf(a.position.y, 0.01),
			"tx": a.target.x, "ty": a.target.y, "state": a.state, "meals": a.meals,
			"hx": snappedf(a.home.x, 0.01), "hy": snappedf(a.home.y, 0.01)})
	return {"level": th.level, "kinds": [th.pests_on, th.wildlife_on, th.contamination_on], "pests": pests, "animals": animals, "warned": th.warned.keys().map(func(k: StringName) -> String: return String(k))}


static func _load_threats(world: World, raw: Variant) -> void:
	var th := world.threats
	th.animals.clear()
	th.warned.clear()
	world.crops.pests.clear()
	th.level = 0.0
	th.pests_on = true
	th.wildlife_on = true
	th.contamination_on = true
	if not raw is Dictionary:
		return
	var d: Dictionary = raw
	var lv: Variant = d.get("level")
	th.level = clampf(float(lv), 0.0, 3.0) if lv is float or lv is int else 0.0
	var kinds: Variant = d.get("kinds")
	th.pests_on = not (kinds is Array and (kinds as Array).size() == 3 and kinds[0] == false)
	th.wildlife_on = not (kinds is Array and (kinds as Array).size() == 3 and kinds[1] == false)
	th.contamination_on = not (kinds is Array and (kinds as Array).size() == 3 and kinds[2] == false)
	var pests: Variant = d.get("pests", [])
	if pests is Array:
		for p: Variant in pests:
			if p is Array and (p as Array).size() == 2:
				var t := Vector2i(_as_int(p[0], 0), _as_int(p[1], 0))
				if world.crops.crop_at(t):
					world.crops.pests[t] = true
	var animals: Variant = d.get("animals", [])
	if animals is Array:
		for e: Variant in animals:
			if not e is Dictionary:
				continue
			var ad: Dictionary = e
			var a := ThreatSystem.Animal.new()
			a.kind = &"deer" if ad.get("kind") == "deer" else &"boar"
			a.position = Vector2(float(ad.get("x", 0.0)), float(ad.get("y", 0.0)))
			a.home = Vector2(float(ad.get("hx", 0.0)), float(ad.get("hy", 0.0)))
			a.target = Vector2i(_as_int(ad.get("tx"), 0), _as_int(ad.get("ty"), 0))
			a.state = clampi(_as_int(ad.get("state"), 0), 0, ThreatSystem.AnimalState.LEAVE) as ThreatSystem.AnimalState
			a.meals = _as_int(ad.get("meals"), 0)
			th.animals.append(a)
	var warned: Variant = d.get("warned", [])
	if warned is Array:
		for k: Variant in warned:
			th.warned[StringName(str(k))] = true


## Contracts: finished ids, progress per contract, and the chosen one.
static func _contracts_to_data(cs: ContractSystem) -> Dictionary:
	var fin := cs.finished.keys().map(func(k: StringName) -> String: return String(k))
	fin.sort()
	var prog := {}
	for cid: StringName in cs.progress:
		var items := {}
		for k: Variant in cs.progress[cid]:
			items[String(k)] = cs.progress[cid][k]
		prog[String(cid)] = items
	return {"finished": fin, "progress": prog, "chosen": String(cs.chosen_id())}


static func _load_contracts(world: World, raw: Variant) -> void:
	var cs := world.contracts
	if not raw is Dictionary:
		cs.restore([], {}, &"")
	elif (raw as Dictionary).has("finished"):
		var fin: Variant = raw.get("finished")
		var prog: Variant = raw.get("progress")
		cs.restore(fin if fin is Array else [], prog if prog is Dictionary else {}, StringName(str(raw.get("chosen", ""))))
	else:
		# Before format 24: contracts were a list worked through in order.
		var n := clampi(_as_int(raw.get("done"), 0), 0, world.data.contracts.size())
		var fin := []
		for i in n:
			fin.append(String(world.data.contracts[i].id))
		var prog := {}
		var dl: Variant = raw.get("delivered")
		if n < world.data.contracts.size() and dl is Dictionary:
			prog[String(world.data.contracts[n].id)] = dl
		cs.restore(fin, prog, world.data.contracts[n].id if n < world.data.contracts.size() else &"")
	cs.apply_upgrades(world.player, world.gathering)


static func _load_economy(world: World, raw: Variant) -> void:
	var e := world.economy
	e.money = world.data.starting_money
	e.points = 0
	world.markets.earned = 0
	if raw is Dictionary:
		e.money = maxi(0, _as_int(raw.get("money"), e.money))
		e.points = maxi(0, _as_int(raw.get("points"), 0))
		world.markets.earned = maxi(0, _as_int(raw.get("market"), 0))
	else:
		# Before format 25 there was no money: pay out what finished contracts would have.
		for c in world.data.contracts:
			if world.contracts.finished.has(c.id):
				e.money += c.reward_money
				e.points += c.reward_points
	e.changed.emit()


## Research: finished technologies, the current one, and items used so far.
static func _research_to_data(rs: ResearchSystem) -> Dictionary:
	var done := rs.done.keys().map(func(k: StringName) -> String: return String(k))
	done.sort()
	var used := {}
	for k: StringName in rs.used:
		used[String(k)] = rs.used[k].duplicate()
	return {"done": done, "current": String(rs.current.id) if rs.current else "", "used": used}


static func _load_research(world: World, raw: Variant) -> void:
	var rs := world.research
	rs.done.clear()
	rs.used.clear()
	rs.current = null
	if not raw is Dictionary:
		return
	var d: Dictionary = raw
	if d.get("all") == true:
		rs.unlock_everything()
		return
	var done: Variant = d.get("done", [])
	if done is Array:
		for id: Variant in done:
			if world.data.research_def(StringName(str(id))):
				rs.done[StringName(str(id))] = true
	var used: Variant = d.get("used", {})
	if used is Dictionary:
		for k: Variant in used:
			var r := world.data.research_def(StringName(str(k)))
			if r and used[k] is Dictionary:
				var u := {}
				for item_id: Variant in used[k]:
					u[StringName(str(item_id))] = maxi(0, _as_int(used[k][item_id], 0))
				rs.used[r.id] = u
	var cur := world.data.research_def(StringName(str(d.get("current", ""))))
	if cur and rs.is_available(cur):
		rs.current = cur
	rs.current_changed.emit(rs.current)


## Trains: their cars (with wagon cargo), the track they cover and how far
## along the head is.
static func _trains_to_data(ts: TrainSystem) -> Array:
	var out := []
	for t in ts.trains:
		var cars := []
		for c in t.cars:
			cars.append({"id": String(c.def.id), "cargo": c.cargo.inventory.to_data() if c.cargo else []})
		var trail := []
		for tile in t.trail:
			trail.append([tile.x, tile.y])
		var sched := []
		for st in t.schedule:
			sched.append([st.station_uid, st.wait, st.seconds])
		out.append({"cars": cars, "trail": trail, "offset": snappedf(t.offset, 0.0001),
			"speed": snappedf(t.speed, 0.0001), "running": t.running,
			"schedule": sched, "current": t.current, "waiting": t.waiting, "wait_ticks": t.wait_ticks})
	return out


## Puts trains back. A train whose cars no longer exist, or whose track
## record is damaged, is dropped.
static func _load_trains(world: World, raw: Variant) -> void:
	world.trains.clear()
	if not raw is Array:
		return
	for e: Variant in raw:
		if not e is Dictionary:
			continue
		var d: Dictionary = e
		var t := TrainSystem.Train.new()
		var ok := true
		for rc: Variant in d.get("cars", []):
			var def := world.data.building(StringName(str((rc as Dictionary).get("id", "")))) if rc is Dictionary else null
			if def == null or def.train_part == &"":
				ok = false
				break
			var car := TrainSystem.Car.new()
			car.def = def
			if def.inventory_slots > 0:
				car.cargo = PlacedBuilding.new(0, def, Vector2i.ZERO, 0)
				var cg: Variant = (rc as Dictionary).get("cargo")
				if cg is Array:
					_load_inventory(car.cargo.inventory, cg, world.data)
			t.cars.append(car)
		for rt: Variant in d.get("trail", []):
			if rt is Array and (rt as Array).size() == 2:
				t.trail.append(Vector2i(_as_int(rt[0], 0), _as_int(rt[1], 0)))
		if not ok or t.cars.is_empty() or t.trail.size() != t.cars.size() * TrainSystem.CAR_LENGTH + 1:
			continue
		var off: Variant = d.get("offset")
		t.offset = clampf(float(off), 0.0, 0.999) if off is float or off is int else 0.5
		var sp: Variant = d.get("speed")
		t.speed = clampf(float(sp), 0.0, TrainSystem.MAX_SPEED) if sp is float or sp is int else 0.0
		t.running = d.get("running") == true
		var sched: Variant = d.get("schedule", [])
		if sched is Array:
			for line: Variant in sched:
				if line is Array and (line as Array).size() == 3:
					var st := TrainSystem.Stop.new()
					st.station_uid = _as_int(line[0], 0)
					st.wait = clampi(_as_int(line[1], 0), 0, TrainSystem.Wait.TIME) as TrainSystem.Wait
					st.seconds = clampi(_as_int(line[2], 10), 1, 3600)
					t.schedule.append(st)
		t.current = clampi(_as_int(d.get("current"), 0), 0, maxi(0, t.schedule.size() - 1))
		t.waiting = d.get("waiting") == true and not t.schedule.is_empty()
		t.wait_ticks = maxi(0, _as_int(d.get("wait_ticks"), 0))
		t.last_cargo = t.cargo_total()
		world.trains.trains.append(t)
	world.trains.trains_changed.emit()


## Trucks: home stop, where they are, what they carry and what they're doing.
static func _trucks_to_data(ts: TruckSystem) -> Array:
	var out := []
	for t in ts.trucks:
		var tile := TileGrid.world_to_tile(t.position)
		out.append({"home": t.home_uid, "x": tile.x, "y": tile.y, "state": t.state, "cargo": t.cargo.to_data()})
	return out


## Puts trucks back. A truck that was driving sets off again from where it
## was; one whose home stop is gone is dropped.
static func _load_trucks(world: World, raw: Variant) -> void:
	world.trucks.clear()
	if not raw is Array:
		return
	for e: Variant in raw:
		if not e is Dictionary:
			continue
		var d: Dictionary = e
		var home: PlacedBuilding = world.buildings.buildings.get(_as_int(d.get("home"), -1))
		if home == null or not home.def.truck_stop:
			continue
		var t := TruckSystem.Truck.new()
		t.home_uid = home.uid
		var tile := Vector2i(_as_int(d.get("x"), 0), _as_int(d.get("y"), 0))
		t.position = TileGrid.tile_center(tile)
		t.path = [tile]
		var state := clampi(_as_int(d.get("state"), 0), 0, TruckSystem.State.STUCK) as TruckSystem.State
		var cargo: Variant = d.get("cargo")
		if cargo is Array:
			_load_inventory(t.cargo, cargo, world.data)
		world.trucks.trucks.append(t)
		if state == TruckSystem.State.TO_DEST or state == TruckSystem.State.TO_HOME:
			world.trucks.depart(t, home, state)  # Sets off again from where it was.
		else:
			t.state = state
			if t.cargo.total() > 0:
				t.retry = TruckSystem.State.TO_DEST
	world.trucks.trucks_changed.emit()


## Gathered deposits as [[x, y, amount taken], ...], sorted for stable files.
static func _mined_to_data(terrain: Terrain) -> Array:
	var tiles := terrain.mined.keys()
	tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var out := []
	for t: Vector2i in tiles:
		out.append([t.x, t.y, terrain.mined[t]])
	return out


## Crops as [[x, y, crop_id, growth], ...], sorted for stable files.
static func _crops_to_data(crops: CropSystem) -> Array:
	var tiles := crops.crops.keys()
	tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var out := []
	for t: Vector2i in tiles:
		var c: Array = crops.crops[t]
		out.append([t.x, t.y, String(c[0].id), snappedf(c[1], 0.0001)])
	return out


## Fills `inv` from saved slot data. Returns how many stacks were dropped.
static func _load_inventory(inv: Inventory, slots: Array, data: GameData) -> int:
	var lost := 0
	for slot: Variant in slots:
		if slot == null:
			continue
		if not slot is Array or (slot as Array).size() != 2:
			lost += 1
			continue
		var item := data.item(StringName(str(slot[0])))
		var n := _as_int(slot[1], 0)
		if item == null or n <= 0 or inv.insert(item, n) < n:
			lost += 1
	return lost


## JSON numbers come back as floats; this reads them as ints safely.
static func _as_int(v: Variant, fallback: int) -> int:
	if v is int:
		return v
	if v is float and is_finite(v):
		return int(v)
	return fallback
