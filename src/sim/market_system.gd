class_name MarketSystem
extends SimSystem
## Market stalls sell whatever reaches them (by hand, or a belt and a chute)
## for each item's value, straight into your money. A steady, modest income
## beside contracts. Oil buyers do the same for fluids piped into them that
## have a value (the oils), at up to their `fluid_rate` a second.

## Ticks between sales.
const SELL_EVERY := 30

var _grid: BuildingGrid
var _economy: Economy
## Money earned at stalls this game (for the HUD and achievements).
var earned := 0
## Pipe networks, for oil buyers (set by World).
var fluids: FluidSystem
## Oil buyer uid -> money owed but not yet paid (fractions of a dollar).
var _owed: Dictionary[int, float] = {}
## Oil buyer uid -> money it has paid out this session (for its card).
var paid: Dictionary[int, int] = {}


func _init(grid: BuildingGrid, economy: Economy) -> void:
	_grid = grid
	_economy = economy


func tick(world: World) -> void:
	if world.tick % SELL_EVERY != 0:
		return
	for b: PlacedBuilding in _grid.buildings.values():
		if not b.def.market or b.inventory == null:
			continue
		var total := 0
		for pair: Array in b.inventory.summary():
			var item: ItemDef = pair[0]
			total += item.value * pair[1]
			b.inventory.remove(item, pair[1])
		if total > 0:
			earned += total
			_economy.earn(total)
	if fluids:
		for b: PlacedBuilding in _grid.buildings.values():
			if b.def.fluid_market:
				_sell_fluid(b)
			elif b.def.fluid_supply:
				_buy_fluid(b)


## Tops supply tank `b`'s pipes up with its fluid, paying for it.
func _buy_fluid(b: PlacedBuilding) -> void:
	var net := fluids.network_of(b)
	var f := b.def.fluid_supply as FluidDef
	if net == null or not net.accepts(f):
		return
	var want := minf(b.def.fluid_rate * SELL_EVERY * SimClock.TICK_SECONDS, net.free_space())
	var owed: float = _owed.get(b.uid, 0.0)
	# Only buy what the money covers.
	if b.def.supply_price > 0.0:
		want = minf(want, (float(_economy.money) - owed) / b.def.supply_price)
	if want <= 0.0:
		return
	var got := net.add(f, want)
	owed += got * b.def.supply_price
	var whole := floori(owed)
	_owed[b.uid] = owed - whole
	if whole > 0:
		_economy.spend(whole)
		paid[b.uid] = paid.get(b.uid, 0) - whole


## Sells what oil buyer `b`'s pipe network holds, if anyone buys it.
func _sell_fluid(b: PlacedBuilding) -> void:
	var net := fluids.network_of(b)
	if net == null or net.fluid == null or net.fluid.value <= 0.0:
		return
	var price := net.fluid.value  # Read first: taking the last drop empties the network.
	var sold := net.take(b.def.fluid_rate * SELL_EVERY * SimClock.TICK_SECONDS)
	if sold <= 0.0:
		return
	var owed: float = _owed.get(b.uid, 0.0) + sold * price
	var whole := floori(owed)
	_owed[b.uid] = owed - whole
	if whole > 0:
		earned += whole
		paid[b.uid] = paid.get(b.uid, 0) + whole
		_economy.earn(whole)

