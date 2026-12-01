class_name BuildingCatalog
extends Resource
## The list of buildings the player can build, in toolbar order.
##
## Lives in `data/buildings/catalog.tres`. Add a building by making its
## BuildingDef `.tres` and appending it here.

const DEFAULT_PATH := "res://data/buildings/catalog.tres"

@export var buildings: Array[BuildingDef] = []


## Loads the game's catalog from `data/`.
static func load_default() -> BuildingCatalog:
	return load(DEFAULT_PATH) as BuildingCatalog


## The definition with this id, or null.
func find(id: StringName) -> BuildingDef:
	for def in buildings:
		if def.id == id:
			return def
	return null
