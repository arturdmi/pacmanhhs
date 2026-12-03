extends Node
## Sandbox (F6): the real game on a small test map, with a debug overlay.
## Controls: arrows/WASD, K = lose a life, R = new game, F = Spickzettel effect.

const MAP := [
	"#######.#######",
	"#.....x#...x..#",
	"#.##.#.#.#.##.#",
	"#S...#.G.#...S#",
	"####.###.###.##",
	"......xP.B.....",
	"#.###.###.###.#",
	"#......x......#",
	"#######.#######",
]
const MAIN_SCENE := preload("res://scenes/main/main.tscn")

var game: GameManager
var _debug := Label.new()


func _ready() -> void:
	game = MAIN_SCENE.instantiate()
	game.autostart = false
	add_child(game)
	game.play_custom_level(LevelData.parse(PackedStringArray(MAP), "Sandbox"))
	var ui := CanvasLayer.new()
	ui.layer = 20
	ui.add_child(_debug)
	_debug.position = Vector2(8, 64)
	add_child(ui)


func _process(_delta: float) -> void:
	var p := game.player
	_debug.text = "state: %s\nHP: %d  lives: %d\ndir: %s  next: %s\ntile: %s" % [
		GameManager.State.keys()[game.state], game.session.health, game.session.lives,
		p.direction, p.next_direction, p.get_tile()]


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_K:
			game.session.lose_life()
			game._start_dying()
		KEY_R:
			game.new_game()
		KEY_F:
			for g in game.ghosts:
				g.frighten(5.0)
