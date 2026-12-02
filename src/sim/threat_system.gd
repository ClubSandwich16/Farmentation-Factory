class_name ThreatSystem
extends SimSystem
## Nature pushing back, scaled by `level` (0 = off) and by what you build:
##
## - **Pests** get into crops. The chance is higher where one crop is planted
##   all around (monoculture) and in summer, nil in winter. Pests spread to
##   neighbouring plants of the same crop. Infested plants grow slowly and
##   give half a harvest (CropSystem).
## - **Wildlife**: once you farm enough fields, boars and deer come out of the
##   nearest woods, walk to a field, eat a few crops and leave. More fields,
##   more visits.
## - **Contamination**: after each craft, a wet-mill machine with a
##   contamination risk may get bacteria in; it's likelier the longer since
##   it was last cleaned. A contaminated machine stops until cleaned.
##
## Defences: animals walk round fences and water (and give up on crops they
## can't reach, so a fenced field is safe); a trap catches an animal that
## steps on it and re-arms after TRAP_RESET seconds; a scare turret sends
## animals in reach running home; a sprayer with water clears pests near it
## and keeps new ones away.
##
## Random rolls use a generator seeded from the world seed, so a run is
## repeatable.

## Emitted the first time something happens, for the HUD to warn about.
signal alert(text: String)

## Difficulty presets for `level`.
const OFF := 0.0
const COZY := 0.4
const NORMAL := 1.0
const HARSH := 1.8

## How often pests are rolled, in ticks.
const PEST_EVERY := 300
## Base chance per crop per roll that pests appear, at full monoculture.
const PEST_CHANCE := 0.0025
## Chance per roll that pests spread to each same-crop neighbour.
const PEST_SPREAD := 0.12
## How far round a crop counts toward monoculture.
const MONO_RADIUS := 3
## Seasonal pest pressure: spring, summer, fall, winter.
const PEST_SEASON: Array[float] = [0.8, 1.5, 0.8, 0.0]

## Fields needed before wildlife takes an interest.
const WILD_MIN_FIELDS := 16
## How often a visit is rolled, in ticks (about a game hour).
const WILD_EVERY := 600
const WILD_MAX := 6
const ANIMAL_SPEED := 2.5
## Seconds an animal spends eating one crop.
const EAT_SECONDS := 3.0
const MEALS := 3

## Seconds a trap takes to re-arm after catching something.
const TRAP_RESET := 30.0
## How often turrets look for animals, in ticks.
const TURRET_EVERY := 15
## Furthest (tiles) an animal will search for a way round fences.
const PATH_MARGIN := 24

## Base chance per craft of contamination, times the building's risk.
const CONTAMINATION_CHANCE := 0.004

enum AnimalState { APPROACH, EAT, LEAVE }


## A boar or deer.
class Animal:
	extends RefCounted
	var kind: StringName = &"boar"
	var position := Vector2.ZERO
	var target := Vector2i.ZERO
	var state := ThreatSystem.AnimalState.APPROACH
	var timer := 0
	var meals := 0
	## Where it came from (it goes back there).
	var home := Vector2.ZERO
	## Tiles to walk through to its target (round fences).
	var path: Array[Vector2i] = []


## 0 = no threats, 1 = normal (see the presets).
var level := OFF
## Each kind of threat can be switched off on its own.
var pests_on := true
var wildlife_on := true
var contamination_on := true

const LEVEL_NAMES: Array[String] = ["Off", "Cozy", "Normal", "Harsh"]
const LEVELS: Array[float] = [OFF, COZY, NORMAL, HARSH]
var animals: Array[Animal] = []
var rng := RandomNumberGenerator.new()
## Alerts already given (each kind once per game).
var warned: Dictionary[StringName, bool] = {}

var _crops: CropSystem
var _fields: FieldGrid
var _terrain: Terrain
var _grid: BuildingGrid
## Traps, turrets and sprayers (rebuilt when buildings change).
var _defences: Array[PlacedBuilding] = []
var _defences_dirty := true


