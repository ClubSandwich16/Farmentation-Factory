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
@onready var _items_view: ItemsView = $Items
@onready var _field_view: FieldView = $Fields
@onready var _soil: SoilOverlay = $SoilOverlay
@onready var _crop_view: CropView = $Crops
@onready var _pockets: PocketsHud = $UI/PocketsHud
@onready var _day_night: DayNight = $DayNight
@onready var _machine_view: MachineView = $Machines
@onready var _cart_view: FieldToolView = $Carts
@onready var _panel: InfoPanel = $UI/InfoPanel
@onready var _goal: GoalHud = $UI/GoalHud
@onready var _ground: GroundView = $Ground
@onready var _deposits: DepositView = $Deposits
@onready var _player_view: PlayerView = $Player
@onready var _camera: CameraController = $Camera
@onready var _crafting: CraftingPanel = $UI/CraftingPanel
@onready var _minimap: Minimap = $UI/Minimap
@onready var _fluid_view: FluidView = $FluidView
@onready var _truck_view: TruckView = $Trucks
@onready var _train_view: TrainView = $Trains
@onready var _train_panel: TrainPanel = $UI/TrainPanel
@onready var _research_panel: ResearchPanel = $UI/ResearchPanel
@onready var _threat_view: ThreatView = $Threats
@onready var _settings: SettingsPanel = $UI/SettingsPanel
var _sound: SoundBoard
var _steam: SteamBridge
var _contracts_panel: ContractsPanel
var _stats_panel: StatsPanel
var _recipes: RecipeBrowser
var _stopped_panel: StoppedPanel
var _stopped_button: Button
var _stopped_clock := 0.0

## The running game world (simulation state).
var world: World


