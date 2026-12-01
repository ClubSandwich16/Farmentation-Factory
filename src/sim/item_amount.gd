class_name ItemAmount
extends Resource
## A number of one item, as used in recipe inputs and outputs.

@export var item: ItemDef
@export var amount: int = 1


## Short text like "3 Flour".
func describe() -> String:
	return "%d %s" % [amount, item.display_name if item else "?"]
