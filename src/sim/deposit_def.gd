class_name DepositDef
extends Resource
## Data definition of a natural resource deposit on the land (trees, stone,
## clay): which item it gives when gathered and how it reads in the game.
## One `.tres` per deposit in `data/deposits/`. Where deposits appear is up
## to world generation (Terrain); `kind` ties the two together.

@export var id: StringName
@export var display_name: String
## Which Terrain.Deposit this describes (1 = trees, 2 = stone, 3 = clay).
@export var kind: int = 1
## Item one gather gives.
@export var item: ItemDef
## Verb shown on the hover card, e.g. "Chop", "Dig".
@export var verb: String = "Gather"
## Game seconds of work to gather one item by hand.
@export var gather_time: float = 0.5
