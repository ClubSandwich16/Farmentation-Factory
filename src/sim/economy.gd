class_name Economy
extends RefCounted
## Money and research points. Contracts pay both; a market stall turns goods
## into money; labs are the other way to research. Building costs money
## (BuildingDef.price), and removing a building gives it back.

## Emitted when money or points change.
signal changed

var money := 0
var points := 0


## Adds money and points (never below zero).
func earn(p_money: int, p_points: int = 0) -> void:
	money = maxi(0, money + p_money)
	points = maxi(0, points + p_points)
	changed.emit()


## True if there's `amount` money to spend.
func can_afford(amount: int) -> bool:
	return money >= amount


## Spends `amount` money. Returns false (and spends nothing) if short.
func spend(amount: int) -> bool:
	if amount > money:
		return false
	money -= amount
	changed.emit()
	return true


## Spends `amount` research points. Returns false (and spends nothing) if short.
func spend_points(amount: int) -> bool:
	if amount > points:
		return false
	points -= amount
	changed.emit()
	return true
