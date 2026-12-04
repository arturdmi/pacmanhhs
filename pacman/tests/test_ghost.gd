extends TestCase
## Ghost node: release delay, timetable switch, Spickzettel and "Nachsitzen".

const MAP := ["#########", "#P......#", "#.#####.#", "#...G...#", "#########"]
const DT := 1.0 / 60.0

var level: Level
var player: Player
var ghost: Ghost


func before_each() -> void:
	level = Level.new()
	tree.root.add_child(level)
	var data := LevelData.parse(PackedStringArray(MAP), "Test")
	level.load_data(data)
	player = preload("res://scenes/player/player.tscn").instantiate()
	level.add_child(player)
	player.setup(level, data.player_spawn)
	ghost = preload("res://scenes/enemies/ghost.tscn").instantiate()
	level.add_child(ghost)
	var brain := GhostBrain.new(GhostBrain.Personality.CHASER, Vector2i(8, 0), data.ghost_spawns[0], 1)
	ghost.setup(level, player, data.ghost_spawns[0], brain, 60.0, 0.0)


func after_each() -> void:
	level.free()


func _run(seconds: float) -> void:
	for i in roundi(seconds / DT):
		ghost.tick(DT)


func test_waits_in_house_during_release_delay() -> void:
	ghost.release_delay = 1.0
	ghost.reset()
	_run(0.5)
	assert_eq(ghost.get_tile(), Vector2i(4, 3))
	_run(1.0)
	assert_ne(ghost.get_tile(), Vector2i(4, 3))


func test_chases_player_in_chase_mode() -> void:
	ghost.set_schedule_mode(GhostBrain.Mode.CHASE)
	var start := GridMath.torus_distance_sq(ghost.get_tile(), player.get_tile(), level.data.size)
	_run(1.5)
	assert_true(GridMath.torus_distance_sq(ghost.get_tile(), player.get_tile(), level.data.size) < start, "got closer")


func test_timetable_switch_turns_ghost_around() -> void:
	_run(0.3)
	var dir := ghost.mover.direction
	ghost.set_schedule_mode(GhostBrain.Mode.CHASE)
	assert_eq(ghost.mover.direction, -dir)
	assert_eq(ghost.mode, GhostBrain.Mode.CHASE)


func test_frightened_runs_out() -> void:
	ghost.frighten(1.0)
	assert_true(ghost.is_frightened())
	assert_false(ghost.is_dangerous())
	_run(1.2)
	assert_false(ghost.is_frightened())
	assert_true(ghost.is_dangerous())


func test_frightened_is_slower() -> void:
	ghost.frighten(5.0)
	_run(0.1)
	assert_almost_eq(ghost.mover.speed, 30.0)


func test_eaten_ghost_returns_home_and_revives() -> void:
	_run(0.5)  # leave the house
	ghost.frighten(5.0)
	ghost.get_eaten()
	assert_false(ghost.is_dangerous())
	for i in 600:
		ghost.tick(DT)
		if ghost.mode != GhostBrain.Mode.EATEN:
			break
	assert_eq(ghost.mode, ghost.schedule_mode, "back from Nachsitzen")
	assert_eq(ghost.get_tile(), ghost.brain.home)


func test_eaten_ghost_ignores_new_spickzettel() -> void:
	ghost.get_eaten()
	ghost.frighten(5.0)
	assert_eq(ghost.mode, GhostBrain.Mode.EATEN)


func test_scared_ghost_runs_home() -> void:
	_run(1.5)  # leave the house and wander off
	var away := GridMath.torus_distance_sq(ghost.get_tile(), ghost.brain.home, level.data.size)
	assert_gt(away, 0, "ghost left the house first")
	ghost.frighten(10.0)
	var closest := away
	for i in 480:  # scared ghosts move at half speed
		ghost.tick(DT)
		closest = mini(closest, GridMath.torus_distance_sq(ghost.get_tile(), ghost.brain.home, level.data.size))
	assert_true(closest <= 4, "scared ghost reached the ghost house area (≤ 2 cells), closest %d" % closest)
	assert_true(closest < away, "got closer to home")