func _init(crops: CropSystem, fields: FieldGrid, terrain: Terrain, machines: MachineSystem, grid: BuildingGrid) -> void:
	_crops = crops
	_fields = fields
	_terrain = terrain
	_grid = grid
	_grid.changed.connect(_mark_defences_dirty)
	rng.seed = hash(terrain.world_seed) ^ 0x5eed
	machines.crafted.connect(_on_crafted)


## True if threats are on.
func enabled() -> bool:
	return level > 0.0


## Sets the difficulty. Off clears every pest, animal and contamination.
func set_level(v: float) -> void:
	level = maxf(0.0, v)
	if level <= 0.0:
		_clear_all()


## Switches one kind of threat on or off (&"pests", &"wildlife",
## &"contamination"). Switching one off clears what it had done.
func set_kind(kind: StringName, on: bool) -> void:
	match kind:
		&"pests":
			pests_on = on
		&"wildlife":
			wildlife_on = on
		&"contamination":
			contamination_on = on
	if not on:
		_clear(kind)


## The preset name nearest to `level`, e.g. "Normal".
func level_name() -> String:
	var best := 0
	for i in LEVELS.size():
		if absf(LEVELS[i] - level) < absf(LEVELS[best] - level):
			best = i
	return LEVEL_NAMES[best]


func _clear_all() -> void:
	for k in [&"pests", &"wildlife", &"contamination"]:
		_clear(k)


func _clear(kind: StringName) -> void:
	match kind:
		&"pests":
			if not _crops.pests.is_empty():
				_crops.pests.clear()
				_crops.changed.emit()
		&"wildlife":
			animals.clear()
		&"contamination":
			for b: PlacedBuilding in _grid.buildings.values():
				if b.machine and b.machine.contaminated:
					b.machine.contaminated = false


## Cleans a contaminated (or any) machine.
func clean(b: PlacedBuilding) -> void:
	if b.machine:
		b.machine.contaminated = false
		b.machine.crafts_since_clean = 0


func tick(world: World) -> void:
	if _defences_dirty:
		_defences_dirty = false
		_defences.clear()
		for b: PlacedBuilding in _grid.buildings.values():
			if b.def.defense in [&"trap", &"turret"] or b.def.fluid_role == &"sprayer":
				_defences.append(b)
	for b in _defences:
		if b.def.defense != &"" and b.progress > 0:
			b.progress -= 1  # Trap re-arming, turret flash fading.
	if not enabled():
		if not animals.is_empty():
			animals.clear()
		return
	if pests_on and world.tick % PEST_EVERY == 0:
		_roll_pests(Calendar.season(world.tick))
	if wildlife_on and world.tick % WILD_EVERY == 0:
		_roll_wildlife()
	if world.tick % TURRET_EVERY == 0:
		_fire_turrets()
	for a in animals.duplicate():
		_step_animal(a)


## True if animals can't walk onto `tile`: a fence, a gate or water.
func blocks_animals(tile: Vector2i) -> bool:
	var b := _grid.building_at(tile)
	if b and (b.def.defense == &"fence" or b.def.defense == &"gate"):
		return true
	return _terrain.ground_at(tile) == Terrain.Ground.WATER


## True if a working sprayer covers `tile`.
func sprayed(tile: Vector2i) -> bool:
	for b in _defences:
		if b.def.fluid_role == &"sprayer" and b.phase == 1:
			var d := tile - b.origin
			if absi(d.x) <= b.def.defense_radius and absi(d.y) <= b.def.defense_radius:
				return true
	return false


