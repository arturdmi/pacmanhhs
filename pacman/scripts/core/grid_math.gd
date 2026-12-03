class_name GridMath
extends RefCounted
## Math for a cyclic (torus) grid: leaving one edge of the map enters the opposite edge.
## Pure static helpers — no nodes, fully unit-testable.

## Order matters: it is the classic Pac-Man tie-break order for ghosts (up, left, down, right).
const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT]


## Bring any cell (even negative or too large) back into the grid.
static func wrap_cell(cell: Vector2i, size: Vector2i) -> Vector2i:
	return Vector2i(posmod(cell.x, size.x), posmod(cell.y, size.y))


## Same for pixel positions; world_size = grid size * tile size.
static func wrap_position(pos: Vector2, world_size: Vector2) -> Vector2:
	return Vector2(fposmod(pos.x, world_size.x), fposmod(pos.y, world_size.y))


## Shortest way from a to b on the torus: each axis may go "through the edge".
static func torus_delta(a: Vector2i, b: Vector2i, size: Vector2i) -> Vector2i:
	return Vector2i(_shortest_axis(b.x - a.x, size.x), _shortest_axis(b.y - a.y, size.y))


static func torus_distance_sq(a: Vector2i, b: Vector2i, size: Vector2i) -> int:
	var d := torus_delta(a, b, size)
	return d.x * d.x + d.y * d.y


## Pixel distance on the torus (used for ghost ↔ player contact).
static func torus_pixel_distance(a: Vector2, b: Vector2, world_size: Vector2) -> float:
	var dx := absf(a.x - b.x)
	var dy := absf(a.y - b.y)
	dx = minf(dx, world_size.x - dx)
	dy = minf(dy, world_size.y - dy)
	return Vector2(dx, dy).length()


static func cell_center(cell: Vector2i, tile: int) -> Vector2:
	return Vector2(cell) * tile + Vector2.ONE * (tile * 0.5)


static func pos_to_cell(pos: Vector2, tile: int) -> Vector2i:
	return Vector2i(floori(pos.x / tile), floori(pos.y / tile))


static func _shortest_axis(d: int, n: int) -> int:
	d = posmod(d, n)
	if d * 2 > n:
		d -= n
	return d
