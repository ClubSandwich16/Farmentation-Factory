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
## (+20% walking), &"craft" (+50% hand crafting), &"gather" (+50% gathering),
## &"pockets" (+10 inventory slots).
@export var upgrade: StringName = &""
## How the goods must arrive: &"local" (from your pockets or a contract board),
## &"truck" (unloaded by a truck at a town's freight depot) or &"train"
## (unloaded from a train standing at a town's goods yard) or &"sea" (carried
## by your ships from a shipyard to the town's quay on the coast) or &"air"
## (flown by your planes from an airstrip to the town's airfield).
@export var route: StringName = &"local"
## Where a truck, train, sea or air contract's buyer is (TownDef): its freight
## depot, goods yard, quay or airfield stands there.
@export var town: Resource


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
		&"pockets":
			return "Bigger pockets (+10 slots)"
	return ""


## How the goods must arrive, in words.
func route_text() -> String:
	match route:
		&"truck":
			return "By truck to %s's freight depot" % (town as TownDef).display_name if town else "By truck"
		&"train":
			return "By train to %s's goods yard" % (town as TownDef).display_name if town else "By train"
		&"sea":
			return "By ship to %s's quay" % (town as TownDef).display_name if town else "By ship"
		&"air":
			return "By plane to %s's airfield" % (town as TownDef).display_name if town else "By plane"
	return "By hand or a contract board"
