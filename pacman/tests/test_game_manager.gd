extends TestCase
## Integration tests: the real main scene, small custom maps, time driven by advance().

const MAIN := preload("res://scenes/main/main.tscn")
const HS_PATH := "user://test_game_highscores.cfg"
const DT := 1.0 / 60.0
const GRADES_MAP := ["#######", "#P...##", "####.##", "####G##", "#######"]

var game: GameManager


func before_each() -> void:
	DirAccess.remove_absolute(HS_PATH)
	game = MAIN.instantiate()
	game.autostart = false
	game.manual_step = true
	game.exit_quits_app = false
	game.highscores = Highscores.new(HS_PATH)
	tree.root.add_child(game)


func after_each() -> void:
	game.free()
	DirAccess.remove_absolute(HS_PATH)


## Load a map; teachers stay in the ghost house unless `free_teachers` lists their indices.
func _load(rows: Array, free_teachers: Array = []) -> void:
	game.play_custom_level(LevelData.parse(PackedStringArray(rows), "Test"))
	_prepare_actors(free_teachers)


func _prepare_actors(free_teachers: Array) -> void:
	game.player.use_keyboard = false
	game.player.death_time = 0.05
	for i in game.ghosts.size():
		game.ghosts[i].release_delay = 0.0 if free_teachers.has(i) else 9999.0
		game.ghosts[i].reset()


func _run(seconds: float) -> void:
	for i in roundi(seconds / DT):
		game.advance(DT)


func _wait_death() -> void:
	await game.player.death_animation_finished


func test_waits_for_first_key() -> void:
	_load(["#######", "#P...G#", "#######"])
	_run(5.0)
	assert_eq(game.state, GameManager.State.READY, "never starts on its own")
	game.start_playing(Vector2i.RIGHT)
	assert_eq(game.state, GameManager.State.PLAYING)


func test_good_grade_gives_score() -> void:
	_load(GRADES_MAP)
	game.start_playing(Vector2i.RIGHT)
	_run(0.5)
	assert_gt(game.session.score, 0)
	assert_eq(game.level.item_at(Vector2i(2, 1)), LevelData.Item.NONE, "grade was taken")


func test_bad_grade_costs_hp() -> void:
	_load(["#######", "#Px..##", "####.##", "####G##", "#######"])
	game.start_playing(Vector2i.RIGHT)
	_run(0.5)
	assert_eq(game.session.health, GameSession.MAX_HEALTH - int(game.settings["bad_grade_damage"]))
	assert_eq(game.session.lives, GameSession.START_LIVES)


func test_hp_zero_by_bad_grades_costs_a_life() -> void:
	_load(["#########", "#Pxxxx..#", "#######.#", "#######G#", "#########"])
	game.start_playing(Vector2i.RIGHT)
	_run(1.5)
	assert_eq(game.state, GameManager.State.DYING)
	await _wait_death()
	assert_eq(game.session.lives, GameSession.START_LIVES - 1)
	assert_eq(game.session.health, GameSession.MAX_HEALTH)
	assert_eq(game.state, GameManager.State.READY)
	assert_eq(game.player.get_tile(), Vector2i(1, 1), "back at spawn")


func test_sandwich_heals() -> void:
	_load(["#########", "#Px.B...#", "#######.#", "#######G#", "#########"])
	game.start_playing(Vector2i.RIGHT)
	_run(0.8)
	assert_eq(game.session.health, GameSession.MAX_HEALTH)


func test_teacher_contact_costs_a_life() -> void:
	_load(["#########", "#P.....G#", "#########"], [0])
	game.start_playing(Vector2i.RIGHT)
	_run(2.0)
	assert_eq(game.session.lives, GameSession.START_LIVES - 1)
	assert_eq(game.state, GameManager.State.DYING)
	await _wait_death()
	assert_eq(game.state, GameManager.State.READY)


func test_spickzettel_lets_you_catch_teachers() -> void:
	_load(["##########", "#PS.....G#", "##########"], [0])
	game.start_playing(Vector2i.RIGHT)
	_run(0.3)
	assert_true(game.ghosts[0].is_frightened(), "teacher is scared")
	for i in 180:  # up to 3 s until the student catches the teacher
		game.advance(DT)
		if game.ghosts[0].mode == GhostBrain.Mode.EATEN:
			break
	assert_eq(game.ghosts[0].mode, GhostBrain.Mode.EATEN, "teacher was caught → Nachsitzen")
	assert_true(game.session.score >= GameSession.CHEAT_SHEET_POINTS + GameSession.GHOST_POINTS[0])
	assert_eq(game.session.lives, GameSession.START_LIVES)


func test_three_catches_mean_game_over_and_highscore() -> void:
	_load(["#########", "#P.....G#", "#########"], [0])
	for round_i in GameSession.START_LIVES:
		game.start_playing(Vector2i.RIGHT)
		_run(0.05)
		_prepare_actors([0])
		_run(2.0)
		await _wait_death()
	assert_eq(game.state, GameManager.State.GAME_OVER)
	assert_true(game.session.is_over)
	assert_eq(game.last_rank, 1, "first score on an empty list is rank 1")
	assert_true(game.hud.message_text().contains("ZEUGNIS"))


func test_game_over_returns_to_fresh_game() -> void:
	_load(["#########", "#P.....G#", "#########"])
	game.session.lives = 1
	game.start_playing(Vector2i.RIGHT)
	game.session.lose_life()
	game._start_dying()
	await _wait_death()
	assert_eq(game.state, GameManager.State.GAME_OVER)
	_run(GameManager.GAME_OVER_RESET_TIME + 0.1)
	assert_eq(game.state, GameManager.State.READY)
	assert_true(game.waiting_for_start)
	assert_eq(game.session.lives, GameSession.START_LIVES)


