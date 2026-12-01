extends Node2D
## Root of the game scene: creates the World and hands it to the views.

@onready var _buildings_view: BuildingsView = $Buildings
@onready var _build: BuildController = $BuildController
@onready var _toolbar: BuildToolbar = $UI/BuildToolbar
@onready var _runner: SimRunner = $SimRunner
@onready var _info: BuildingInfo = $UI/BuildingInfo

## The running game world (simulation state).
var world: World


func _ready() -> void:
	world = World.new()
	_buildings_view.setup(world.buildings)
	_build.setup(world)
	_toolbar.setup(world.data)
	_runner.setup(world)
	_info.setup(world)