## A walkable path of tiles from `from` to `to` avoiding fences and water,
## searching no further than PATH_MARGIN outside the box round both; [] if
## there's none.
func find_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var lo := Vector2i(mini(from.x, to.x), mini(from.y, to.y)) - Vector2i(PATH_MARGIN, PATH_MARGIN)
	var hi := Vector2i(maxi(from.x, to.x), maxi(from.y, to.y)) + Vector2i(PATH_MARGIN, PATH_MARGIN)
	var came := {from: from}
	var queue: Array[Vector2i] = [from]
	var head := 0
	while head < queue.size():
		var cur := queue[head]
		head += 1
		if cur == to:
			break
		for f in 4:
			var n := cur + Facing.to_vector(f)
			if came.has(n) or n.x < lo.x or n.y < lo.y or n.x > hi.x or n.y > hi.y:
				continue
			if n != to and blocks_animals(n):
				continue
			came[n] = cur
			queue.append(n)
	if not came.has(to):
		return []
	var path: Array[Vector2i] = [to]
	while path[0] != from:
		path.push_front(came[path[0]])
	path.pop_front()
	return path


func _fire_turrets() -> void:
	for b in _defences:
		if b.def.defense != &"turret":
			continue
		var c := TileGrid.tile_center(b.origin)
		for a in animals:
			if a.state != AnimalState.LEAVE and a.position.distance_to(c) <= b.def.defense_radius * TileGrid.TILE_SIZE:
				a.state = AnimalState.LEAVE
				a.path.clear()
				b.progress = 20  # Muzzle flash for the view.
				_warn(&"scared", "A scare turret sent a %s running." % a.kind)


func _mark_defences_dirty() -> void:
	_defences_dirty = true


## Share of crops within MONO_RADIUS of `tile` that are the same crop as it.
func monoculture(tile: Vector2i) -> float:
	var crop := _crops.crop_at(tile)
	if crop == null:
		return 0.0
	var same := 0
	var all := 0
	for y in range(-MONO_RADIUS, MONO_RADIUS + 1):
		for x in range(-MONO_RADIUS, MONO_RADIUS + 1):
			var c := _crops.crop_at(tile + Vector2i(x, y))
			if c:
				all += 1
				same += 1 if c == crop else 0
	return float(same) / all


func _roll_pests(season: int) -> void:
	var pressure := level * PEST_SEASON[season]
	if pressure <= 0.0:
		return
	var new_pests: Array[Vector2i] = []
	for tile: Vector2i in _crops.pests.keys():
		if sprayed(tile):
			_crops.pests.erase(tile)
	for tile: Vector2i in _crops.crops:
		if sprayed(tile):
			continue
		if _crops.pests.has(tile):
			# Spread to same-crop neighbours.
			for f in 4:
				var n := tile + Facing.to_vector(f)
				if _crops.crop_at(n) == _crops.crop_at(tile) and not _crops.pests.has(n) and not sprayed(n) and rng.randf() < PEST_SPREAD * pressure:
					new_pests.append(n)
		else:
			var m := monoculture(tile)
			if rng.randf() < PEST_CHANCE * pressure * m * m * 2.0:
				new_pests.append(tile)
	for t in new_pests:
		_crops.pests[t] = true
	if not new_pests.is_empty():
		_warn(&"pests", "Pests in your crops! Mixed planting slows them; harvesting clears them.")
		_crops.changed.emit()


func _roll_wildlife() -> void:
	var fields := _fields.fields.size()
	if fields < WILD_MIN_FIELDS or animals.size() >= WILD_MAX or _crops.crops.is_empty():
		return
	var chance := level * clampf(float(fields) / 150.0, 0.1, 1.0) * 0.5
	if rng.randf() >= chance:
		return
	# Pick a crop to raid, then the nearest woods to come from.
	var tiles := _crops.crops.keys()
	var target: Vector2i = tiles[rng.randi() % tiles.size()]
	var home := _woods_near(target)
	var a := Animal.new()
	a.kind = &"deer" if rng.randf() < 0.4 else &"boar"
	a.position = TileGrid.tile_center(home)
	a.home = a.position
	a.target = target
	animals.append(a)
	_warn(&"wildlife", "Wild %s are coming for your crops!" % ("deer" if a.kind == &"deer" else "boars"))


