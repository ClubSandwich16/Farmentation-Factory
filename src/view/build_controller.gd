class_name BuildController
extends Node2D
## Build mode: turns mouse and keys into place/remove requests on the
## BuildingGrid, and draws the ghost preview. The placement rules themselves
## live in the sim (BuildingGrid.can_place); this node only asks.
##
## Controls: 1-9 pick a building, H the hoe, R rotate (Shift+R back), left
## click/drag place (or till with the hoe), right click remove a building or
## field (right drag still pans), Q or Esc put it away. With nothing in hand,
## hold the left button on trees, stone or clay to gather them.
##
## Copy and paste (nothing in hand): Q over a building picks up the same
## building, facing and setting (the pipette); Shift+right-click copies a
## building's setting and Shift+left-click (or drag) pastes it onto others.
## BuildingSettings in the sim decides what can be pasted where.

## Emitted when the chosen building changes; `def` is null when none.
## Emitted when the player tries to crank a machine from too far away.
signal crank_too_far
## Emitted when there isn't money to build what was clicked.
signal cant_afford(price: int)
signal selection_changed(def: BuildingDef)
## Emitted when the hoe is picked up or put away.
signal hoe_changed(active: bool)
## Emitted when a building (or empty ground: null) is clicked with nothing in hand.
signal building_clicked(b: PlacedBuilding)
## Emitted when the planter is picked up, put away, or switches crop.
signal planter_changed(crop: CropDef)
## Emitted for a sound effect to play (see SoundBoard.play).
signal sound(name: StringName)
## Emitted when a hand action is tried on a tile the farmer can't reach.
signal out_of_reach
## Emitted when a building that needs research is picked.
signal locked(def: BuildingDef, needs: ResearchDef)
## Emitted when a train is clicked with nothing in hand.
signal train_clicked(t: TrainSystem.Train)
## A line for the player about copy and paste (`bad` for a warning).
signal notice(text: String, bad: bool)

const GHOST_OK := Color(0.8, 1.0, 0.8, 0.7)
const GHOST_BLOCKED := Color(1.0, 0.45, 0.4, 0.6)
const OUTLINE_OK := Color(1, 1, 1, 0.85)
const OUTLINE_BLOCKED := Color(1.0, 0.35, 0.3, 0.9)
const HOVER_OUTLINE := Color(1, 1, 1, 0.6)
const HOE_OK := Color(0.55, 0.38, 0.22, 0.6)
const TUNNEL := Color(1.0, 0.85, 0.4, 0.45)
const TUNNEL_PREVIEW := Color(0.6, 1.0, 0.6, 0.8)
## A right click that moves less than this (screen px) removes; more is a pan.
const CLICK_SLOP := 6.0
## How close (tiles from its middle) the farmer must stand to crank a machine.
const CRANK_REACH := 2.5
## Seconds between items picked off a belt while F is held.
const PICKUP_EVERY := 0.12
const PASTE_OK := Color(0.45, 1.0, 0.5, 0.95)
const PASTE_NO := Color(1.0, 0.4, 0.35, 0.9)

var selected: BuildingDef = null
var facing := Facing.NORTH
var _pickup_wait := 0.0
var _crank_warned := false
## What number keys 1-9 pick: the building menu's current tab.
var quick_list: Array[BuildingDef] = []
## True while the hoe is in hand (tills fields instead of building).
var hoe := false
## The crop being planted while the planter is in hand, else null.
var planter: CropDef = null
## True while dragging to harvest ripe crops.
var _harvesting := false
## True while holding the mouse down to gather trees, stone or clay.
var _gathering := false

var _world: World
var _cursor_tile := Vector2i.ZERO
var _painting := false
var _last_painted := Vector2i(1 << 30, 1 << 30)
## The belt placed most recently in this drag, so it can turn to follow the drag.
var _drag_belt: PlacedBuilding = null
var _right_press_pos: Variant = null
## The setting copied with Shift+right-click, pasted with Shift+left-click.
var clip: BuildingSettings = null
## The setting picked up with the pipette (Q): new buildings get it.
var _pipette: BuildingSettings = null
## True while Shift+left-dragging to paste the clip.
var _pasting := false
## Buildings pasted onto in this drag (uid -> true), so each counts once.
var _pasted: Dictionary[int, bool] = {}
## How many buildings this drag changed, and whether one refused.
var _paste_count := 0
var _paste_refused := false


