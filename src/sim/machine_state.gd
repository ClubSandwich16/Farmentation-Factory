class_name MachineState
extends RefCounted
## What a crafting machine holds: input slots for ingredients, output slots
## for products, and how far the current craft has got.

const INPUT_SLOTS := 4
const OUTPUT_SLOTS := 4

var input := Inventory.new(INPUT_SLOTS)
var output := Inventory.new(OUTPUT_SLOTS)
## The recipe it runs (from the building's setting), or null.
var recipe: RecipeDef
## True while a craft is under way (ingredients already used).
var crafting := false
## Fluid ingredient waiting inside (of the recipe's fluid input).
var fluid_in := 0.0
## Fluid product waiting to be piped out (of the recipe's fluid output).
var fluid_out := 0.0
## Liquid co-product waiting to be piped out of the left side.
var fluid_side := 0.0
## Second fluid ingredient waiting inside (it came in by the right side).
var fluid_in2 := 0.0
## How busy it has been lately: 0 (idle) to 1 (working every tick), a moving
## average over roughly the last half minute. Not saved.
var busy := 0.0
## Ticks in a row it has stood still (0 while it works). Not saved.
var idle_ticks := 0
## True when bacteria have got in: the machine stops until it's cleaned.
var contaminated := false
## Crafts finished since it was last cleaned (contamination gets likelier).
var crafts_since_clean := 0
## Progress of the current craft, in units of 1/1000 tick so slow
## machines (speed below 1) still count exactly.
var progress := 0


## Fraction 0..1 of the current craft done.
func fraction(speed: float) -> float:
	if not crafting or recipe == null:
		return 0.0
	return clampf(progress / (recipe.ticks() * 1000.0), 0.0, 1.0)
