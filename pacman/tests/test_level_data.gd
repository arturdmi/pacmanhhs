extends TestCase
## Map parsing and validation.

const MAP := [
	"#####",
	"#.xS#",
	" PGB ",
	"#####",
]


func _parse(rows: Array) -> LevelData:
	return LevelData.parse(PackedStringArray(rows), "Test")


func test_parses_size_and_spawns() -> void:
	var d := _parse(MAP)
	assert_true(d.is_valid(), ", ".join(d.errors))
	assert_eq(d.size, Vector2i(5, 4))
	assert_eq(d.player_spawn, Vector2i(1, 2))
	assert_eq(d.ghost_spawns, [Vector2i(2, 2)] as Array[Vector2i])


func test_parses_items() -> void:
	var d := _parse(MAP)
	assert_eq(d.items[Vector2i(1, 1)], LevelData.Item.GOOD)
	assert_eq(d.items[Vector2i(2, 1)], LevelData.Item.BAD)
	assert_eq(d.items[Vector2i(3, 1)], LevelData.Item.CHEAT_SHEET)
	assert_eq(d.items[Vector2i(3, 2)], LevelData.Item.SANDWICH)
	assert_eq(d.count_items(LevelData.Item.GOOD), 1)


func test_walls_and_wrap() -> void:
	var d := _parse(MAP)
	assert_true(d.is_wall(Vector2i(0, 0)))
	assert_false(d.is_wall(Vector2i(0, 2)), "row 2 is an open tunnel")
	assert_true(d.is_walkable(Vector2i(-1, 2)), "x=-1 wraps to x=4 (tunnel)")
	assert_true(d.is_wall(Vector2i(2, -1)), "y=-1 wraps to the bottom wall row")


func test_tunnel_is_reachable_through_edge() -> void:
	var d := _parse(MAP)
	var reach := d.reachable_from(d.player_spawn)
	assert_true(reach.has(Vector2i(0, 2)))
	assert_true(reach.has(Vector2i(4, 2)))


func test_error_without_player() -> void:
	var d := _parse(["###", "#.#", "#G#", "###"])
	assert_false(d.is_valid())
	assert_true(", ".join(d.errors).contains("no player"))


func test_error_two_players() -> void:
	var d := _parse(["#####", "#P.P#", "#G..#", "#####"])
	assert_true(", ".join(d.errors).contains("more than one"))


func test_error_unknown_char() -> void:
	var d := _parse(["#####", "#P.?#", "#G..#", "#####"])
	assert_true(", ".join(d.errors).contains("unknown character"))


func test_error_ragged_rows() -> void:
	var d := _parse(["#####", "#P.#", "#G..#", "#####"])
	assert_true(", ".join(d.errors).contains("length"))


func test_error_unreachable_room() -> void:
	var d := _parse(["#######", "#P.#..#", "#G.#..#", "#######"])
	assert_true(", ".join(d.errors).contains("cannot be reached"))


func test_error_no_good_grades() -> void:
	var d := _parse(["#####", "#P x#", "#G  #", "#####"])
	assert_true(", ".join(d.errors).contains("no 1.0"))


func _sheets(d: LevelData) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c: Vector2i in d.items:
		if d.items[c] == LevelData.Item.CHEAT_SHEET:
			out.append(c)
	out.sort()
	return out


func _rng(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


func test_scatter_places_requested_number() -> void:
	var d := LevelCatalog.load_level(0)
	var grades_before := d.count_items(LevelData.Item.GOOD) + d.count_items(LevelData.Item.CHEAT_SHEET)
	d.scatter_cheat_sheets(6, _rng(1))
	assert_eq(_sheets(d).size(), 6)
	assert_eq(d.count_items(LevelData.Item.GOOD) + d.count_items(LevelData.Item.CHEAT_SHEET), grades_before, "Spickzettel replace 1.0 grades, nothing else")


func test_scatter_keeps_distance_to_spawn_and_each_other() -> void:
	var d := LevelCatalog.load_level(1)
	d.scatter_cheat_sheets(6, _rng(2))
	var sheets := _sheets(d)
	for a in sheets:
		assert_true(GridMath.torus_distance_sq(a, d.player_spawn, d.size) >= 25, "not right next to the start")
		for b in sheets:
			if a != b:
				assert_true(GridMath.torus_distance_sq(a, b, d.size) >= 16, "spread out: %s %s" % [a, b])


func test_scatter_same_seed_same_layout() -> void:
	var a := LevelCatalog.load_level(0)
	var b := LevelCatalog.load_level(0)
	a.scatter_cheat_sheets(5, _rng(42))
	b.scatter_cheat_sheets(5, _rng(42))
	assert_eq(_sheets(a), _sheets(b))


func test_scatter_different_seed_new_layout() -> void:
	var a := LevelCatalog.load_level(0)
	var b := LevelCatalog.load_level(0)
	a.scatter_cheat_sheets(5, _rng(1))
	b.scatter_cheat_sheets(5, _rng(2))
	assert_ne(_sheets(a), _sheets(b))


func test_scatter_always_leaves_a_good_grade() -> void:
	var d := _parse(["##########", "#P    ...#", "#G       #", "##########"])
	d.scatter_cheat_sheets(10, _rng(3), 0, 0)
	assert_eq(d.count_items(LevelData.Item.GOOD), 1)
	assert_eq(d.count_items(LevelData.Item.CHEAT_SHEET), 2)