func _ready() -> void:
	# Every new game gets fresh land (or the seed chosen in the menu); a
	# loaded save brings back its own seed.
	var land_seed := GameLaunch.seed_value if GameLaunch.seed_value >= 0 else randi() % 1_000_000
	world = World.new(null, land_seed)
	_ground.setup(world.terrain)
	_deposits.setup(world.terrain)
	world.gathering.stopped.connect(func(reason: String) -> void: _toast.say(reason, true))
	_player_view.setup(world, _build)
	_camera.follow = world.player
	_camera.snap_to_player()
	_crafting.setup(world)
	_minimap.setup(world, _ground, _camera)
	_fluid_view.setup(world)
	_truck_view.setup(world)
	var town_view := TownView.new()
	add_child(town_view)
	move_child(town_view, _truck_view.get_index())
	town_view.setup(world)
	var ship_view := ShipView.new()
	add_child(ship_view)
	move_child(ship_view, _truck_view.get_index())
	ship_view.setup(world)
	world.shipping.launched.connect(func(_yard: PlacedBuilding) -> void:
		_toast.say("A ship is launched at your shipyard"))
	world.shipping.sailed.connect(func(_yard: PlacedBuilding, to: TownDef) -> void:
		_toast.say("A ship has sailed for %s" % to.display_name))
	world.shipping.arrived.connect(func(to: TownDef, n: int) -> void:
		_toast.say("A ship reached %s: the buyer took %d item(s)" % [to.display_name, n]))
	var plane_view := PlaneView.new()
	add_child(plane_view)
	plane_view.setup(world)
	world.air.rolled_out.connect(func(base: PlacedBuilding, p: AirSystem.Aircraft) -> void:
		_toast.say("A new %s rolls out at your %s" % [p.def.display_name.to_lower(), base.def.display_name.to_lower()]))
	world.air.took_off.connect(func(_strip: PlacedBuilding, to: TownDef) -> void:
		_toast.say("A plane has taken off for %s" % to.display_name))
	world.air.landed.connect(func(to: TownDef, n: int) -> void:
		_toast.say("A plane landed at %s: the buyer took %d item(s)" % [to.display_name, n]))
	world.towns.town_appeared.connect(func(t: TownDef) -> void:
		var d := world.towns.anchor_of(t).origin
		_toast.say("%s wants to buy: its %s is %d tiles %s (M for the map)" % [t.display_name, world.towns.terminal_word(t), roundi(Vector2(d).length()), TownSystem.direction_word(d)]))
	_train_view.setup(world)
	_research_panel.setup(world)
	_threat_view.setup(world)
	# New games use the difficulty chosen in the menu (normal by default).
	world.threats.level = GameLaunch.difficulty
	if not GameLaunch.tutorial:
		world.tutorial.skip()
	world.threats.alert.connect(func(text: String) -> void: _toast.say(text, true))
	_sound = SoundBoard.new()
	add_child(_sound)
	_settings.setup(world, _sound)
	_build.sound.connect(_sound.play)
	_toast.warned.connect(_sound.play.bind(&"warn"))
	world.gathering.gathered.connect(func(_t: Vector2i, item: ItemDef) -> void:
		_sound.play(&"chop" if item.id == &"log" else &"dig"))
	world.player.crafted.connect(func(_r: RecipeDef) -> void: _sound.play(&"craft"))
	world.research.researched.connect(func(_r: ResearchDef) -> void: _sound.play(&"research"))
	world.contracts.completed.connect(func(_c: ContractDef) -> void: _sound.play(&"contract"))
	world.air.took_off.connect(func(_b: PlacedBuilding, _t: TownDef) -> void: _sound.play(&"takeoff"))
	world.air.landed.connect(func(_t: TownDef, _n: int) -> void: _sound.play(&"landing"))
	# A ⚙ button under the minimap opens the settings.
	var gear := Button.new()
	gear.text = "⚙ Settings (F1)"
	gear.focus_mode = Control.FOCUS_NONE
	gear.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	gear.offset_left = -16 - 140
	gear.offset_right = -16
	gear.offset_top = 252
	gear.offset_bottom = 282
	gear.pressed.connect(_settings.toggle)
	$UI.add_child(gear)
	_build.locked.connect(func(def: BuildingDef, needs: ResearchDef) -> void:
		_toast.say("%s needs research: %s (press T)" % [def.display_name, needs.display_name], true))
	world.research.researched.connect(func(r: ResearchDef) -> void:
		var gives := PackedStringArray()
		for a in r.grants:
			gives.append("%d %s" % [a.amount, a.item.display_name])
		_toast.say("Research done: %s" % r.display_name + ("" if gives.is_empty() else " · in your pockets: " + ", ".join(gives)))
		_toolbar.refresh())
	_train_panel.setup(world)
	_build.train_clicked.connect(_train_panel.open)
	_build.building_clicked.connect(func(b: PlacedBuilding) -> void:
		if b:
			_train_panel.close_panel())
	_build.cant_afford.connect(func(price: int) -> void: _toast.say("Not enough money: it costs $%d, you have $%d. Contracts (C) and market stalls pay." % [price, world.economy.money], true))
	_build.crank_too_far.connect(func() -> void: _toast.say("Stand right next to it to crank (G)", true))
	_build.notice.connect(_toast.say)
	_build.out_of_reach.connect(func() -> void: _toast.say("Too far away: walk closer (WASD)", true))
	world.player.crafted.connect(func(r: RecipeDef) -> void: _toast.say("Crafted: %s" % r.display_name))
	_buildings_view.setup(world)
	var power_view := PowerView.new()
	add_child(power_view)
	move_child(power_view, _buildings_view.get_index() + 1)
	power_view.setup(world)
	_build.setup(world)
	_toolbar.research = world.research
	_toolbar.setup(world.data)
	_runner.setup(world)
	_info.setup(world)
	_belt_view.setup(world, _runner)
	_test_items.setup(world)
	_inserter_view.setup(world, _runner)
	_items_view.setup(world)
	_field_view.setup(world.fields)
	_soil.setup(world.fields)
	_crop_view.setup(world.crops)
	_pockets.setup(world)
	_day_night.setup(_runner)
	_machine_view.setup(world)
	_cart_view.setup(world)
	_panel.setup(world)
	_info.panel = _panel
	_pockets.panel = _panel
	_goal.setup(world)
	world.contracts.completed.connect(_on_contract_completed)
	_build.building_clicked.connect(_panel.open)
	_build.selection_changed.connect(func(_d: BuildingDef) -> void: _panel.close_panel())
	_info.soil = _soil
	_steam = SteamBridge.new()
	add_child(_steam)
	AchievementStore.load_into(world.achievements, _steam)
	world.achievements.earned.connect(_on_achievement)
	_contracts_panel = ContractsPanel.new()
	$UI.add_child(_contracts_panel)
	_contracts_panel.setup(world)
	_stats_panel = StatsPanel.new()
	$UI.add_child(_stats_panel)
	_stats_panel.setup(world)
	_recipes = RecipeBrowser.new()
	$UI.add_child(_recipes)
	_recipes.setup(world)
	_stopped_panel = StoppedPanel.new()
	$UI.add_child(_stopped_panel)
	_stopped_panel.setup(world)
	_stopped_panel.show_requested.connect(_show_machine)
	# Under the ⚙ button: how many machines are stopped, when any are.
	_stopped_button = Button.new()
	_stopped_button.focus_mode = Control.FOCUS_NONE
	_stopped_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_stopped_button.offset_left = -16 - 140
	_stopped_button.offset_right = -16
	_stopped_button.offset_top = 288
	_stopped_button.offset_bottom = 318
	_stopped_button.tooltip_text = "Machines that stood still for a few seconds, and why"
	_stopped_button.pressed.connect(_stopped_panel.toggle)
	_stopped_button.hide()
	$UI.add_child(_stopped_button)
	var ach_panel := AchievementsPanel.new()
	$UI.add_child(ach_panel)
	ach_panel.setup(world)
	_settings.achievements_requested.connect(ach_panel.open)
	var tutorial := TutorialPanel.new()
	$UI.add_child(tutorial)
	tutorial.setup(world)
	tutorial.avoid = [_crafting]
	world.tutorial.changed.connect(func() -> void:
		if world.tutorial.active and world.tutorial.index > 0:
			_sound.play(&"craft"))
	if GameLaunch.load_save:
		GameLaunch.load_save = false
		quick_load.call_deferred()
	if not GameLaunch.started:
		_open_menu()


