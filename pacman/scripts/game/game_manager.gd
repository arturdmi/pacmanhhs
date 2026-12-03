class_name GameManager
extends Node2D
## Runs one Pac-Man game at the Messe: levels, states, pickups, teachers, lives, highscores.
##
## Update order per physics frame (deterministic, see advance()):
##   timetable → player moves (pickups via cell_entered) → teachers move → contact check
##
## Messe features:
##   - waits for the first arrow key, so the game never "plays itself"
##   - idle reset: guest walks away → fresh game after IDLE_RESET_TIME
##   - Game Over shows the "Zeugnis" and returns to a fresh game automatically
##   - Esc tells the launcher (browser page) to go back to the game selection

signal state_changed(state: State)
signal level_started(level_number: int, title: String)
signal exit_requested  ## Guest wants back to the game selection.

enum State { READY, PLAYING, DYING, LEVEL_CLEAR, GAME_OVER, PAUSED }

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const GHOST_SCENE := preload("res://scenes/enemies/ghost.tscn")
const READY_TIME := 2.0
const LEVEL_CLEAR_TIME := 2.0
const IDLE_RESET_TIME := 60.0
const GAME_OVER_RESET_TIME := 20.0
const CONTACT_DISTANCE := 0.6        ## In tiles: closer than this = touched.
const RELEASE_DELAYS: Array[float] = [0.0, 2.0, 4.0, 6.0]
const TEACHERS := [
	{"name": "Mathe", "personality": GhostBrain.Personality.CHASER, "color": Color(0.95, 0.2, 0.2)},
	{"name": "Deutsch", "personality": GhostBrain.Personality.AMBUSHER, "color": Color(1.0, 0.55, 0.8)},
	{"name": "Sport", "personality": GhostBrain.Personality.PATROLLER, "color": Color(0.2, 0.9, 0.9)},
	{"name": "Hausmeister", "personality": GhostBrain.Personality.SHY, "color": Color(1.0, 0.6, 0.2)},
]

@export var autostart := true        ## Tests turn this off and call play_custom_level().
@export var manual_step := false     ## Tests drive time themselves via advance(delta).
@export var exit_quits_app := true   ## Desktop build: Esc closes the game.
@export var random_seed := 0         ## 0 = new Spickzettel layout every game; fixed value = same layout (tests).

var session := GameSession.new()
var highscores: Highscores           ## Injected by tests (temp file); created in _ready otherwise.
var state := State.READY
var level_number := 0
var settings := {}
var player: Player
var ghosts: Array[Ghost] = []
var last_rank := 0
var waiting_for_start := true        ## First READY of a game waits for a key.

var _state_time := 0.0
var _idle_time := 0.0
var _paused_from := State.PLAYING
var _mode_time := 0.0
var _schedule_mode := GhostBrain.Mode.SCATTER
var _custom_level: LevelData
var _rng := RandomNumberGenerator.new()

@onready var level: Level = $Level
@onready var hud: Hud = $HUD
@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	if highscores == null:
		highscores = Highscores.new()
	session.score_changed.connect(hud.set_score)
	session.health_changed.connect(hud.set_health)
	session.lives_changed.connect(hud.set_lives)
	session.combo_changed.connect(hud.set_combo)
	level.all_good_grades_collected.connect(_on_level_cleared)
	get_viewport().size_changed.connect(_fit_camera)
	if autostart:
		new_game()


func _physics_process(delta: float) -> void:
	if not manual_step:
		advance(delta)


## New guest: score, lives, HP and level back to the start.
func new_game() -> void:
	session.reset()
	last_rank = 0
	_idle_time = 0.0
	waiting_for_start = true
	if random_seed == 0:
		_rng.randomize()
	else:
		_rng.seed = random_seed
	start_level(0)


## Tests and the sandbox play their own small map instead of the catalog.
func play_custom_level(data: LevelData) -> void:
	_custom_level = data
	new_game()


