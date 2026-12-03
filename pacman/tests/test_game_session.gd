extends TestCase
## Score, HP, lives, combo, extra lives and the "Zeugnis".

var s: GameSession


func before_each() -> void:
	s = GameSession.new()


func test_start_values() -> void:
	assert_eq(s.score, 0)
	assert_eq(s.health, GameSession.MAX_HEALTH)
	assert_eq(s.lives, GameSession.START_LIVES)
	assert_false(s.is_over)


func test_good_grade_gives_points() -> void:
	assert_eq(s.collect_good(), GameSession.GOOD_GRADE_POINTS)
	assert_eq(s.score, GameSession.GOOD_GRADE_POINTS)


func test_combo_grows_for_quick_chains() -> void:
	s.collect_good()                 # x1 = 10
	s.advance_time(0.3)
	assert_eq(s.collect_good(), 20)  # x2
	s.advance_time(0.3)
	assert_eq(s.collect_good(), 30)  # x3
	assert_eq(s.combo, 3)


func test_combo_capped() -> void:
	for i in 10:
		s.collect_good()
	assert_eq(s.combo, GameSession.MAX_COMBO)


func test_combo_expires() -> void:
	s.collect_good()
	s.collect_good()
	s.advance_time(GameSession.COMBO_WINDOW + 0.1)
	assert_eq(s.combo, 1)
	assert_eq(s.collect_good(), 10)


func test_bad_grade_costs_hp_and_breaks_combo() -> void:
	s.collect_good()
	s.collect_good()
	assert_false(s.collect_bad(25))
	assert_eq(s.health, 75)
	assert_eq(s.combo, 1)


func test_hp_zero_costs_a_life_and_refills() -> void:
	for i in 3:
		s.collect_bad(25)
	assert_true(s.collect_bad(25), "4th 5.0 empties the HP")
	assert_eq(s.lives, GameSession.START_LIVES - 1)
	assert_eq(s.health, GameSession.MAX_HEALTH)


func test_sandwich_heals_up_to_max() -> void:
	s.take_damage(10)
	s.heal()
	assert_eq(s.health, GameSession.MAX_HEALTH)
	s.take_damage(60)
	s.heal(25)
	assert_eq(s.health, 65)


func test_game_over_after_last_life() -> void:
	var over := [false]
	s.game_over.connect(func(_score: int) -> void: over[0] = true)
	for i in GameSession.START_LIVES:
		s.lose_life()
	assert_true(s.is_over)
	assert_true(over[0])
	assert_eq(s.collect_good(), 0, "no points after game over")


func test_ghost_chain_doubles() -> void:
	s.collect_cheat_sheet()
	assert_eq(s.eat_ghost(), 200)
	assert_eq(s.eat_ghost(), 400)
	assert_eq(s.eat_ghost(), 800)
	assert_eq(s.eat_ghost(), 1600)
	assert_eq(s.eat_ghost(), 1600)
	s.collect_cheat_sheet()
	assert_eq(s.eat_ghost(), 200, "new Spickzettel restarts the chain")


func test_extra_life_every_1000() -> void:
	s.collect_cheat_sheet()  # 50
	for i in 4:
		s.eat_ghost()       # 200+400+800+1600 → 3050 total
	assert_eq(s.lives, GameSession.START_LIVES + 2, "capped at MAX_LIVES (5)")


func test_grade_average_and_verdict() -> void:
	assert_eq(s.grade_average(), 0.0)
	s.collect_good()
	s.collect_good()
	s.collect_good()
	s.collect_bad(10)
	assert_almost_eq(s.grade_average(), 2.0)
	assert_true(GameSession.verdict(1.0).begins_with("Sehr gut"))
	assert_true(GameSession.verdict(5.0).begins_with("Mangelhaft"))
	assert_true(GameSession.verdict(0.0).contains("Kein"))


func test_reset_for_next_guest() -> void:
	s.collect_good()
	s.collect_bad(50)
	s.lose_life()
	s.reset()
	assert_eq(s.score, 0)
	assert_eq(s.lives, GameSession.START_LIVES)
	assert_eq(s.health, GameSession.MAX_HEALTH)
	assert_eq(s.grade_average(), 0.0)
