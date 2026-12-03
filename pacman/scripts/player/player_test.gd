extends Node2D
## Player test playground (run with F6). Not part of the final game — the real level is Developer 3's.
## Controls: arrows/WASD, K = die, R = back to spawn.

const TILE := 16
const MAP := [  # # = wall, P = player, o = 1.0, x = 5.0, . = empty
	"###############",
	"#ooooox#oooooo#",
	"#o##o#o#o#o##o#",
	"#oooo#oxo#oooo#",
	"####o###o###o##",
	"#oooooxP.ooooo#",
	"#o###o###o###o#",
	"#ooooooxoooooo#",
	"###############",
]
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const COLLECTIBLE_SCENE := preload("res://scenes/level/collectible.tscn")

var _player: Player
var _debug := Label.new()
var _score := 0


func _ready() -> void:
	for y in MAP.size():
		for x in MAP[y].length():
			var cell: String = MAP[y][x]
			if cell == "#":
				_add_wall(Vector2i(x, y))
			elif cell == "o" or cell == "x":
				var item: Collectible = COLLECTIBLE_SCENE.instantiate()
				item.grade = Collectible.Grade.BAD_5_0 if cell == "x" else Collectible.Grade.GOOD_1_0
				item.position = Vector2(x, y) * TILE + Vector2.ONE * TILE * 0.5
				add_child(item)
			elif cell == "P":
				_player = PLAYER_SCENE.instantiate()
				_player.position = Vector2(x, y) * TILE + Vector2.ONE * TILE * 0.5
				add_child(_player)
	_player.died.connect(func(): print("died"))
	_player.points_collected.connect(func(p: int): _score += p)
	_player.death_animation_finished.connect(_player.reset)

	var cam := Camera2D.new()
	cam.position = Vector2(MAP[0].length(), MAP.size()) * TILE * 0.5
	cam.zoom = Vector2(3, 3)
	add_child(cam)

	var ui := CanvasLayer.new()
	ui.add_child(_debug)
	add_child(ui)
	_debug.position = Vector2(8, 8)


func _add_wall(tile: Vector2i) -> void:
	var body := StaticBody2D.new()  # layer 1 by default = walls
	body.position = Vector2(tile) * TILE + Vector2.ONE * TILE * 0.5
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(TILE, TILE)
	shape.shape = rect
	body.add_child(shape)
	var color := ColorRect.new()
	color.color = Color(0.15, 0.2, 0.8)
	color.size = Vector2(TILE, TILE)
	color.position = -Vector2.ONE * TILE * 0.5
	body.add_child(color)
	add_child(body)


func _process(_delta: float) -> void:
	_debug.text = "score: %d\nHP: %d / %d\ndir: %s\nnext: %s\ntile: %s" % [_score, _player.health, _player.max_health, _player.direction, _player.next_direction, _player.get_tile()]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_K: _player.die()
			KEY_R: _player.reset()
