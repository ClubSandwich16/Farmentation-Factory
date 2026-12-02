class_name AchievementStore
extends RefCounted
## Keeps unlocked achievements on this computer (user://achievements.cfg) and
## mirrors them to Steam, so they persist across games and saves.

const PATH := "user://achievements.cfg"


## Fills `system.unlocked` from this computer and from Steam.
static func load_into(system: AchievementSystem, steam: SteamBridge, path: String = PATH) -> void:
	var cfg := ConfigFile.new()
	cfg.load(path)
	for a in system.all:
		if cfg.has_section_key("unlocked", String(a.id)):
			system.unlocked[a.id] = true
			if steam:
				steam.unlock(a.id)  # Catch Steam up on unlocks made offline.
		elif steam and steam.is_unlocked(a.id):
			system.unlocked[a.id] = true


## Records `a` as unlocked here and on Steam.
static func record(a: AchievementDef, steam: SteamBridge, path: String = PATH) -> void:
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("unlocked", String(a.id), int(Time.get_unix_time_from_system()))
	cfg.save(path)
	if steam:
		steam.unlock(a.id)