## A forest tile 15-60 tiles from `tile` (or just a spot 40 tiles off).
func _woods_near(tile: Vector2i) -> Vector2i:
	for r in range(15, 61, 5):
		for k in 12:
			var ang := TAU * (k + rng.randf()) / 12.0
			var t := tile + Vector2i(roundi(cos(ang) * r), roundi(sin(ang) * r))
			if _terrain.biome_at(t) == Terrain.Biome.FOREST and _terrain.ground_at(t) != Terrain.Ground.WATER:
				return t
	return tile + Vector2i(40, 0)


func _step_animal(a: Animal) -> void:
	var speed := ANIMAL_SPEED * TileGrid.TILE_SIZE * SimClock.TICK_SECONDS
	var here := TileGrid.world_to_tile(a.position)
	# Traps catch anything that steps on them.
	var trap := _grid.building_at(here)
	if trap and trap.def.defense == &"trap" and trap.progress <= 0:
		trap.progress = roundi(TRAP_RESET * SimClock.TICK_RATE)
		animals.erase(a)
		_warn(&"caught", "A trap caught a %s." % a.kind)
		return
	match a.state:
		AnimalState.APPROACH:
			if _crops.crop_at(a.target) == null or a.path.is_empty() or a.path[-1] != a.target:
				if not _choose_target(a, here):
					a.state = AnimalState.LEAVE
					return
			var goal := TileGrid.tile_center(a.path[0])
			a.position = a.position.move_toward(goal, speed)
			if a.position.distance_to(goal) < 1.0:
				a.path.pop_front()
				if a.path.is_empty():
					a.state = AnimalState.EAT
					a.timer = 0
		AnimalState.EAT:
			a.timer += 1
			if a.timer >= roundi(EAT_SECONDS * SimClock.TICK_RATE):
				if _crops.crop_at(a.target) != null:
					_crops.destroy(a.target)
					a.meals += 1
				a.path.clear()
				a.state = AnimalState.APPROACH if a.meals < MEALS else AnimalState.LEAVE
		AnimalState.LEAVE:
			a.position = a.position.move_toward(a.home, speed * 1.4)
			if a.position.distance_to(a.home) < 1.0:
				animals.erase(a)


## Points an animal at a crop it can reach (its target if still there,
## otherwise the nearest few round it). False if none can be reached.
func _choose_target(a: Animal, here: Vector2i) -> bool:
	var options: Array[Vector2i] = []
	if _crops.crop_at(a.target) != null:
		options.append(a.target)
	for t: Variant in _crops_near(a.target, 6, 4):
		if not options.has(t):
			options.append(t)
	for t in options:
		var path := find_path(here, t)
		if not path.is_empty() or here == t:
			a.target = t
			a.path = path if not path.is_empty() else [t] as Array[Vector2i]
			return true
	return false


## Up to `n` crops within `radius` of `tile`, nearest first.
func _crops_near(tile: Vector2i, radius: int, n: int) -> Array:
	var found := []
	for y in range(-radius, radius + 1):
		for x in range(-radius, radius + 1):
			var t := tile + Vector2i(x, y)
			if _crops.crop_at(t) != null:
				found.append([Vector2(x, y).length(), t])
	found.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	return found.slice(0, n).map(func(p: Array) -> Vector2i: return p[1])


func _on_crafted(b: PlacedBuilding) -> void:
	if not enabled() or not contamination_on or b.def.contamination_risk <= 0.0:
		return
	var age := 1.0 + b.machine.crafts_since_clean / 40.0
	if rng.randf() < CONTAMINATION_CHANCE * b.def.contamination_risk * level * age:
		b.machine.contaminated = true
		alert.emit("Bacteria got into a %s! Click it and press Clean." % b.def.display_name.to_lower())


func _warn(kind: StringName, text: String) -> void:
	if not warned.has(kind):
		warned[kind] = true
		alert.emit(text)
