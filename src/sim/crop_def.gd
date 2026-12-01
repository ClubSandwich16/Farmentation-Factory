class_name CropDef
extends Resource
## Data definition of a crop: what you plant, how long it grows, what it
## gives. One `.tres` per crop in `data/crops/`.

@export var id: StringName
@export var display_name: String
## Item planted as seed (one per tile) and harvested back.
@export var item: ItemDef
## Game seconds from planting to ripe, on soil with ideal moisture.
@export var growth_time: float = 60.0
## Items harvested from one tile at 50% fertility and ideal moisture.
@export var base_yield: int = 3
## Fertility each harvest takes out of the soil (0..1).
@export var fertility_use: float = 0.06
## Moisture range the crop grows best in.
@export var ideal_moisture := Vector2(0.35, 0.7)
## Growth speed in each season: spring, summer, fall, winter (0 = dormant).
@export var season_growth := PackedFloat32Array([1.0, 1.2, 0.7, 0.0])
## Plant colours for each growth stage: sprout, young, maturing, ripe.
@export var stage_colors: Array[Color] = []
## Plant height on screen, as a fraction of a tile, when ripe.
@export var ripe_height: float = 0.6
