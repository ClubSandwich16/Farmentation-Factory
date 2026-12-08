class_name ItemDef
extends Resource
## Data definition of one kind of item (grain, flour, plank...).
## One `.tres` per item in `data/items/`.

## Stable id used in saves and recipes, e.g. &"flour".
@export var id: StringName
## Name shown to the player.
@export var display_name: String
## What a market stall pays for one.
@export var value: int = 0
## How many fit in one inventory slot.
@export var stack_size: int = 50
## Colour used for the item's icon on belts and in menus.
@export var color: Color = Color.WHITE
## Icon shape drawn in the item's colour (see ItemIcons): &"cob", &"ear",
## &"sack", &"loaf", &"plank", &"log", &"rock", &"brick", &"lump", &"tools",
## &"powder", &"kernel", &"strands", &"pellets", &"blob", &"beast" (a live
## animal), &"bird", &"cut" (a steak), &"drumstick". Empty: a plain disc.
@export var icon: StringName = &""
