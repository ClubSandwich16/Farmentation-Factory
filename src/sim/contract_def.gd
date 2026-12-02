class_name ContractDef
extends Resource
## One delivery contract: bring these items, get a reward. Contracts form a
## tree: each opens once its `prerequisites` are done, and the player picks
## which open one to work on (contracts map, C). One `.tres` each in
## `data/contracts/`.

@export var id: StringName
@export var title: String
## One line of flavour shown on the map.
@export var description: String
@export var requirements: Array[ItemAmount] = []
## Items put in the farmer's pockets when it's done.
@export var rewards: Array[ItemAmount] = []
## Money and research points paid when it's done.
@export var reward_money: int = 0
@export var reward_points: int = 0
## Contracts that must be done before this one opens (ContractDef).
@export var prerequisites: Array[Resource] = []
## An upgrade for the farmer when it's done: &"reach" (+3 tiles), &"speed"
## (+20% walking), &"craft" (+50% hand crafting), &"gather" (+50% gathering).
@export var upgrade: StringName = &""


## A short description of the farmer upgrade, or "".
func upgrade_text() -> String:
	match upgrade:
		&"reach":
			return "Longer reach (+3 tiles)"
		&"speed":
			return "Faster walking (+20%)"
		&"craft":
			return "Faster hand crafting (+50%)"
		&"gather":
			return "Faster gathering (+50%)"
	return ""