## Connects build mode to a world.
func setup(world: World) -> void:
	_world = world
	_world.buildings.changed.connect(queue_redraw)
	_world.fields.changed.connect(queue_redraw)


## Picks the building at toolbar slot `index` (0-based); picking the same one again puts it away.
func select_index(index: int) -> void:
	if _world == null or index < 0 or index >= quick_list.size():
		return
	var def := quick_list[index]
	if def != selected and not _world.research.is_building_unlocked(def):
		locked.emit(def, _world.research.gate_of_building(def))
		return
	select(null if def == selected else def)


## Picks a building to place, or null to leave build mode.
func select(def: BuildingDef) -> void:
	if def == selected:
		return
	if def != null:
		set_hoe(false)
		set_planter(null)
	_pipette = null
	selected = def
	_painting = false
	selection_changed.emit(selected)
	queue_redraw()


## Picks up (true) or puts away (false) the hoe.
func set_hoe(active: bool) -> void:
	if active == hoe:
		return
	if active:
		select(null)
		set_planter(null)
	hoe = active
	_painting = false
	hoe_changed.emit(hoe)
	queue_redraw()


## Picks up the planter with `crop` (null puts it away).
func set_planter(crop: CropDef) -> void:
	if crop == planter:
		return
	if crop != null:
		select(null)
		set_hoe(false)
	planter = crop
	_painting = false
	planter_changed.emit(planter)
	queue_redraw()


## Picks up the planter, or switches to the next crop if already holding it.
func next_crop() -> void:
	var crops := _world.data.crops
	if crops.is_empty():
		return
	var i := crops.find(planter)
	set_planter(crops[(i + 1) % crops.size()])


## Top-left tile the ghost covers right now.
func ghost_origin() -> Vector2i:
	return BuildingGrid.origin_for_cursor(_cursor_tile, selected.footprint(_ghost_facing()))


func _ghost_facing() -> int:
	return facing if selected and selected.rotatable else Facing.NORTH


func _process(delta: float) -> void:
	_pick_up_from_belt(delta)
	_crank()
	var tile := TileGrid.world_to_tile(get_global_mouse_position())
	if tile != _cursor_tile:
		_cursor_tile = tile
		if _harvesting and _reach():
			if _world.crops.harvest(_cursor_tile, _world.pockets) > 0:
				sound.emit(&"pick")
		if _gathering:
			_world.gathering.start(_world, _cursor_tile)
		if _pasting:
			_paste_at_cursor()
		if _painting:
			if hoe:
				if _reach():
					_world.till(_cursor_tile)
			elif planter:
				if _reach():
					_world.crops.plant(_cursor_tile, planter, _world.pockets)
			else:
				_try_place()
	# One ghost is cheap to draw, and outline widths follow the camera zoom.
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _world == null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.keycode >= KEY_1 and key.keycode <= KEY_9:
			select_index(key.keycode - KEY_1)
			get_viewport().set_input_as_handled()
			return
		if key.keycode == KEY_0:
			select_index(9)  # 0 picks the tenth, as on the keyboard row.
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("tool_plant"):
		next_crop()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("build_rotate") and planter:
		next_crop()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("build_rotate") and selected == null and not hoe:
		# Nothing in hand: R turns the building under the cursor.
		var steps0 := -1 if (event as InputEventKey).shift_pressed else 1
		var under := _world.buildings.building_at(_cursor_tile)
		if under and under.def.rotatable and under.def.size == Vector2i.ONE:
			if not _reach():
				out_of_reach.emit()
			elif _world.buildings.set_facing(under, Facing.turn(under.facing, steps0)):
				sound.emit(&"place")
				queue_redraw()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("build_rotate"):
		var steps := -1 if (event as InputEventKey).shift_pressed else 1
		facing = Facing.turn(facing, steps)
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("tool_hoe"):
		set_hoe(not hoe)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("build_clear") and not (selected or hoe or planter) \
			and (event as InputEventKey).physical_keycode != KEY_ESCAPE and _pipette_pick():
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("build_clear") and (selected or hoe or planter):
		select(null)
		set_hoe(false)
		set_planter(null)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		_on_mouse_button(event as InputEventMouseButton)


