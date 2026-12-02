class_name AchievementDef
extends Resource
## An achievement: unlocked when WorldStats `goal` (with `target`) reaches
## `amount`. `id` is also the API name used on Steam.

@export var id: StringName
@export var title: String
@export var description: String
@export var goal: StringName
@export var target: StringName
@export var amount: int = 1
