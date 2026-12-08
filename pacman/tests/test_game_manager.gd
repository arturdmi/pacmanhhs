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
	game.esc_quits = false  # Esc must not end the test run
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
	assert_true(game.game_over_screen.visible, "Zeugnis is shown")
	assert_true(game.game_over_screen.text().contains(GameManager.TEACHERS[0]["name"]), "says who caught you")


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


func test_pause_menu_opens_and_closes() -> void:
	_load(GRADES_MAP)
	game.start_playing(Vector2i.RIGHT)
	game.toggle_pause()
	assert_true(game.pause_menu.visible)
	assert_true(game.pause_menu.resume_button.has_focus(), "keyboard focus on 'Weiter'")
	game.pause_menu.resume_pressed.emit()
	assert_false(game.pause_menu.visible)
	assert_eq(game.state, GameManager.State.PLAYING)


func test_pause_menu_restart_starts_fresh() -> void:
	_load(GRADES_MAP)
	game.start_playing(Vector2i.RIGHT)
	_run(0.5)
	game.toggle_pause()
	game.pause_menu.restart_pressed.emit()
	assert_eq(game.session.score, 0)
	assert_false(game.pause_menu.visible)
	assert_true(game.main_menu.visible, "back on the title screen")


func test_title_screen_only_before_first_key() -> void:
	_load(GRADES_MAP)
	assert_true(game.main_menu.visible)
	game.start_playing(Vector2i.RIGHT)
	assert_false(game.main_menu.visible)


func test_zeugnis_buttons() -> void:
	_load(["#########", "#P.....G#", "#########"])
	game.session.lives = 1
	game.start_playing(Vector2i.RIGHT)
	game.session.lose_life()
	game._start_dying()
	await _wait_death()
	assert_true(game.game_over_screen.visible)
	assert_true(game.game_over_screen.again_button.has_focus(), "Enter = nochmal")
	_run(5.0)
	var countdown := game.game_over_screen._countdown.text
	assert_true(countdown.contains("15") or countdown.contains("16"), countdown)  # 20 s minus 5 s
	game.game_over_screen.again_pressed.emit()
	assert_false(game.game_over_screen.visible)
	assert_eq(game.state, GameManager.State.READY)


func test_bad_grades_are_named_on_zeugnis() -> void:
	_load(["#########", "#Pxxxx..#", "#######.#", "#######G#", "#########"])
	game.session.lives = 1
	game.start_playing(Vector2i.RIGHT)
	_run(1.5)
	await _wait_death()
	assert_true(game.game_over_screen.text().contains(GameManager.CAUGHT_BY_BAD_GRADES))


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


func test_ghosts_use_team_pictures() -> void:
	game.new_game()
	for i in game.ghosts.size():
		var g := game.ghosts[i]
		assert_eq(g.display_name, GameManager.TEACHERS[i]["name"])
		assert_true(g.sprite() is Sprite2D, "%s has a picture" % g.display_name)
		var size: Vector2 = (g.sprite() as Sprite2D).get_rect().size * g.sprite().scale
		assert_almost_eq(maxf(size.x, size.y), float(game.level.tile_size), 0.1, "scaled to one cell")


func test_exit_without_launcher_goes_back_to_title() -> void:
	_load(GRADES_MAP)
	game.start_playing(Vector2i.RIGHT)
	_run(0.5)
	game.toggle_pause()
	game.pause_menu.exit_pressed.emit()
	assert_true(is_instance_valid(game) and game.is_inside_tree(), "game keeps running")
	assert_true(game.main_menu.visible, "title screen = our 'Spielauswahl' until the launcher exists")
	assert_false(game.pause_menu.visible)
	assert_eq(game.session.score, 0)


func test_fullscreen_toggle_is_safe_without_a_window() -> void:
	game.toggle_fullscreen()  # headless: no real window, must not crash
	game.toggle_fullscreen()
	assert_true(InputMap.has_action("toggle_fullscreen"), "F11 action exists")
	assert_eq(ProjectSettings.get_setting("display/window/size/mode"), DisplayServer.WINDOW_MODE_FULLSCREEN, "starts in fullscreen")


func _press(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	game._unhandled_input(e)


func test_esc_asks_before_quitting() -> void:
	_load(GRADES_MAP)
	var quit := [false]
	game.quit_requested.connect(func() -> void: quit[0] = true)
	_press("back_to_menu")
	assert_true(game.quit_dialog.visible, "Esc shows 'Spiel wirklich beenden?'")
	assert_false(quit[0], "nothing closes before the answer")
	assert_true(game.quit_dialog.no_button.has_focus(), "'Nein' is the default (safe) choice")
	game.quit_dialog.yes_button.pressed.emit()
	assert_true(quit[0], "'Ja, beenden' closes the game")
	assert_false(game.quit_dialog.visible)
	assert_true(game.esc_quits == false, "(quitting itself is switched off in tests)")


func test_quit_question_freezes_the_game_and_nein_continues() -> void:
	_load(GRADES_MAP)
	var quit := [false]
	game.quit_requested.connect(func() -> void: quit[0] = true)
	game.start_playing(Vector2i.RIGHT)
	var start: Vector2 = game.player.position
	_press("back_to_menu")
	_press("pause")
	assert_eq(game.state, GameManager.State.PLAYING, "P is ignored while the question is open")
	for i in 30:
		game.advance(DT)
	assert_eq(game.player.position, start, "player stands still while asked")
	_press("back_to_menu")
	assert_false(game.quit_dialog.visible, "Esc twice = Nein")
	assert_false(quit[0])
	for i in 30:
		game.advance(DT)
	assert_ne(game.player.position, start, "game goes on after Nein")


func test_quit_question_on_top_of_pause_menu() -> void:
	_load(GRADES_MAP)
	game.start_playing(Vector2i.RIGHT)
	game.toggle_pause()
	_press("back_to_menu")
	assert_true(game.quit_dialog.visible and game.pause_menu.visible)
	game.quit_dialog.no_button.pressed.emit()
	assert_eq(game.state, GameManager.State.PAUSED, "Nein returns to the pause menu")
	assert_true(game.pause_menu.resume_button.has_focus(), "keyboard focus goes back to 'Weiter'")


func test_forgotten_quit_question_resets_for_next_guest() -> void:
	_load(GRADES_MAP)
	game.session.collect_good()
	_press("back_to_menu")
	for i in int(GameManager.IDLE_RESET_TIME / DT) + 2:
		game.advance(DT)
	assert_false(game.quit_dialog.visible, "question closes by itself")
	assert_eq(game.session.score, 0, "fresh game for the next guest")
