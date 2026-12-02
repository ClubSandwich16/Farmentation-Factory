extends GutTest
## New-game options from the main menu.


func after_each() -> void:
	GameLaunch.reset()


func test_seed_from_text():
	assert_eq(GameLaunch.seed_from_text(""), -1, "blank: random")
	assert_eq(GameLaunch.seed_from_text("  42 "), 42)
	assert_eq(GameLaunch.seed_from_text("-7"), 7)
	var a := GameLaunch.seed_from_text("prairie")
	assert_eq(a, GameLaunch.seed_from_text("prairie"), "words give the same seed every time")
	assert_ne(a, GameLaunch.seed_from_text("wetlands"))
	assert_gte(a, 0)


func test_reset():
	GameLaunch.started = true
	GameLaunch.seed_value = 5
	GameLaunch.difficulty = ThreatSystem.HARSH
	GameLaunch.load_save = true
	GameLaunch.reset()
	assert_false(GameLaunch.started)
	assert_eq(GameLaunch.seed_value, -1)
	assert_eq(GameLaunch.difficulty, ThreatSystem.NORMAL)
	assert_false(GameLaunch.load_save)
