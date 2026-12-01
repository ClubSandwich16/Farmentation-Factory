class_name RecipeDef
extends Resource
## Data definition of one recipe: inputs in, outputs out, after some time,
## in any building whose crafting categories include `category`.
## One `.tres` per recipe in `data/recipes/`.

## Stable id, e.g. &"mill_wheat".
@export var id: StringName
## Name shown to the player.
@export var display_name: String
## Which kind of building runs it, e.g. &"milling". See BuildingDef.crafting_categories.
@export var category: StringName
## Seconds of game time for one craft at normal speed.
@export var time: float = 1.0
## True if the player can also craft it by hand (slower than a building).
@export var by_hand: bool = false
@export var inputs: Array[ItemAmount] = []
## More than one output = co-products, which are always made together.
@export var outputs: Array[ItemAmount] = []


## Craft time in simulation ticks (rounded up, at least 1).
func ticks() -> int:
	return maxi(1, ceili(time * SimClock.TICK_RATE - 0.0001))


## One-line summary like "4 Wheat → 3 Flour + 1 Bran (2 s)".
func describe() -> String:
	var ins := PackedStringArray()
	for a in inputs:
		ins.append(a.describe())
	var outs := PackedStringArray()
	for a in outputs:
		outs.append(a.describe())
	return "%s → %s (%s s)" % [" + ".join(ins), " + ".join(outs), str(snappedf(time, 0.1))]
