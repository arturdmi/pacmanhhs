class_name GhostBrain
extends RefCounted
## Decision logic of one teacher (ghost). Pure: no nodes, deterministic with a seed.
##
## Personalities (classic Pac-Man, school edition):
##   CHASER     Mathe-Lehrer    – heads straight for the player.
##   AMBUSHER   Deutsch-Lehrerin – aims 4 cells ahead of the player.
##   PATROLLER  Sport-Lehrer    – runs laps to random spots, fast and unpredictable.
##   SHY        Hausmeister     – chases from afar, gives up when closer than 8 cells.
## All distances are measured on the torus, so teachers also chase you through the map edge.

enum Personality { CHASER, AMBUSHER, PATROLLER, SHY }
enum Mode { SCATTER, CHASE, FRIGHTENED, EATEN }

const AMBUSH_LOOKAHEAD := 4
const SHY_RADIUS := 8

var personality: Personality
var scatter_corner: Vector2i  ## Target during SCATTER ("Pause").
var home: Vector2i            ## Ghost house, target when EATEN.
var rng := RandomNumberGenerator.new()
var _patrol_target := Vector2i.ZERO


func _init(p: Personality = Personality.CHASER, corner := Vector2i.ZERO, home_cell := Vector2i.ZERO, seed_value := 0) -> void:
	personality = p
	scatter_corner = corner
	home = home_cell
	rng.seed = seed_value


func target_cell(mode: Mode, ghost_cell: Vector2i, player_cell: Vector2i, player_dir: Vector2i, grid_size: Vector2i) -> Vector2i:
	match mode:
		Mode.SCATTER:
			return scatter_corner
		Mode.EATEN:
			return home
		Mode.FRIGHTENED:
			return ghost_cell  # unused: frightened ghosts move randomly
	match personality:
		Personality.AMBUSHER:
			return GridMath.wrap_cell(player_cell + player_dir * AMBUSH_LOOKAHEAD, grid_size)
		Personality.PATROLLER:
			if ghost_cell == _patrol_target or GridMath.torus_distance_sq(ghost_cell, _patrol_target, grid_size) <= 1:
				_patrol_target = Vector2i(rng.randi_range(0, grid_size.x - 1), rng.randi_range(0, grid_size.y - 1))
			return _patrol_target
		Personality.SHY:
			if GridMath.torus_distance_sq(ghost_cell, player_cell, grid_size) > SHY_RADIUS * SHY_RADIUS:
				return player_cell
			return scatter_corner
	return player_cell  # CHASER


## Pick a direction at a cell center: never reverse (unless it is a dead end),
## never into a wall, closest to the target. Frightened = random allowed direction.
func choose_direction(cell: Vector2i, current: Vector2i, target: Vector2i, is_walkable: Callable, grid_size: Vector2i, frightened := false) -> Vector2i:
	var options: Array[Vector2i] = []
	for d in GridMath.DIRECTIONS:
		if current != Vector2i.ZERO and d == -current:
			continue
		if is_walkable.call(GridMath.wrap_cell(cell + d, grid_size)):
			options.append(d)
	if options.is_empty():
		return -current  # dead end: turn around
	if frightened:
		return options[rng.randi_range(0, options.size() - 1)]
	var best := options[0]
	var best_dist := GridMath.torus_distance_sq(GridMath.wrap_cell(cell + best, grid_size), target, grid_size)
	for d in options:
		var dist := GridMath.torus_distance_sq(GridMath.wrap_cell(cell + d, grid_size), target, grid_size)
		if dist < best_dist:
			best = d
			best_dist = dist
	return best
