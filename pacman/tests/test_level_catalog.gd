extends TestCase
## Cyclic level nesting: maps repeat as "Ehrenrunde", difficulty grows with caps.


func test_every_map_is_valid() -> void:
	for i in LevelCatalog.count():
		var d := LevelCatalog.load_level(i)
		assert_true(d.is_valid(), "%s: %s" % [d.title, ", ".join(d.errors)])


func test_every_map_has_a_tunnel() -> void:
	# Cyclic field: each map must use the wrap-around at least once.
	for i in LevelCatalog.count():
		var d := LevelCatalog.load_level(i)
		var has_tunnel := false
		for y in d.size.y:
			if d.is_walkable(Vector2i(0, y)) and d.is_walkable(Vector2i(d.size.x - 1, y)):
				has_tunnel = true
		for x in d.size.x:
			if d.is_walkable(Vector2i(x, 0)) and d.is_walkable(Vector2i(x, d.size.y - 1)):
				has_tunnel = true
		assert_true(has_tunnel, d.title)


func test_maps_cycle() -> void:
	var n := LevelCatalog.count()
	assert_eq(LevelCatalog.map_index(0), 0)
	assert_eq(LevelCatalog.map_index(n), 0)
	assert_eq(LevelCatalog.map_index(n + 1), 1)
	assert_eq(LevelCatalog.round_number(n - 1), 0)
	assert_eq(LevelCatalog.round_number(n), 1)
	assert_eq(LevelCatalog.round_number(2 * n + 1), 2)


func test_title_marks_ehrenrunde() -> void:
	var n := LevelCatalog.count()
	assert_false(LevelCatalog.title(0).contains("Ehrenrunde"))
	assert_true(LevelCatalog.title(n).contains("Ehrenrunde 1"))
	assert_true(LevelCatalog.title(n).begins_with(LevelCatalog.title(0)))


func test_difficulty_grows_but_is_capped() -> void:
	var easy := LevelCatalog.difficulty(0)
	var hard := LevelCatalog.difficulty(3)
	var insane := LevelCatalog.difficulty(100)
	assert_gt(hard["ghost_speed"], easy["ghost_speed"])
	assert_gt(easy["frightened_time"], hard["frightened_time"])
	assert_true(insane["ghost_speed"] < insane["player_speed"] * 1.1, "teachers never much faster than the student")
	assert_true(insane["frightened_time"] >= 2.0, "Spickzettel always helps a bit")
	assert_true(insane["bad_grade_damage"] <= 50, "a 5.0 never kills with one hit")


func test_more_spickzettel_early_never_below_three() -> void:
	assert_eq(LevelCatalog.difficulty(0)["cheat_sheets"], 6)
	assert_true(LevelCatalog.difficulty(100)["cheat_sheets"] >= 3)
