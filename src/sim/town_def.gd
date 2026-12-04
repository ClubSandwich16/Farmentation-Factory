class_name TownDef
extends Resource
## A place out in the world that buys your goods. Its freight depot or goods
## yard appears on the land `distance` tiles from the farm (in a direction
## picked from the world seed) once one of its contracts opens. A town across
## the sea (`port` set) has nothing on your map: ships sail to it from its
## port's quay. One `.tres` each in `data/towns/`; contracts name their town
## (ContractDef.town).

@export var id: StringName
@export var display_name: String
## One line of flavour shown on the contracts map.
@export var description: String
## Roughly how far from the farm (tile 0, 0), in tiles.
@export var distance: int = 40
## For a town across the sea: the harbour town (TownDef) whose quay ships
## sail from to reach it. Leave empty for towns on your side of the water.
@export var port: Resource
## How long a ship takes to sail there from its port (one way), in seconds.
@export var voyage_seconds: float = 45.0


## True if this town is across the sea (reached by ship from `port`).
func is_overseas() -> bool:
	return port != null