func _on_mouse_button(mb: InputEventMouseButton) -> void:
	if mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed and mb.shift_pressed and clip and selected == null and not hoe and not planter:
			# Nothing in hand: Shift+click or drag pastes the copied setting.
			_pasting = true
			_pasted.clear()
			_paste_count = 0
			_paste_refused = false
			_paste_at_cursor()
			get_viewport().set_input_as_handled()
		elif mb.pressed and hoe:
			_painting = true
			if _reach():
				_world.till(_cursor_tile)
			get_viewport().set_input_as_handled()
		elif mb.pressed and planter:
			_painting = true
			if _reach():
				_world.crops.plant(_cursor_tile, planter, _world.pockets)
			get_viewport().set_input_as_handled()
		elif mb.pressed and selected == null and _world.crops.is_ripe(_cursor_tile):
			# Nothing in hand: click or drag over ripe crops to harvest them.
			_harvesting = true
			if _reach() and _world.crops.harvest(_cursor_tile, _world.pockets) > 0:
				sound.emit(&"pick")
			get_viewport().set_input_as_handled()
		elif mb.pressed and selected == null and _world.buildings.building_at(_cursor_tile) == null \
				and _world.terrain.deposit_at(_cursor_tile) != Terrain.Deposit.NONE:
			# Nothing in hand: hold on trees, stone or clay to gather it.
			_gathering = true
			if not _world.gathering.start(_world, _cursor_tile):
				out_of_reach.emit()
			get_viewport().set_input_as_handled()
		elif mb.pressed and selected == null:
			_click_building()
		elif mb.pressed and selected:
			# Underpasses and train cars go one click at a time.
			_painting = not selected.is_underpass() and selected.train_part == &""
			_last_painted = Vector2i(1 << 30, 1 << 30)
			_drag_belt = null
			_try_place()
			get_viewport().set_input_as_handled()
		elif not mb.pressed:
			if _pasting:
				_pasting = false
				_report_paste()
			_painting = false
			_harvesting = false
			if _gathering:
				_gathering = false
				_world.gathering.stop()
	elif mb.button_index == MOUSE_BUTTON_RIGHT:
		# Not marked handled: the camera also needs right-button events to drag-pan.
		if mb.pressed:
			_right_press_pos = mb.position
		elif _right_press_pos != null:
			if mb.position.distance_to(_right_press_pos) <= CLICK_SLOP and mb.shift_pressed:
				if selected == null and not hoe and not planter:
					_copy_at_cursor()
			elif mb.position.distance_to(_right_press_pos) <= CLICK_SLOP:
				var train := _world.trains.train_at(_cursor_tile)
				if train:
					_world.remove_train(train)  # Trains come off before the rail under them.
					sound.emit(&"remove")
				elif _world.deconstruct(_cursor_tile, _world.pockets) != null:
					sound.emit(&"remove")
				else:
					_world.fields.untill(_cursor_tile)
			_right_press_pos = null


## Holding G next to a machine that needs turning cranks it by hand.
func _crank() -> void:
	if _world == null or selected or hoe or planter or not Input.is_physical_key_pressed(KEY_G):
		return
	var b := _world.buildings.building_at(_cursor_tile)
	if b == null or b.def.power_use <= 0.0:
		return
	if _world.player.position.distance_to(Rect2(TileGrid.tile_to_world(b.origin), Vector2(b.size()) * TileGrid.TILE_SIZE).get_center()) > CRANK_REACH * TileGrid.TILE_SIZE:
		if not _crank_warned:
			_crank_warned = true
			crank_too_far.emit()
		return
	_crank_warned = false
	_world.power.crank(b)


## Holding F over a belt (nothing in hand) picks its items up, a few a second.
func _pick_up_from_belt(delta: float) -> void:
	if _world == null or selected or hoe or planter or not Input.is_physical_key_pressed(KEY_F):
		_pickup_wait = 0.0
		return
	_pickup_wait -= delta
	if _pickup_wait > 0.0:
		return
	var b := _world.buildings.building_at(_cursor_tile)
	if b == null or not b.def.is_belt():
		return
	if not _reach():
		out_of_reach.emit()
		_pickup_wait = 0.5
		return
	var item := _world.belts.peek(_cursor_tile)
	if item and _world.pockets.space_for(item) > 0:
		_world.belts.take(_cursor_tile)
		_world.pockets.insert(item, 1)
		sound.emit(&"pick")
	_pickup_wait = PICKUP_EVERY


## True if the tile under the cursor is within the farmer's reach.
func _reach() -> bool:
	return _world.player.can_reach(_cursor_tile)