func _on_achievement(a: AchievementDef) -> void:
	AchievementStore.record(a, _steam)
	_toast.say("Achievement: %s — %s" % [a.title, a.description])
	_sound.play(&"research")


## Shows the title screen over the world (paused, HUD hidden).
func _open_menu() -> void:
	_runner.clock.paused = true
	for c in $UI.get_children():
		if c is CanvasItem and c != _settings:
			(c as CanvasItem).hide()
	_camera.zoom = Vector2(0.6, 0.6)
	var menu := MainMenu.new()
	menu.settings_requested.connect(func() -> void:
		_settings.show()
		_settings.move_to_front())
	$UI.add_child(menu)


func _process(delta: float) -> void:
	# WASD / arrows walk the farmer (the sim moves them on its next ticks).
	world.player.move_input = Input.get_vector("pan_left", "pan_right", "pan_up", "pan_down")
	_stopped_clock += delta
	if _stopped_clock >= 1.0:
		_stopped_clock = 0.0
		var n := MachineReport.count_stopped(world)
		_stopped_button.text = "⚠ %d stopped (X)" % n
		# Hidden with the rest of the HUD while the title screen is up.
		_stopped_button.visible = n > 0 and _toolbar.visible


## Moves the camera to machine `b` and rings it.
func _show_machine(b: PlacedBuilding) -> void:
	_camera.free_look = true
	_camera.position = TileGrid.tile_to_world(b.origin) + Vector2(b.size()) * TileGrid.TILE_SIZE * 0.5
	_machine_view.flash(b)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("craft_menu"):
		_crafting.toggle()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("settings_menu"):
		_settings.toggle()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("research_menu"):
		_research_panel.toggle()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("map_toggle"):
		_minimap.toggle_size()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("game_save"):
		quick_save()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("game_load"):
		quick_load()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("soil_overlay"):
		_toast.say("Soil overlay: %s" % _soil.cycle())
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
			and (event as InputEventKey).physical_keycode == KEY_C and not (event as InputEventKey).is_command_or_control_pressed():
		_contracts_panel.toggle()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
			and (event as InputEventKey).physical_keycode == KEY_L and not (event as InputEventKey).is_command_or_control_pressed():
		_stats_panel.toggle()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
			and (event as InputEventKey).physical_keycode == KEY_B and not (event as InputEventKey).is_command_or_control_pressed() \
			and not (_recipes.visible and _recipes.get_viewport().gui_get_focus_owner() is LineEdit):
		_recipes.toggle()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
			and (event as InputEventKey).physical_keycode == KEY_X and not (event as InputEventKey).is_command_or_control_pressed() \
			and not (_recipes.visible and _recipes.get_viewport().gui_get_focus_owner() is LineEdit):
		_stopped_panel.toggle()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("stress_test"):
		stress_test()
		get_viewport().set_input_as_handled()


func _on_contract_completed(c: ContractDef) -> void:
	var rew := PackedStringArray()
	for r in c.rewards:
		rew.append(r.describe())
	_toast.say("Contract done: %s!  Reward: %s" % [c.title, ", ".join(rew)])


## Saves the world to the quick-save slot and says so.
func quick_save() -> void:
	var err := SaveGame.save_file(world)
	if err == OK:
		_toast.say("Game saved  (%d buildings)" % world.buildings.count())
	else:
		_toast.say("Could not save: %s" % error_string(err), true)


## Builds the belt stress test (loops packed with 10,000+ items) just below
## and right of the screen centre, and says how many items it added.
func stress_test() -> void:
	var at := TileGrid.world_to_tile(get_viewport().get_camera_2d().get_screen_center_position())
	# Stand clear of the loops so the farmer isn't boxed in.
	world.player.teleport(TileGrid.tile_center(at + Vector2i(-24, -60)))
	var added := StressLayout.build(world, at + Vector2i(-20, -60))
	_toast.say("Stress test: %d items on belts. Zoom out to see it all." % added)


## Loads the quick-save slot into the world and says so.
func quick_load() -> void:
	var report := SaveGame.load_file(world)
	if not report.ok:
		_toast.say("Could not load: %s" % report.error, true)
		return
	for w in report.warnings:
		push_warning(w)
	_camera.snap_to_player()
	_toolbar.refresh()
	var msg := "Game loaded  (%d buildings)" % world.buildings.count()
	if not report.warnings.is_empty():
		msg += "  ·  %d skipped" % report.warnings.size()
	_toast.say(msg, not report.warnings.is_empty())
