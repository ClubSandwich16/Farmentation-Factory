class_name ContractDef
extends Resource
## One delivery contract on the contract board: bring these items, get a
## reward. Contracts are taken in order. One `.tres` each in `data/contracts/`.

@export var id: StringName
@export var title: String
## One line of flavour shown on the board.
@export var description: String
@export var requirements: Array[ItemAmount] = []
## Items put in the farmer's pockets when it's done.
@export var rewards: Array[ItemAmount] = []
