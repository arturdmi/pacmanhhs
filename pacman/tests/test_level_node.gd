extends TestCase
## Level node: items on screen, taking them, "all 1.0 collected", reset for a new guest.

const MAP := ["#####", "#P.x#", "#.SB#", "#G..#", "#####"]

var level: Level


func before_each() -> void:
	level = Level.new()
	tree.root.add_child(level)
	level.load_data(LevelData.parse(PackedStringArray(MAP), "Test"))


func after_each() -> void:
	level.free()


func test_items_are_placed() -> void:
	assert_eq(level.remaining(LevelData.Item.GOOD), 4)
	assert_eq(level.item_at(Vector2i(3, 1)), LevelData.Item.BAD)
	assert_eq(level.item_at(Vector2i(2, 2)), LevelData.Item.CHEAT_SHEET)


func test_take_item_once() -> void:
	assert_eq(level.take_item(Vector2i(3, 1)), LevelData.Item.BAD)
	assert_eq(level.take_item(Vector2i(3, 1)), LevelData.Item.NONE, "already taken")


func test_take_item_wraps_cell() -> void:
	assert_eq(level.take_item(Vector2i(3 - 5, 1 + 5)), LevelData.Item.BAD, "(-2, 6) is (3, 1) on the torus")


func test_signal_when_all_good_grades_taken() -> void:
	var done := [0]
	level.all_good_grades_collected.connect(func() -> void: done[0] += 1)
	for c in [Vector2i(2, 1), Vector2i(1, 2), Vector2i(2, 3), Vector2i(3, 3)]:
		level.take_item(c)
	assert_eq(done[0], 1)
	assert_eq(level.remaining(LevelData.Item.BAD), 1, "5.0 grades do not block the level")


func test_reset_items_brings_everything_back() -> void:
	level.take_item(Vector2i(2, 1))
	level.take_item(Vector2i(3, 1))
	level.reset_items()
	assert_eq(level.remaining(LevelData.Item.GOOD), 4)
	assert_eq(level.remaining(LevelData.Item.BAD), 1)


func test_walkable_and_world_size() -> void:
	assert_false(level.is_walkable(Vector2i(0, 0)))
	assert_true(level.is_walkable(Vector2i(1, 1)))
	assert_eq(level.world_size(), Vector2(5, 5) * level.tile_size)
