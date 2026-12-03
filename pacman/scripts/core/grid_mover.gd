class_name GridMover
extends RefCounted
## Tile-based movement on a cyclic grid, shared by the player and the ghosts.
## - Turns are decided only at cell centers (decide callback).
## - Moving over the map edge wraps around (torus).
## - Pure logic: the owner node copies `position` to itself after step().

signal cell_entered(cell: Vector2i)  ## Fired when the mover crosses into a new cell.

var tile: int
var grid_size: Vector2i
var world_size: Vector2
var position := Vector2.ZERO
var direction := Vector2i.ZERO
var speed := 80.0  ## Pixels per second.

## func(cell: Vector2i) -> bool — is this (already wrapped) cell free?
var is_walkable: Callable = func(_cell: Vector2i) -> bool: return true
## func(cell: Vector2i, current: Vector2i) -> Vector2i — wanted direction at a cell center.
var decide: Callable = func(_cell: Vector2i, current: Vector2i) -> Vector2i: return current


func _init(tile_size: int, size: Vector2i) -> void:
	tile = tile_size
	grid_size = size
	world_size = Vector2(size * tile_size)


func cell() -> Vector2i:
	return GridMath.wrap_cell(GridMath.pos_to_cell(position, tile), grid_size)


func center_of(c: Vector2i) -> Vector2:
	return GridMath.cell_center(c, tile)


func place_at(c: Vector2i) -> void:
	position = center_of(GridMath.wrap_cell(c, grid_size))
	direction = Vector2i.ZERO


func can_move(from_cell: Vector2i, dir: Vector2i) -> bool:
	if dir == Vector2i.ZERO:
		return false
	return is_walkable.call(GridMath.wrap_cell(from_cell + dir, grid_size))


func is_at_center() -> bool:
	return position.distance_to(center_of(cell())) < 0.01


## 180° turn, allowed anywhere in a corridor.
func reverse() -> void:
	direction = -direction


## Key pressed a few pixels after passing a junction: snap back and turn anyway.
func try_late_turn(wanted: Vector2i, tolerance: float) -> bool:
	if direction == Vector2i.ZERO or wanted == Vector2i.ZERO:
		return false
	if wanted == direction or wanted == -direction:
		return false
	var c := cell()
	var past := (position - center_of(c)).dot(Vector2(direction))  # > 0: center already passed
	if past <= 0.0 or past > tolerance or not can_move(c, wanted):
		return false
	position = center_of(c)
	direction = wanted
	return true


func step(delta: float) -> void:
	var remaining := speed * delta
	for _guard in 64:  # bounded loop: never hangs, even with a huge delta
		if is_at_center():
			position = center_of(cell())
			var here := cell()
			var wanted: Vector2i = decide.call(here, direction)
			if can_move(here, wanted):
				direction = wanted
			elif not can_move(here, direction):
				direction = Vector2i.ZERO
		if direction == Vector2i.ZERO or remaining <= 0.0:
			return
		var before := cell()
		var dist := _distance_to_next_center()
		var move := minf(remaining, dist)
		position = GridMath.wrap_position(position + Vector2(direction) * move, world_size)
		remaining -= move
		if cell() != before:
			cell_entered.emit(cell())


func _distance_to_next_center() -> float:
	var axis_pos := position.dot(Vector2(direction))  # signed coordinate along the movement axis
	var passed := fposmod(axis_pos - tile * 0.5, tile)  # distance travelled since the last center
	return tile - passed
