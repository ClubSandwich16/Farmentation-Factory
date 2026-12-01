extends Node2D
## Root of the game scene: creates the World, hands it to the views, and
## handles quick save / quick load.

@onready var _buildings_view: BuildingsView = $Buildings
@onready var _build: BuildController = $BuildController
@onready var _toolbar: BuildToolbar = $UI/BuildToolbar
@onready var _runner: SimRunner = $SimRunner
@onready var _info: BuildingInfo = $UI/BuildingInfo
@onready var _toast: Toast = $UI/Toast
@onready var _belt_view: BeltView = $Belts
@onready var _test_items: TestItemTool = $TestItemTool
@onready var _inserter_view: InserterView = $Inserters

## The running game world (simulation state).
var world: World


func _ready() -> void:
	world = World.new()
	_buildings_view.setup(world)
	_build.setup(world)
	_toolbar.setup(world.data)
	_runner.setup(world)
	_info.setup(world)
	_belt_view.setup(world, _runner)
	_test_items.setup(world)
	_inserter_view.setup(world, _runner)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("game_save"):
		quick_save()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("game_load"):
		quick_load()
		get_viewport().set_input_as_handled()


## Saves the world to the quick-save slot and says so.
func quick_save() -> void:
	var err := SaveGame.save_file(world)
	if err == OK:
		_toast.say("Game saved  (%d buildings)" % world.buildings.count())
	else:
		_toast.say("Could not save: %s" % error_string(err), true)


## Loads the quick-save slot into the world and says so.
func quick_load() -> void:
	var report := SaveGame.load_file(world)
	if not report.ok:
		_toast.say("Could not load: %s" % report.error, true)
		return
	for w in report.warnings:
		push_warning(w)
	var msg := "Game loaded  (%d buildings)" % world.buildings.count()
	if not report.warnings.is_empty():
		msg += "  ·  %d skipped" % report.warnings.size()
	_toast.say(msg, not report.warnings.is_empty())
