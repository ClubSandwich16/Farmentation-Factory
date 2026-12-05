class_name AircraftDef
extends Resource
## One kind of plane: how much it carries, how fast it flies, what it takes
## to build and how it looks. An airstrip or airport builds the kind named by
## its `BuildingDef.aircraft`. One `.tres` each in `data/aircraft/`.

@export var id: StringName
@export var display_name: String
## Items it carries on one flight.
@export var capacity: int = 60
## Flying speed, in tiles per second.
@export var speed: float = 20.0
## What it takes to build one.
@export var build_cost: Array[ItemAmount] = []
## How long building one takes once the parts are all in, in seconds.
@export var build_seconds: float = 15.0
## How long a loaded plane waits on the ground before taking off, in seconds.
@export var wait_seconds: float = 20.0

@export_group("Look")
## Size relative to the small biplane (1.0).
@export var scale: float = 1.0
## Engines drawn: 1 (a propeller on the nose) or 2 (one on each wing).
@export var engines: int = 1
@export var body_color: Color = Color(0.93, 0.9, 0.82)
@export var wing_color: Color = Color(0.82, 0.28, 0.24)


## How many of `item` building one takes (0 if none).
func parts_of(item_id: StringName) -> int:
	for a in build_cost:
		if a.item and a.item.id == item_id:
			return a.amount
	return 0