## Click with nothing in hand: tells the HUD which building (or none) was
## clicked, so it can open the info panel.
func _click_building() -> void:
	var train := _world.trains.train_at(_cursor_tile)
	if train:
		building_clicked.emit(null)
		train_clicked.emit(train)
		return
	train_clicked.emit(null)
	building_clicked.emit(_world.buildings.building_at(_cursor_tile))


## Places the selected building under the cursor, once per tile while dragging.
func _try_place() -> void:
	if selected == null or _cursor_tile == _last_painted:
		return
	if selected.is_belt() and not selected.is_underpass() and _painting and _last_painted.x < (1 << 29):
		_drag_belts_to(_cursor_tile)
		return
	_last_painted = _cursor_tile
	if selected.train_part != &"":
		if not _world.economy.can_afford(selected.price):
			cant_afford.emit(selected.price)
		else:
			_world.place_car(selected, _cursor_tile, _ghost_facing())
		return
	if not _world.economy.can_afford(selected.price):
		cant_afford.emit(selected.price)
		return
	var b := _world.place(selected, ghost_origin(), _ghost_facing())
	if b:
		sound.emit(&"place")
		if _pipette and _pipette.def == selected:
			_pipette.paste(_world, b)
	if selected.is_belt():
		_drag_belt = b


## Lays belts tile by tile from the last painted tile to `target`, each facing
## the way the drag moves, and turns the previous belt to match, so dragging
## an L shape builds a corner. Keeps to the current direction's axis first.
func _drag_belts_to(target: Vector2i) -> void:
	var at := _last_painted
	while at != target:
		var d := target - at
		var along_x := Facing.to_vector(facing).x != 0
		var step: Vector2i
		if (along_x and d.x != 0) or d.y == 0:
			step = Vector2i(signi(d.x), 0)
		else:
			step = Vector2i(0, signi(d.y))
		var dir := _facing_of(step)
		facing = dir
		if _drag_belt and _drag_belt.origin == at:
			_world.buildings.set_facing(_drag_belt, dir)
		at += step
		if not _world.economy.can_afford(selected.price):
			cant_afford.emit(selected.price)
			_painting = false
			break
		var placed := _world.place(selected, at, dir)
		_drag_belt = placed
	_last_painted = target


static func _facing_of(step: Vector2i) -> int:
	for f in 4:
		if Facing.to_vector(f) == step:
			return f
	return Facing.NORTH


func _draw() -> void:
	if _world == null:
		return
	var ts := float(TileGrid.TILE_SIZE)
	var zoom := get_viewport().get_camera_2d().zoom.x
	if planter:
		var pr := Rect2(TileGrid.tile_to_world(_cursor_tile), Vector2(ts, ts))
		var can_plant := _world.fields.has(_cursor_tile) and _world.crops.crop_at(_cursor_tile) == null \
				and _world.pockets.count(planter.item) > 0 and _reach()
		var tint := planter.stage_colors[0]
		tint.a = 0.45
		draw_rect(pr, tint if can_plant else GHOST_BLOCKED * Color(1, 1, 1, 0.5))
		draw_rect(pr, OUTLINE_OK if can_plant else OUTLINE_BLOCKED, false, 2.0 / zoom)
		return
	if hoe:
		var r := Rect2(TileGrid.tile_to_world(_cursor_tile), Vector2(ts, ts))
		var can := _world.buildings.building_at(_cursor_tile) == null and _world.terrain.can_till(_cursor_tile) and _reach()
		draw_rect(r, HOE_OK if can else GHOST_BLOCKED * Color(1, 1, 1, 0.5))
		draw_rect(r, OUTLINE_OK if can else OUTLINE_BLOCKED, false, 2.0 / zoom)
		return
	if selected == null:
		# Outline the building under the cursor so it's clear what a right click removes.
		var b := _world.buildings.building_at(_cursor_tile)
		if b:
			var r := Rect2(TileGrid.tile_to_world(b.origin), Vector2(b.size()) * ts)
			var outline := HOVER_OUTLINE
			var width := 2.0
			if clip and Input.is_key_pressed(KEY_SHIFT):
				# Holding Shift with a copied setting: green where it would paste.
				outline = PASTE_OK if clip.can_paste(_world, b) else PASTE_NO
				width = 3.0
			draw_rect(r, outline, false, width / zoom)
			if b.def.is_inserter():
				BuildingPainter.draw_inserter_flow(self, b.origin, b.facing, zoom)
		if _world.gathering.target != null:
			_draw_gather_progress(_world.gathering.target, _world.gathering.fraction(_world), zoom)
		return
	var f := _ghost_facing()
	var origin := ghost_origin()
	var ok := _world.can_place(selected, origin, f) and _world.economy.can_afford(selected.price)
	var rect := Rect2(TileGrid.tile_to_world(origin), Vector2(selected.footprint(f)) * ts)
	var tint := GHOST_OK if ok else GHOST_BLOCKED
	if selected.is_underpass():
		_draw_tunnels()
		var entrance: Variant = _world.belts.would_exit_from(origin, f, selected)
		BuildingPainter.draw_underpass(self, rect, f, 1 if entrance == null else 2, selected.color * tint)
		if entrance != null:
			_draw_tunnel(entrance, origin, TUNNEL_PREVIEW)
	else:
		BuildingPainter.draw(self, selected, rect, f, tint, true)
	if selected.is_inserter():
		BuildingPainter.draw_inserter_flow(self, origin, f, zoom)
	draw_rect(rect, OUTLINE_OK if ok else OUTLINE_BLOCKED, false, 2.0 / zoom)


