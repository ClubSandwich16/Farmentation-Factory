class_name SteamBridge
extends Node
## Talks to Steam through the GodotSteam extension when it's installed and
## the game was started by Steam; otherwise does nothing, so the game runs the
## same without it (in the editor, in tests, DRM-free builds).
##
## Cloud saves need no code: Steam Auto-Cloud syncs the save folder (see
## REVIEW / the Steamworks settings).

## True when Steam is running and initialised.
var available := false
var _steam: Object


func _ready() -> void:
	if DisplayServer.get_name() == "headless" or not Engine.has_singleton("Steam"):
		return
	_steam = Engine.get_singleton("Steam")
	var result: Variant = _steam.call("steamInitEx")
	# steamInitEx returns {"status": 0 (OK), "verbal": "..."}.
	available = result is Dictionary and int((result as Dictionary).get("status", -1)) == 0
	if not available:
		push_warning("Steam not available: %s" % str(result))


func _process(_delta: float) -> void:
	if available:
		_steam.call("run_callbacks")


## True if Steam says `id` is already unlocked for this player.
func is_unlocked(id: StringName) -> bool:
	if not available:
		return false
	var r: Variant = _steam.call("getAchievement", String(id))
	return r is Dictionary and (r as Dictionary).get("ret", false) and (r as Dictionary).get("achieved", false)


## Unlocks achievement `id` on Steam (shows Steam's own pop-up).
func unlock(id: StringName) -> void:
	if not available:
		return
	_steam.call("setAchievement", String(id))
	_steam.call("storeStats")
