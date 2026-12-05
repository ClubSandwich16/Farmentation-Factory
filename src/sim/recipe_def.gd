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
## Fluid ingredient (at most one), piped into the machine's back.
@export var fluid_inputs: Array[FluidAmount] = []
## Fluid product (at most one), piped out of the machine's front.
@export var fluid_outputs: Array[FluidAmount] = []


## The fluid ingredient, or null.
func fluid_in() -> FluidAmount:
	return fluid_inputs[0] if not fluid_inputs.is_empty() else null


## The fluid product, or null.
func fluid_out() -> FluidAmount:
	return fluid_outputs[0] if not fluid_outputs.is_empty() else null


## The second fluid ingredient (steam, wash water), or null. It comes in by
## the machine's right side (see BuildingDef.side_fluid_in).
func fluid_side_in() -> FluidAmount:
	return fluid_inputs[1] if fluid_inputs.size() > 1 else null


## The second fluid product (a liquid co-product), or null. It leaves by the
## machine's left side (see BuildingDef.side_fluid_port).
func fluid_side_out() -> FluidAmount:
	return fluid_outputs[1] if fluid_outputs.size() > 1 else null


## Craft time in simulation ticks (rounded up, at least 1).
func ticks() -> int:
	return maxi(1, ceili(time * SimClock.TICK_RATE - 0.0001))


## One-line summary like "4 Wheat → 3 Flour + 1 Bran (2 s)".
func describe() -> String:
	var ins := PackedStringArray()
	for a in inputs:
		ins.append(a.describe())
	for f in fluid_inputs:
		ins.append(f.describe())
	var outs := PackedStringArray()
	for a in outputs:
		outs.append(a.describe())
	for f in fluid_outputs:
		outs.append(f.describe())
	return "%s → %s (%s s)" % [" + ".join(ins), " + ".join(outs), str(snappedf(time, 0.1))]
