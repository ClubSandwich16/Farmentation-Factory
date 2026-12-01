class_name FluidAmount
extends Resource
## An amount of one fluid, as used in recipe inputs and outputs.

@export var fluid: FluidDef
@export var amount: float = 10.0


## Short text like "30 Water".
func describe() -> String:
	return "%s %s" % [str(snappedf(amount, 0.1)), fluid.display_name if fluid else "?"]