func start_level(number: int) -> void:
	level_number = number
	settings = LevelCatalog.difficulty(number)
	var data: LevelData = _custom_level
	if data == null:  # catalog level: Spickzettel at new random spots every time
		data = LevelCatalog.load_level(number)
		data.scatter_cheat_sheets(settings["cheat_sheets"], _rng)
	if not data.is_valid():
		push_error("Level %d is broken: %s" % [number, ", ".join(data.errors)])
	level.load_data(data)
	_schedule_mode = GhostBrain.Mode.SCATTER
	_mode_time = 0.0
	_spawn_actors(data)
	hud.set_level_title(data.title)
	hud.set_average(session.grade_average())
	hud.set_remaining(level.remaining(LevelData.Item.GOOD))
	_fit_camera()
	level_started.emit(number, data.title)
	_enter(State.READY)


## Leave the "press a key" screen. dir = first direction (from the key that started it).
func start_playing(dir := Vector2i.ZERO) -> void:
	if state != State.READY:
		return
	waiting_for_start = false
	if dir != Vector2i.ZERO:
		player.set_input_direction(dir)
	_enter(State.PLAYING)


func toggle_pause() -> void:
	if state == State.PLAYING:
		_paused_from = state
		_enter(State.PAUSED)
	elif state == State.PAUSED:
		_enter(_paused_from)


func exit_to_launcher() -> void:
	exit_requested.emit()
	_notify_launcher("exit", session.score)
	if exit_quits_app and not OS.has_feature("web"):
		get_tree().quit()


## One simulation step. Called from _physics_process, or directly by tests.
func advance(delta: float) -> void:
	_state_time += delta
	if state != State.GAME_OVER:
		_idle_time += delta
		var game_started := session.score > 0 or level_number > 0 or not waiting_for_start
		if _idle_time >= IDLE_RESET_TIME and game_started:
			new_game()
			return
	match state:
		State.READY:
			if not waiting_for_start and _state_time >= READY_TIME:
				_enter(State.PLAYING)
		State.PLAYING:
			_play(delta)
		State.LEVEL_CLEAR:
			if _state_time >= LEVEL_CLEAR_TIME:
				start_level(level_number + 1)
		State.GAME_OVER:
			if _state_time >= GAME_OVER_RESET_TIME:
				new_game()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_pressed():
		_idle_time = 0.0
	if event.is_action_pressed("back_to_menu"):
		exit_to_launcher()
	elif event.is_action_pressed("pause"):
		toggle_pause()
	elif state == State.GAME_OVER and event.is_action_pressed("ui_accept"):
		new_game()
	elif state == State.READY and waiting_for_start:
		for action: String in Player.ACTIONS:
			if event.is_action_pressed(action):
				start_playing(Player.ACTIONS[action])


func _play(delta: float) -> void:
	session.advance_time(delta)
	_update_timetable(delta)
	player.tick(delta)
	if state != State.PLAYING:
		return  # a 5.0 or the last 1.0 changed the state during the move
	for g in ghosts:
		g.tick(delta)
	_check_teacher_contacts()


## Ghost timetable: "Pause" (scatter) and "Unterricht" (chase) take turns.
func _update_timetable(delta: float) -> void:
	_mode_time += delta
	var limit: float = settings["scatter_time"] if _schedule_mode == GhostBrain.Mode.SCATTER else settings["chase_time"]
	if _mode_time < limit:
		return
	_mode_time = 0.0
	_schedule_mode = GhostBrain.Mode.CHASE if _schedule_mode == GhostBrain.Mode.SCATTER else GhostBrain.Mode.SCATTER
	for g in ghosts:
		g.set_schedule_mode(_schedule_mode)


func _on_player_cell(cell: Vector2i) -> void:
	if state != State.PLAYING:
		return
	match level.take_item(cell):
		LevelData.Item.GOOD:
			session.collect_good()
		LevelData.Item.BAD:
			if session.collect_bad(settings["bad_grade_damage"]):
				_start_dying()
		LevelData.Item.CHEAT_SHEET:
			session.collect_cheat_sheet()
			for g in ghosts:
				g.frighten(settings["frightened_time"])
		LevelData.Item.SANDWICH:
			session.heal()
	hud.set_average(session.grade_average())
	hud.set_remaining(level.remaining(LevelData.Item.GOOD))


