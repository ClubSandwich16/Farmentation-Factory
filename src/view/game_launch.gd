class_name GameLaunch
extends RefCounted
## How the next game should start, kept across a scene reload: the main menu
## sets these and reloads the main scene, which reads them in _ready.

## True once the player has left the main menu (a reload then skips it).
static var started := false
## Seed for a new game (-1: a random one).
static var seed_value := -1
## Threat level for a new game (ThreatSystem presets).
static var difficulty := ThreatSystem.NORMAL
## True to load the quick-save once the scene is ready (Continue).
static var load_save := false
## Show the tutorial in a new game.
static var tutorial := true


## Clears the options back to "show the menu".
static func reset() -> void:
	started = false
	seed_value = -1
	difficulty = ThreatSystem.NORMAL
	load_save = false
	tutorial = true


## A seed from what the player typed: a number as is, any other text hashed,
## empty for a random one (-1).
static func seed_from_text(text: String) -> int:
	var t := text.strip_edges()
	if t.is_empty():
		return -1
	if t.is_valid_int():
		return absi(t.to_int()) % 1_000_000_000
	return absi(hash(t)) % 1_000_000_000
