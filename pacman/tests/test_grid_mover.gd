extends TestCase
## Tile movement: centers, walls, buffered turns, late turns and wrap-around.

const TILE := 16
const MAP := [
	"#######",
	"#.....#",
	"#.###.#",
	".......",
	"#######",
]

var data: LevelData
var mover: GridMover
var wanted := Vector2i.ZERO


func before_each() -> void:
	data = LevelData.parse(PackedStringArray(MAP), "")
	mover = GridMover.new(TILE, data.size)
	mover.is_walkable = data.is_walkable
	mover.decide = func(_c: Vector2i, _cur: Vector2i) -> Vector2i: return wanted
	mover.speed = 80.0


func after_each() -> void:
	mover = null  # the decide lambda points back to this test: break the cycle


func _run(seconds: float) -> void:
	var steps := roundi(seconds * 60.0)
	for i in steps:
		mover.step(1.0 / 60.0)


func test_place_at_center() -> void:
	mover.place_at(Vector2i(1, 1))
	assert_eq(mover.position, Vector2(24, 24))
	assert_true(mover.is_at_center())


func test_moves_and_stops_at_wall() -> void:
	mover.place_at(Vector2i(1, 1))
	wanted = Vector2i.RIGHT
	_run(2.0)
	assert_eq(mover.cell(), Vector2i(5, 1))
	assert_eq(mover.direction, Vector2i.ZERO, "stopped in front of the wall")


func test_cannot_start_into_wall() -> void:
	mover.place_at(Vector2i(1, 1))
	wanted = Vector2i.UP
	_run(0.5)
	assert_eq(mover.cell(), Vector2i(1, 1))


func test_buffered_turn_at_junction() -> void:
	mover.place_at(Vector2i(2, 1))
	wanted = Vector2i.RIGHT
	_run(0.1)
	wanted = Vector2i.DOWN  # pressed early: should turn at x=5 where the corridor goes down
	_run(2.0)
	assert_eq(mover.cell().x, 5)
	assert_gt(mover.cell().y, 1)


func test_wraps_through_tunnel() -> void:
	mover.place_at(Vector2i(1, 3))
	wanted = Vector2i.LEFT
	var entered: Array[Vector2i] = []
	mover.cell_entered.connect(func(c: Vector2i) -> void: entered.append(c))
	_run(0.5)  # 40 px = 2.5 cells to the left from x=1 → x=0 → x=6 (other side)
	assert_true(entered.has(Vector2i(6, 3)), "came out on the right side: %s" % [entered])
	assert_true(mover.position.x > 80.0, "position wrapped to the right part of the map")


func test_reverse_any_time() -> void:
	mover.place_at(Vector2i(1, 1))
	wanted = Vector2i.RIGHT
	_run(0.1)
	mover.reverse()
	assert_eq(mover.direction, Vector2i.LEFT)


func test_late_turn_within_tolerance() -> void:
	mover.place_at(Vector2i(5, 1))
	mover.direction = Vector2i.LEFT
	mover.position.x -= 3.0  # 3 px past the center of the junction (5,1)
	assert_true(mover.try_late_turn(Vector2i.DOWN, 4.0))
	assert_eq(mover.direction, Vector2i.DOWN)
	assert_eq(mover.position, mover.center_of(Vector2i(5, 1)))


func test_late_turn_rejected_when_too_late() -> void:
	mover.place_at(Vector2i(5, 1))
	mover.direction = Vector2i.LEFT
	mover.position.x -= 6.0
	assert_false(mover.try_late_turn(Vector2i.DOWN, 4.0))


func test_big_delta_does_not_skip_walls() -> void:
	mover.place_at(Vector2i(1, 1))
	wanted = Vector2i.RIGHT
	mover.step(5.0)  # 400 px in one call (lag spike)
	assert_eq(mover.cell(), Vector2i(5, 1))