func _check_teacher_contacts() -> void:
	var reach := level.tile_size * CONTACT_DISTANCE
	for g in ghosts:
		if GridMath.torus_pixel_distance(g.position, player.position, level.world_size()) > reach:
			continue
		if g.is_frightened():
			session.eat_ghost()
			g.get_eaten()
		elif g.is_dangerous():
			session.lose_life()
			_start_dying()
			return


func _start_dying() -> void:
	if state == State.DYING:
		return
	_enter(State.DYING)
	player.die()


func _on_death_animation_finished() -> void:
	if session.is_over:
		_game_over()
		return
	player.reset()
	_schedule_mode = GhostBrain.Mode.SCATTER
	_mode_time = 0.0
	for g in ghosts:
		g.schedule_mode = _schedule_mode
		g.reset()
	_enter(State.READY)


func _on_level_cleared() -> void:
	if state == State.PLAYING:
		_enter(State.LEVEL_CLEAR)


func _game_over() -> void:
	var average := session.grade_average()
	last_rank = highscores.submit(session.score, average)
	_enter(State.GAME_OVER)
	hud.show_game_over(session.score, average, GameSession.verdict(average), last_rank, highscores.entries)
	_notify_launcher("score", session.score)


func _enter(new_state: State) -> void:
	state = new_state
	_state_time = 0.0
	match new_state:
		State.READY:
			var hint := "Pfeiltaste drücken!" if waiting_for_start else "Bereit?"
			hud.show_message("%s\n%s" % [level.data.title, hint])
		State.PLAYING, State.DYING:
			hud.hide_message()
		State.LEVEL_CLEAR:
			hud.show_message("Klasse geschafft – versetzt!")
		State.PAUSED:
			hud.show_message("Pause\nP: weiter", Hud.MESSAGE_SIZE, true)
	state_changed.emit(new_state)


func _spawn_actors(data: LevelData) -> void:
	if player == null:
		player = PLAYER_SCENE.instantiate()
		player.z_index = 1
		level.add_child(player)
		player.cell_entered.connect(_on_player_cell)
		player.death_animation_finished.connect(_on_death_animation_finished)
	player.speed = settings["player_speed"]
	player.setup(level, data.player_spawn)

	for g in ghosts:
		g.queue_free()
	ghosts.clear()
	for i in TEACHERS.size():
		var teacher: Dictionary = TEACHERS[i]
		var g: Ghost = GHOST_SCENE.instantiate()
		g.display_name = teacher["name"]
		g.color = teacher["color"]
		g.z_index = 2
		level.add_child(g)
		var spawn := data.ghost_spawns[i % data.ghost_spawns.size()]
		var brain := GhostBrain.new(teacher["personality"], _scatter_corner(i, data.size), spawn, level_number * 10 + i)
		g.setup(level, player, spawn, brain, settings["ghost_speed"], RELEASE_DELAYS[i])
		ghosts.append(g)


## Each teacher has its own corner for the "Pause" (scatter) phase.
func _scatter_corner(index: int, size: Vector2i) -> Vector2i:
	match index:
		0: return Vector2i(size.x - 1, 0)
		1: return Vector2i(0, 0)
		2: return Vector2i(size.x - 1, size.y - 1)
	return Vector2i(0, size.y - 1)


func _fit_camera() -> void:
	if level == null or level.data == null:
		return
	var view := get_viewport_rect().size
	var world := level.world_size()
	var free_space := view - Vector2(2.0 * Hud.PANEL_WIDTH, 0.0)  # maze sits between the two HUD panels
	var zoom := minf(free_space.x / world.x, free_space.y / world.y)
	if zoom >= 1.0:
		zoom = floorf(zoom)  # whole-number zoom keeps pixel art sharp
	camera.zoom = Vector2(zoom, zoom)
	camera.position = world * 0.5


## Messages for the browser launcher (only in the web build): exit + final score.
func _notify_launcher(type: String, value: int) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.parent.postMessage({source: 'pacmanhhs', type: '%s', value: %d}, '*')" % [type, value])
