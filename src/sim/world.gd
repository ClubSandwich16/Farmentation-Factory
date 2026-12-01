class_name World
extends RefCounted
## Everything that makes up one game world. Grows as systems land
## (belts, fields, the fixed tick); saves will serialise this object.

## Building data the player can choose from.
var catalog: BuildingCatalog
## Which buildings stand where.
var buildings := BuildingGrid.new()


func _init(p_catalog: BuildingCatalog = null) -> void:
	catalog = p_catalog if p_catalog else BuildingCatalog.load_default()
