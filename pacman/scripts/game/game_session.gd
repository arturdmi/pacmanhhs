class_name GameSession
extends RefCounted
## All numbers of one guest's game: score, HP, lives, combo and the grade average ("Zeugnis").
## Pure logic without nodes — the GameManager calls it, the HUD listens to its signals.

signal score_changed(score: int)
signal health_changed(health: int, max_health: int)
signal lives_changed(lives: int)
signal life_lost(lives_left: int)
signal combo_changed(multiplier: int)
signal extra_life_awarded(lives: int)
signal game_over(final_score: int)

const MAX_HEALTH := 100
const START_LIVES := 3
const MAX_LIVES := 5
const GOOD_GRADE_POINTS := 10
const CHEAT_SHEET_POINTS := 50
const GHOST_POINTS: Array[int] = [200, 400, 800, 1600]  ## 1st, 2nd, 3rd, 4th teacher per Spickzettel.
const SANDWICH_HEAL := 25
const EXTRA_LIFE_EVERY := 1000   ## "Versetzung": one extra life every 1000 points.
const COMBO_WINDOW := 0.6        ## Seconds between two 1.0 grades to keep the combo running.
const MAX_COMBO := 5

var score := 0
var health := MAX_HEALTH
var lives := START_LIVES
var combo := 1
var is_over := false
var grades: Array[float] = []    ## Every grade the player touched, for the average.

var _time := 0.0
var _last_good_time := -INF
var _ghost_chain := 0
var _next_extra_life := EXTRA_LIFE_EVERY


## New guest: everything back to the start.
func reset() -> void:
	score = 0
	health = MAX_HEALTH
	lives = START_LIVES
	combo = 1
	is_over = false
	grades.clear()
	_time = 0.0
	_last_good_time = -INF
	_ghost_chain = 0
	_next_extra_life = EXTRA_LIFE_EVERY
	score_changed.emit(score)
	health_changed.emit(health, MAX_HEALTH)
	lives_changed.emit(lives)
	combo_changed.emit(combo)


## Call every frame while playing: the combo runs out after COMBO_WINDOW.
func advance_time(delta: float) -> void:
	_time += delta
	if combo > 1 and _time - _last_good_time > COMBO_WINDOW:
		combo = 1
		combo_changed.emit(combo)


## Grade 1.0 picked up. Returns the points it gave (combo included).
func collect_good() -> int:
	if is_over:
		return 0
	combo = mini(combo + 1, MAX_COMBO) if _time - _last_good_time <= COMBO_WINDOW else 1
	_last_good_time = _time
	combo_changed.emit(combo)
	grades.append(1.0)
	var points := GOOD_GRADE_POINTS * combo
	_add_score(points)
	return points


## Grade 5.0 picked up. Returns true if this cost a life (HP reached 0).
func collect_bad(damage: int) -> bool:
	if is_over:
		return false
	grades.append(5.0)
	if combo != 1:
		combo = 1
		combo_changed.emit(combo)
	return take_damage(damage)


## Returns true if a life was lost.
func take_damage(amount: int) -> bool:
	if is_over:
		return false
	health = maxi(health - amount, 0)
	health_changed.emit(health, MAX_HEALTH)
	if health == 0:
		lose_life()
		return true
	return false


func heal(amount: int = SANDWICH_HEAL) -> void:
	if is_over:
		return
	health = mini(health + amount, MAX_HEALTH)
	health_changed.emit(health, MAX_HEALTH)


func collect_cheat_sheet() -> void:
	_ghost_chain = 0
	_add_score(CHEAT_SHEET_POINTS)


## A frightened teacher was caught. Points double per teacher during one Spickzettel.
func eat_ghost() -> int:
	var points := GHOST_POINTS[mini(_ghost_chain, GHOST_POINTS.size() - 1)]
	_ghost_chain += 1
	_add_score(points)
	return points


## Caught by a teacher or HP at 0: one life less, HP full again.
func lose_life() -> void:
	if is_over:
		return
	lives = maxi(lives - 1, 0)
	health = MAX_HEALTH
	lives_changed.emit(lives)
	health_changed.emit(health, MAX_HEALTH)
	life_lost.emit(lives)
	if lives == 0:
		is_over = true
		game_over.emit(score)


## Average of all grades touched; 0.0 = nothing collected yet.
func grade_average() -> float:
	if grades.is_empty():
		return 0.0
	var sum := 0.0
	for g in grades:
		sum += g
	return sum / grades.size()


## Text for the final "Zeugnis".
static func verdict(average: float) -> String:
	if average <= 0.0:
		return "Kein Zeugnis – nichts gesammelt"
	if average <= 1.5:
		return "Sehr gut – Klassenbeste(r)!"
	if average <= 2.5:
		return "Gut – weiter so!"
	if average <= 3.5:
		return "Befriedigend"
	if average <= 4.5:
		return "Ausreichend – knapp versetzt"
	return "Mangelhaft – Ehrenrunde!"


func _add_score(points: int) -> void:
	score += points
	score_changed.emit(score)
	while score >= _next_extra_life:
		_next_extra_life += EXTRA_LIFE_EVERY
		if lives < MAX_LIVES:
			lives += 1
			lives_changed.emit(lives)
			extra_life_awarded.emit(lives)
