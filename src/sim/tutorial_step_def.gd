class_name TutorialStepDef
extends Resource
## One step of the tutorial: what to tell the player and what counts as done.
##
## `goal` says what is measured; `target` and `amount` say how much:
##   walk       — walk `amount` tiles from where the step started
##   fields     — have `amount` tilled field tiles
##   crops      — have `amount` crops growing
##   item       — hold `amount` of item `target` in your pockets
##   harvest    — harvest `amount` crop items after the step starts
##   building   — have `amount` buildings with id `target`
##   contracts  — have finished `amount` contracts
##   end        — the last card; only the player closes it

@export var id: StringName
@export var title: String
@export_multiline var text: String
@export var goal: StringName = &"end"
@export var target: StringName
@export var amount: int = 1