## The pipette (Q, nothing in hand): picks up the building under the cursor
## with its facing and setting. Returns false if there is nothing to pick.
func _pipette_pick() -> bool:
	var b := _world.buildings.building_at(_cursor_tile)
	if b == null or not b.def.player_built or b.def.train_part != &"":
		return false
	if not _world.research.is_building_unlocked(b.def):
		locked.emit(b.def, _world.research.gate_of_building(b.def))
		return true
	var copied := BuildingSettings.copy_from(_world, b)
	select(b.def)
	_pipette = copied
	if b.def.rotatable:
		facing = b.facing
	selection_changed.emit(selected)  # Again, so the hint can show the setting.
	return true


## What the pipetted building in hand will be set to, e.g. "Mill corn", or "".
func pipette_text() -> String:
	if _pipette == null or _pipette.def != selected:
		return ""
	var line := _pipette.describe(_world)
	return line.substr(line.find(": ") + 2)


## Shift+right-click with nothing in hand: copies the building's setting.
func _copy_at_cursor() -> void:
	var b := _world.buildings.building_at(_cursor_tile)
	if b == null:
		return
	var s := BuildingSettings.copy_from(_world, b)
	if s == null:
		notice.emit("%s has no setting to copy" % b.def.display_name, true)
		return
	clip = s
	sound.emit(&"pick")
	notice.emit("Copied %s  ·  Shift+click or drag over others to paste" % s.describe(_world), false)


## Pastes the clip onto the building under the cursor, once per building a drag.
func _paste_at_cursor() -> void:
	var b := _world.buildings.building_at(_cursor_tile)
	if b == null or _pasted.has(b.uid):
		return
	_pasted[b.uid] = true
	match clip.paste(_world, b):
		BuildingSettings.Paste.PASTED:
			_paste_count += 1
			sound.emit(&"place")
		BuildingSettings.Paste.NO:
			_paste_refused = true


## After a paste click or drag: says what changed.
func _report_paste() -> void:
	if _paste_count > 0:
		notice.emit("Pasted %s onto %d building(s)" % [clip.describe(_world), _paste_count], false)
	elif _paste_refused:
		notice.emit("Can't paste %s there" % clip.describe(_world), true)
	elif not _pasted.is_empty():
		notice.emit("Already set: %s" % clip.describe(_world), false)


## A ring that fills as the next gathered item comes off the tile.
func _draw_gather_progress(tile: Vector2i, fraction: float, zoom: float) -> void:
	var c := TileGrid.tile_center(tile)
	var r := TileGrid.TILE_SIZE * 0.55
	draw_arc(c, r, 0.0, TAU, 32, Color(0, 0, 0, 0.35), 4.0 / zoom)
	draw_arc(c, r, -PI / 2, -PI / 2 + TAU * fraction, 32, Color(1, 1, 1, 0.9), 4.0 / zoom)


## With an underpass in hand, shows where existing tunnels run.
func _draw_tunnels() -> void:
	for t: Array in _world.belts.tunnels():
		_draw_tunnel(t[0], t[1], TUNNEL)


func _draw_tunnel(from: Vector2i, to: Vector2i, color: Color) -> void:
	var zoom := get_viewport().get_camera_2d().zoom.x
	draw_dashed_line(TileGrid.tile_center(from), TileGrid.tile_center(to), color, 3.0 / zoom, 6.0)
