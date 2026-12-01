class_name SourceSystem
extends SimSystem
## Runs item sources: testing buildings that make their chosen item from
## nothing and push it out their front, onto a belt (filling both lanes as
## fast as the belt can take them) or into a chest (one item per tick).

var _grid: BuildingGrid
var _belts: BeltSystem
var _data: GameData
var _sources: Array[PlacedBuilding] = []
var _dirty := true


func _init(grid: BuildingGrid, belts: BeltSystem, data: GameData) -> void:
	_grid = grid
	_belts = belts
	_data = data
	_grid.changed.connect(_mark_dirty)


func _mark_dirty() -> void:
	_dirty = true


## The item a source makes: its setting, or the first item if none is set.
func item_for(source: PlacedBuilding) -> ItemDef:
	var it := _data.item(source.setting)
	if it == null and not _data.items.is_empty():
		it = _data.items[0]
	return it


func tick(_world: World) -> void:
	if _dirty:
		_dirty = false
		_sources.clear()
		var uids := _grid.buildings.keys()
		uids.sort()
		for uid: int in uids:
			var b: PlacedBuilding = _grid.buildings[uid]
			if b.def.item_source:
				_sources.append(b)
	for b in _sources:
		var item := item_for(b)
		if item == null:
			continue
		var front := b.front_tile()
		var target := _grid.building_at(front)
		if target == null:
			continue
		if target.def.is_belt():
			_belts.offer(b.origin, front, item, BeltLine.LEFT)
			_belts.offer(b.origin, front, item, BeltLine.RIGHT)
		elif target.inventory:
			target.inventory.insert(item, 1)
