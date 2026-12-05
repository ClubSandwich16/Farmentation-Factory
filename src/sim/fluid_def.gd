class_name FluidDef
extends Resource
## Data definition of a fluid (water now; steepwater, syrups and ethanol
## later). One `.tres` per fluid in `data/fluids/`.

@export var id: StringName
@export var display_name: String
## Colour of the fluid in pipes and tanks.
@export var color: Color = Color(0.3, 0.55, 0.9)
## Money one unit fetches at an oil buyer (0: nobody buys it).
@export var value: float = 0.0
## A gas: a machine lets it off into the air when its outlet isn't piped,
## instead of stopping (CO2 from fermenters).
@export var vents: bool = false
