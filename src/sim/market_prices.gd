class_name MarketPrices
extends RefCounted
## What things are worth at market prices: what a Market stall pays for an
## item, what a Liquids buyer pays for a fluid, and what a supply tank charges
## for a fluid it sells you. From those, the money a recipe adds per craft and
## a production plan adds per minute. Pure data, no world state; contracts
## usually pay more than these prices.
##
## An ingredient is priced at what you could sell it for instead (so a recipe
## that turns $10 of corn into $8 of meal shows -$2), or, if nobody buys it,
## at what a supply tank charges for it. Ingredients with neither (water,
## steam, process streams) count as free.

var _data: GameData
## Fluid id -> cheapest supply-tank price a unit.
var _buy: Dictionary[StringName, float] = {}


func _init(data: GameData) -> void:
	_data = data
	for b in _data.buildings:
		var f := b.fluid_supply as FluidDef
		if f and b.player_built:
			var p: float = _buy.get(f.id, INF)
			_buy[f.id] = minf(p, b.supply_price)


## What one unit of item or fluid `id` sells for (0: nobody buys it).
func sell_price(id: StringName) -> float:
	var it := _data.item(id)
	if it:
		return float(it.value)
	var f := _data.fluid(id)
	return f.value if f else 0.0


## What a supply tank charges a unit of fluid `id`, or -1 if none sells it.
func buy_price(id: StringName) -> float:
	return _buy.get(id, -1.0)


## What one unit of `id` is worth as an ingredient: its sale price, else what
## it costs to buy, else 0.
func input_price(id: StringName) -> float:
	var s := sell_price(id)
	if s > 0.0:
		return s
	return maxf(buy_price(id), 0.0)


## True if fluid or item `id` is a fluid.
func is_fluid(id: StringName) -> bool:
	return _data.item(id) == null and _data.fluid(id) != null


## Market value of everything recipe `r` puts in, per craft.
func inputs_value(r: RecipeDef) -> float:
	var v := 0.0
	for a in r.inputs:
		v += a.amount * input_price(a.item.id)
	for f in r.fluid_inputs:
		v += f.amount * input_price(f.fluid.id)
	return v


## Market value of everything recipe `r` makes, per craft.
func outputs_value(r: RecipeDef) -> float:
	var v := 0.0
	for a in r.outputs:
		v += a.amount * sell_price(a.item.id)
	for f in r.fluid_outputs:
		v += f.amount * sell_price(f.fluid.id)
	return v


## Money recipe `r` adds per craft at market prices (negative: it loses).
func margin(r: RecipeDef) -> float:
	return outputs_value(r) - inputs_value(r)


## Money recipe `r` adds a minute in one machine of `speed` running flat out.
func margin_per_minute(r: RecipeDef, speed: float = 1.0) -> float:
	return margin(r) * 60.0 * speed / maxf(r.time, 0.001)


## What a plan from ProductionPlanner is worth a minute at market prices:
## {"inputs": raw inputs at input price, "product": the target (first step),
## "byproducts": side products that sell, "net": product + byproducts - inputs}.
func plan_value(planner: ProductionPlanner, steps: Array[ProductionPlanner.Step]) -> Dictionary:
	var out := {"inputs": 0.0, "product": 0.0, "byproducts": 0.0, "net": 0.0}
	if steps.is_empty():
		return out
	var raw := planner.raw_inputs(steps)
	for id in raw:
		out.inputs += raw[id] * input_price(id)
	out.product = steps[0].rate * sell_price(steps[0].id)
	var by := planner.byproducts(steps)
	for id in by:
		if id != steps[0].id:
			out.byproducts += by[id] * sell_price(id)
	out.net = out.product + out.byproducts - out.inputs
	return out


## Recipes that make only sellable things (a gas that vents may come with
## them) yet sell for less than their ingredients: candidates for a price
## look. Sorted by loss, worst first. Each entry: [RecipeDef, margin per craft].
func losing_recipes() -> Array:
	var out: Array = []
	for r in _data.recipes:
		var priced := 0
		var sellable := true
		for a in r.outputs:
			sellable = sellable and sell_price(a.item.id) > 0.0
			priced += 1
		for f in r.fluid_outputs:
			if sell_price(f.fluid.id) > 0.0:
				priced += 1
			elif not f.fluid.vents:
				sellable = false
		var m := margin(r)
		if sellable and priced > 0 and m < -0.001:
			out.append([r, m])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	return out
