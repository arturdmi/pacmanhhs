extends TestCase
## Teacher AI: targets per personality and direction choice on the torus.

const SIZE := Vector2i(20, 20)

func open_floor(_c: Vector2i) -> bool:
	return true


func test_chaser_targets_player() -> void:
	var b := GhostBrain.new(GhostBrain.Personality.CHASER)
	assert_eq(b.target_cell(GhostBrain.Mode.CHASE, Vector2i(0, 0), Vector2i(5, 5), Vector2i.LEFT, SIZE), Vector2i(5, 5))


func test_ambusher_aims_ahead_and_wraps() -> void:
	var b := GhostBrain.new(GhostBrain.Personality.AMBUSHER)
	assert_eq(b.target_cell(GhostBrain.Mode.CHASE, Vector2i.ZERO, Vector2i(5, 5), Vector2i.RIGHT, SIZE), Vector2i(9, 5))
	assert_eq(b.target_cell(GhostBrain.Mode.CHASE, Vector2i.ZERO, Vector2i(1, 5), Vector2i.LEFT, SIZE), Vector2i(17, 5), "through the edge")


func test_shy_gives_up_when_close() -> void:
	var corner := Vector2i(0, 19)
	var b := GhostBrain.new(GhostBrain.Personality.SHY, corner)
	assert_eq(b.target_cell(GhostBrain.Mode.CHASE, Vector2i(0, 0), Vector2i(10, 10), Vector2i.LEFT, SIZE), Vector2i(10, 10), "far → chase")
	assert_eq(b.target_cell(GhostBrain.Mode.CHASE, Vector2i(9, 9), Vector2i(10, 10), Vector2i.LEFT, SIZE), corner, "close → corner")


func test_patroller_is_deterministic_with_seed() -> void:
	var a := GhostBrain.new(GhostBrain.Personality.PATROLLER, Vector2i.ZERO, Vector2i.ZERO, 42)
	var b := GhostBrain.new(GhostBrain.Personality.PATROLLER, Vector2i.ZERO, Vector2i.ZERO, 42)
	var ta := a.target_cell(GhostBrain.Mode.CHASE, Vector2i.ZERO, Vector2i(3, 3), Vector2i.LEFT, SIZE)
	var tb := b.target_cell(GhostBrain.Mode.CHASE, Vector2i.ZERO, Vector2i(3, 3), Vector2i.LEFT, SIZE)
	assert_eq(ta, tb)
	assert_true(ta.x >= 0 and ta.x < SIZE.x and ta.y >= 0 and ta.y < SIZE.y)


func test_scatter_and_eaten_targets() -> void:
	var b := GhostBrain.new(GhostBrain.Personality.CHASER, Vector2i(19, 0), Vector2i(10, 10))
	assert_eq(b.target_cell(GhostBrain.Mode.SCATTER, Vector2i.ZERO, Vector2i(5, 5), Vector2i.LEFT, SIZE), Vector2i(19, 0))
	assert_eq(b.target_cell(GhostBrain.Mode.EATEN, Vector2i.ZERO, Vector2i(5, 5), Vector2i.LEFT, SIZE), Vector2i(10, 10))


func test_choose_direction_goes_towards_target() -> void:
	var b := GhostBrain.new()
	assert_eq(b.choose_direction(Vector2i(5, 5), Vector2i.ZERO, Vector2i(5, 1), open_floor, SIZE), Vector2i.UP)
	assert_eq(b.choose_direction(Vector2i(5, 5), Vector2i.ZERO, Vector2i(9, 5), open_floor, SIZE), Vector2i.RIGHT)


func test_choose_direction_uses_tunnel() -> void:
	var b := GhostBrain.new()
	# Target at x=18 from x=1: shortest way is LEFT through the edge.
	assert_eq(b.choose_direction(Vector2i(1, 5), Vector2i.ZERO, Vector2i(18, 5), open_floor, SIZE), Vector2i.LEFT)


func test_never_reverses_unless_dead_end() -> void:
	var b := GhostBrain.new()
	# Target is behind, but reversing is not allowed while moving right.
	assert_ne(b.choose_direction(Vector2i(5, 5), Vector2i.RIGHT, Vector2i(0, 5), open_floor, SIZE), Vector2i.LEFT)
	var only_left := func(c: Vector2i) -> bool: return c == Vector2i(4, 5)
	assert_eq(b.choose_direction(Vector2i(5, 5), Vector2i.RIGHT, Vector2i(9, 5), only_left, SIZE), Vector2i.LEFT, "dead end → turn around")


func test_avoids_walls() -> void:
	var b := GhostBrain.new()
	var no_up := func(c: Vector2i) -> bool: return c != Vector2i(5, 4)
	assert_ne(b.choose_direction(Vector2i(5, 5), Vector2i.ZERO, Vector2i(5, 0), no_up, SIZE), Vector2i.UP)


func test_frightened_targets_home() -> void:
	var b := GhostBrain.new(GhostBrain.Personality.CHASER, Vector2i(19, 0), Vector2i(10, 10))
	assert_eq(b.target_cell(GhostBrain.Mode.FRIGHTENED, Vector2i(2, 2), Vector2i(5, 5), Vector2i.LEFT, SIZE), Vector2i(10, 10))


func test_frightened_heads_home_through_legal_ways() -> void:
	var b := GhostBrain.new(GhostBrain.Personality.CHASER, Vector2i.ZERO, Vector2i(5, 9))
	var target := b.target_cell(GhostBrain.Mode.FRIGHTENED, Vector2i(5, 5), Vector2i(5, 1), Vector2i.LEFT, SIZE)
	assert_eq(b.choose_direction(Vector2i(5, 5), Vector2i.ZERO, target, open_floor, SIZE), Vector2i.DOWN, "home is below")
	var only_left_or_right := func(c: Vector2i) -> bool: return c == Vector2i(4, 5) or c == Vector2i(6, 5)
	var d := b.choose_direction(Vector2i(5, 5), Vector2i.ZERO, target, only_left_or_right, SIZE)
	assert_true(d == Vector2i.LEFT or d == Vector2i.RIGHT, "never into a wall")
