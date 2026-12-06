class_name ResearchDef
extends Resource
## Data definition of a technology: what it costs to research in labs and
## what it unlocks. One `.tres` per technology in `data/research/`.
## Buildings and recipes named in any technology's unlocks are locked until
## it's done; everything else is available from the start.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
## Technologies that must be done first (ResearchDefs; typed as Resource
## because a script can't name its own class in an exported array without
## leaking at exit).
@export var prerequisites: Array[Resource] = []
## Items the labs use up to research it (all of them, in total).
@export var cost: Array[ItemAmount] = []
## Lab-seconds of work for the whole technology (split over the items).
@export var time: float = 30.0
## Research points to buy it outright (0 = labs only).
@export var points: int = 0
## A contract that must be finished before this can be researched (ContractDef).
@export var needs_contract: Resource
@export var unlocks_buildings: Array[BuildingDef] = []
@export var unlocks_recipes: Array[RecipeDef] = []
## Items put in the farmer's pockets when it's done (e.g. a new crop's first
## seeds), however it was finished: in labs or bought with points.
@export var grants: Array[ItemAmount] = []


## How many items it costs in all.
func total_items() -> int:
	var n := 0
	for a in cost:
		n += a.amount
	return n
