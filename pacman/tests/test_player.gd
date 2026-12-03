extends TestCase
## Player node: buffered input, reversing, death animation signals, reset.

const MAP := ["#######", "#P....#", "#.###.#", "#..G..#", "#######"]
const DT := 1.0 / 60.0

var level: Level
var player: Player


func before_each() -> void:
	level = Level.new()
	tree.root.add_child(level)
	var data := LevelData.parse(PackedStringArray(MAP), "Test")
	level.load_data(data)
	player = preload("res://scenes/player/player.tscn").instantiate()
	player.use_keyboard = false
	player.death_time = 0.05
	level.add_child(player)
	player.setup(level, data.player_spawn)


func after_each() -> void:
	level.free()


func _run(seconds: float) -> void:
	for i in roundi(seconds / DT):
		player.tick(DT)


func test_starts_at_spawn_facing_left() -> void:
	assert_eq(player.get_tile(), Vector2i(1, 1))
	assert_eq(player.next_direction, player.start_direction)


func test_moves_in_buffered_direction() -> void:
	player.set_input_direction(Vector2i.RIGHT)
	_run(0.5)
	assert_eq(player.get_tile(), Vector2i(3, 1))
	assert_eq(player.direction, Vector2i.RIGHT)


func test_reverses_immediately() -> void:
	player.set_input_direction(Vector2i.RIGHT)
	_run(0.3)
	player.set_input_direction(Vector2i.LEFT)
	_run(DT)
	assert_eq(player.direction, Vector2i.LEFT)


func test_cell_entered_is_forwarded() -> void:
	var cells: Array[Vector2i] = []
	player.cell_entered.connect(func(c: Vector2i) -> void: cells.append(c))
	player.set_input_direction(Vector2i.RIGHT)
	_run(0.5)
	assert_eq(cells, [Vector2i(2, 1), Vector2i(3, 1)] as Array[Vector2i])


func test_death_stops_movement_and_signals() -> void:
	player.set_input_direction(Vector2i.RIGHT)
	_run(0.1)
	var signals := [0]
	player.died.connect(func() -> void: signals[0] += 1)
	player.die()
	assert_false(player.is_alive)
	var pos := player.position
	_run(0.5)
	assert_eq(player.position, pos, "dead players do not move")
	await player.death_animation_finished
	assert_eq(signals[0], 1)


func test_reset_after_death() -> void:
	player.set_input_direction(Vector2i.RIGHT)
	_run(0.5)
	player.die()
	await player.death_animation_finished
	player.reset()
	assert_true(player.is_alive)
	assert_eq(player.get_tile(), Vector2i(1, 1))