func test_level_clear_goes_to_next_level() -> void:
	_load(["######", "#P..##", "### ##", "###G##", "######"])
	var started: Array[int] = []
	game.level_started.connect(func(n: int, _t: String) -> void: started.append(n))
	game.start_playing(Vector2i.RIGHT)
	_run(1.0)
	assert_eq(game.state, GameManager.State.LEVEL_CLEAR)
	_run(GameManager.LEVEL_CLEAR_TIME + 0.1)
	assert_eq(game.level_number, 1)
	assert_eq(started, [1] as Array[int])
	assert_eq(game.level.remaining(LevelData.Item.GOOD), 2, "grades are back in the next level")
	_prepare_actors([])
	_run(GameManager.READY_TIME + 0.1)
	assert_eq(game.state, GameManager.State.PLAYING, "later levels start by themselves")


func test_player_wraps_through_tunnel() -> void:
	_load(["#####G#", "P......", "#######"])
	game.start_playing(Vector2i.LEFT)
	_run(0.5)
	assert_gt(game.player.get_tile().x, 3, "left the map on the left, came back on the right")


func test_new_game_resets_everything() -> void:
	_load(["#######", "#P.x.##", "####.##", "####G##", "#######"])
	game.start_playing(Vector2i.RIGHT)
	_run(1.0)
	assert_gt(game.session.score, 0)
	game.new_game()
	assert_eq(game.session.score, 0)
	assert_eq(game.session.health, GameSession.MAX_HEALTH)
	assert_eq(game.level.remaining(LevelData.Item.GOOD), 3)
	assert_eq(game.level.remaining(LevelData.Item.BAD), 1)
	assert_eq(game.player.get_tile(), Vector2i(1, 1))
	assert_eq(game.state, GameManager.State.READY)


func test_idle_guest_gets_reset() -> void:
	_load(GRADES_MAP)
	game.start_playing(Vector2i.RIGHT)
	_run(1.0)
	assert_gt(game.session.score, 0)
	_run(GameManager.IDLE_RESET_TIME)
	assert_eq(game.session.score, 0, "walked away → fresh game for the next guest")
	assert_true(game.waiting_for_start)


func test_pause_freezes_everything() -> void:
	_load(GRADES_MAP)
	game.start_playing(Vector2i.RIGHT)
	_run(0.1)
	game.toggle_pause()
	var pos := game.player.position
	_run(1.0)
	assert_eq(game.player.position, pos)
	game.toggle_pause()
	assert_eq(game.state, GameManager.State.PLAYING)


func test_exit_signal_for_launcher() -> void:
	_load(GRADES_MAP)
	var asked := [false]
	game.exit_requested.connect(func() -> void: asked[0] = true)
	game.exit_to_launcher()
	assert_true(asked[0])


func test_real_catalog_level_boots() -> void:
	game.new_game()
	assert_true(game.level.data.is_valid())
	assert_eq(game.ghosts.size(), GameManager.TEACHERS.size())
	assert_gt(game.level.remaining(LevelData.Item.GOOD), 100)
	game.start_playing(Vector2i.LEFT)
	game.player.use_keyboard = false
	_run(3.0)  # smoke test: the real level runs a few seconds without errors
	assert_true(game.state in [GameManager.State.PLAYING, GameManager.State.DYING])


func _sheet_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c: Vector2i in game.level.data.items:
		if game.level.data.items[c] == LevelData.Item.CHEAT_SHEET:
			out.append(c)
	out.sort()
	return out


func test_catalog_levels_get_random_spickzettel() -> void:
	game.random_seed = 5
	game.new_game()
	var first := _sheet_cells()
	assert_eq(first.size(), int(game.settings["cheat_sheets"]))
	assert_eq(game.level.remaining(LevelData.Item.CHEAT_SHEET), first.size(), "visible on the map")
	game.new_game()
	assert_eq(_sheet_cells(), first, "same seed → same layout")
	game.random_seed = 6
	game.new_game()
	assert_ne(_sheet_cells(), first, "other seed → new layout")


func test_custom_maps_keep_their_spickzettel() -> void:
	_load(["##########", "#PS.....G#", "##########"])
	assert_eq(game.level.item_at(Vector2i(2, 1)), LevelData.Item.CHEAT_SHEET)


func test_pause_and_game_over_dim_the_screen() -> void:
	_load(GRADES_MAP)
	game.start_playing(Vector2i.RIGHT)
	game.toggle_pause()
	assert_true(game.hud.is_dimmed())
	game.toggle_pause()
	assert_false(game.hud.is_dimmed())


func test_hud_shows_remaining_grades() -> void:
	_load(GRADES_MAP)
	assert_eq(game.hud._remaining.text, "Noch 4 × 1.0")
	game.start_playing(Vector2i.RIGHT)
	_run(0.3)
	assert_eq(game.hud._remaining.text, "Noch 3 × 1.0")


func test_camera_fits_maze_between_panels() -> void:
	game.new_game()
	var view := game.get_viewport_rect().size
	var maze := game.level.world_size() * game.camera.zoom
	assert_true(maze.x <= view.x - 2.0 * Hud.PANEL_WIDTH + 0.5, "maze not under the side panels")
	assert_true(maze.y <= view.y + 0.5)
