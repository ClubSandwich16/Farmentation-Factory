class_name ThreatSystem
extends SimSystem
## Factory problems, scaled by `level` (0 = off) and by what you build:
##
## - **Pests** get into crops. The chance is higher where one crop is planted
##   all around (monoculture) and in summer, nil in winter. Pests spread to
##   neighbouring plants of the same crop. Infested plants grow slowly and
##   give half a harvest (CropSystem).
## - **Contamination**: after each craft, a wet-mill machine with a
##   contamination risk may get bacteria in; it's likelier the longer since
##   it was last cleaned. A contaminated machine stops until cleaned.
##
## A sprayer with water clears pests near it and keeps new ones away.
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

## Base chance per craft of contamination, times the building's risk.
const CONTAMINATION_CHANCE := 0.004

## 0 = no threats, 1 = normal (see the presets).
var level := OFF
## Each kind of threat can be switched off on its own.
var pests_on := true
var contamination_on := true

const LEVEL_NAMES: Array[String] = ["Off", "Cozy", "Normal", "Harsh"]
const LEVELS: Array[float] = [OFF, COZY, NORMAL, HARSH]
var rng := RandomNumberGenerator.new()
## Alerts already given (each kind once per game).
var warned: Dictionary[StringName, bool] = {}

var _crops: CropSystem
var _fields: FieldGrid
var _terrain: Terrain
var _grid: BuildingGrid
## Sprayers (rebuilt when buildings change).
var sprayers: Array[PlacedBuilding] = []
var _sprayers_dirty := true


func _init(crops: CropSystem, fields: FieldGrid, terrain: Terrain, machines: MachineSystem, grid: BuildingGrid) -> void:
	_crops = crops
	_fields = fields
	_terrain = terrain
	_grid = grid
	_grid.changed.connect(_mark_sprayers_dirty)
	rng.seed = hash(terrain.world_seed) ^ 0x5eed
	machines.crafted.connect(_on_crafted)


## True if threats are on.
func enabled() -> bool:
	return level > 0.0


## Sets the difficulty. Off clears every pest and contamination.
func set_level(v: float) -> void:
	level = maxf(0.0, v)
	if level <= 0.0:
		_clear_all()


## Switches one kind of threat on or off (&"pests", &"contamination"). Switching one off clears what it had done.
func set_kind(kind: StringName, on: bool) -> void:
	match kind:
		&"pests":
			pests_on = on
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
	for k in [&"pests", &"contamination"]:
		_clear(k)


func _clear(kind: StringName) -> void:
	match kind:
		&"pests":
			if not _crops.pests.is_empty():
				_crops.pests.clear()
				_crops.changed.emit()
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
	if _sprayers_dirty:
		_sprayers_dirty = false
		sprayers.clear()
		for b: PlacedBuilding in _grid.buildings.values():
			if b.def.fluid_role == &"sprayer":
				sprayers.append(b)
	if enabled() and pests_on and world.tick % PEST_EVERY == 0:
		_roll_pests(Calendar.season(world.tick))


## True if a working sprayer covers `tile`.
func sprayed(tile: Vector2i) -> bool:
	for b in sprayers:
		if b.phase == 1:
			var d := tile - b.origin
			if absi(d.x) <= b.def.defense_radius and absi(d.y) <= b.def.defense_radius:
				return true
	return false


func _mark_sprayers_dirty() -> void:
	_sprayers_dirty = true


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
