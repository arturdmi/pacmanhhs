extends TestCase
## Torus math: wrapping cells/positions and shortest distances through the map edge.

const SIZE := Vector2i(10, 8)


func test_wrap_cell_inside_stays() -> void:
	assert_eq(GridMath.wrap_cell(Vector2i(3, 4), SIZE), Vector2i(3, 4))


func test_wrap_cell_negative_goes_to_other_side() -> void:
	assert_eq(GridMath.wrap_cell(Vector2i(-1, -1), SIZE), Vector2i(9, 7))


func test_wrap_cell_too_large_goes_to_start() -> void:
	assert_eq(GridMath.wrap_cell(Vector2i(10, 8), SIZE), Vector2i(0, 0))
	assert_eq(GridMath.wrap_cell(Vector2i(25, 17), SIZE), Vector2i(5, 1))


func test_wrap_position() -> void:
	var world := Vector2(160, 128)
	assert_eq(GridMath.wrap_position(Vector2(-4, 130), world), Vector2(156, 2))


func test_torus_delta_prefers_way_through_edge() -> void:
	# From x=1 to x=9 is 2 steps to the left through the edge, not 8 to the right.
	assert_eq(GridMath.torus_delta(Vector2i(1, 0), Vector2i(9, 0), SIZE), Vector2i(-2, 0))
	assert_eq(GridMath.torus_delta(Vector2i(9, 0), Vector2i(1, 0), SIZE), Vector2i(2, 0))


func test_torus_delta_direct_when_shorter() -> void:
	assert_eq(GridMath.torus_delta(Vector2i(2, 2), Vector2i(4, 5), SIZE), Vector2i(2, 3))


func test_torus_distance_sq_is_symmetric() -> void:
	var a := Vector2i(0, 0)
	var b := Vector2i(8, 6)
	assert_eq(GridMath.torus_distance_sq(a, b, SIZE), GridMath.torus_distance_sq(b, a, SIZE))
	assert_eq(GridMath.torus_distance_sq(a, b, SIZE), 2 * 2 + 2 * 2)


func test_torus_pixel_distance_across_edge() -> void:
	var world := Vector2(160, 128)
	assert_almost_eq(GridMath.torus_pixel_distance(Vector2(2, 50), Vector2(158, 50), world), 4.0)


func test_cell_center_and_back() -> void:
	var c := Vector2i(3, 5)
	var p := GridMath.cell_center(c, 16)
	assert_eq(p, Vector2(56, 88))
	assert_eq(GridMath.pos_to_cell(p, 16), c)


func test_pos_to_cell_negative_rounds_down() -> void:
	assert_eq(GridMath.pos_to_cell(Vector2(-0.5, 3), 16), Vector2i(-1, 0))
