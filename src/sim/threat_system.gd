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


## 0 = no threats, 1 = normal (see the presets).
var level := OFF
var animals: Array[Animal] = []
var rng := RandomNumberGenerator.new()
## Alerts already given (each kind once per game).
var warned: Dictionary[StringName, bool] = {}

var _crops: CropSystem
var _fields: FieldGrid
var _terrain: Terrain


func _init(crops: CropSystem, fields: FieldGrid, terrain: Terrain, machines: MachineSystem) -> void:
	_crops = crops
	_fields = fields
	_terrain = terrain
	rng.seed = hash(terrain.world_seed) ^ 0x5eed
	machines.crafted.connect(_on_crafted)


## True if threats are on.
func enabled() -> bool:
	return level > 0.0


## Cleans a contaminated (or any) machine.
func clean(b: PlacedBuilding) -> void:
	if b.machine:
		b.machine.contaminated = false
		b.machine.crafts_since_clean = 0


func tick(world: World) -> void:
	if not enabled():
		if not animals.is_empty():
			animals.clear()
		return
	if world.tick % PEST_EVERY == 0:
		_roll_pests(Calendar.season(world.tick))
	if world.tick % WILD_EVERY == 0:
		_roll_wildlife()
	for a in animals.duplicate():
		_step_animal(a)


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
	for tile: Vector2i in _crops.crops:
		if _crops.pests.has(tile):
			# Spread to same-crop neighbours.
			for f in 4:
				var n := tile + Facing.to_vector(f)
				if _crops.crop_at(n) == _crops.crop_at(tile) and not _crops.pests.has(n) and rng.randf() < PEST_SPREAD * pressure:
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
	match a.state:
		AnimalState.APPROACH:
			if _crops.crop_at(a.target) == null:
				# Someone got there first: find another crop close by, or leave.
				var other: Variant = _crop_near(a.target, 6)
				if other == null:
					a.state = AnimalState.LEAVE
					return
				a.target = other
			var goal := TileGrid.tile_center(a.target)
			a.position = a.position.move_toward(goal, speed)
			if a.position.distance_to(goal) < 1.0:
				a.state = AnimalState.EAT
				a.timer = 0
		AnimalState.EAT:
			a.timer += 1
			if a.timer >= roundi(EAT_SECONDS * SimClock.TICK_RATE):
				if _crops.crop_at(a.target) != null:
					_crops.destroy(a.target)
					a.meals += 1
				var next: Variant = _crop_near(a.target, 4) if a.meals < MEALS else null
				if next == null:
					a.state = AnimalState.LEAVE
				else:
					a.target = next
					a.state = AnimalState.APPROACH
		AnimalState.LEAVE:
			a.position = a.position.move_toward(a.home, speed * 1.4)
			if a.position.distance_to(a.home) < 1.0:
				animals.erase(a)


## The nearest crop within `radius` tiles of `tile`, or null.
func _crop_near(tile: Vector2i, radius: int) -> Variant:
	var best: Variant = null
	var best_d := INF
	for y in range(-radius, radius + 1):
		for x in range(-radius, radius + 1):
			var t := tile + Vector2i(x, y)
			if _crops.crop_at(t) != null:
				var d := Vector2(x, y).length()
				if d < best_d:
					best_d = d
					best = t
	return best


func _on_crafted(b: PlacedBuilding) -> void:
	if not enabled() or b.def.contamination_risk <= 0.0:
		return
	var age := 1.0 + b.machine.crafts_since_clean / 40.0
	if rng.randf() < CONTAMINATION_CHANCE * b.def.contamination_risk * level * age:
		b.machine.contaminated = true
		alert.emit("Bacteria got into a %s! Click it and press Clean." % b.def.display_name.to_lower())


func _warn(kind: StringName, text: String) -> void:
	if not warned.has(kind):
		warned[kind] = true
		alert.emit(text)
