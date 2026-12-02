class_name TownDef
extends Resource
## A place out in the world that buys your goods. Its freight depot appears on
## the land `distance` tiles from the farm (in a direction picked from the
## world seed) once one of its contracts opens. One `.tres` each in
## `data/towns/`; contracts name their town (ContractDef.town).

@export var id: StringName
@export var display_name: String
## One line of flavour shown on the contracts map.
@export var description: String
## Roughly how far from the farm (tile 0, 0), in tiles.
@export var distance: int = 40
