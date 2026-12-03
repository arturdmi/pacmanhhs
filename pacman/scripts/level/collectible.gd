class_name Collectible
extends Area2D
## A school grade lying in the maze.
## 1.0 (best grade) gives points, 5.0 (bad grade) costs health. Both disappear when touched.
## Physics: layer 4 (collectibles), mask 2 (player).

signal collected(collectible: Collectible)  ## For sounds / GameManager (e.g. "all 1.0 eaten → level done").

enum Grade { GOOD_1_0, BAD_5_0 }

const LAYER_PLAYER := 2
const LAYER_COLLECTIBLES := 4

@export var grade: Grade = Grade.GOOD_1_0
@export var points: int = 10   ## Score for a 1.0.
@export var damage: int = 25   ## Health lost for a 5.0.

var _taken := false


func _ready() -> void:
	add_to_group("collectibles")
	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(LAYER_COLLECTIBLES, true)
	set_collision_mask_value(LAYER_PLAYER, true)
	_ensure_shape()
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	# Guard: the same frame can report several overlaps.
	if _taken or not (body is Player):
		return
	var player := body as Player
	if not player.is_alive:
		return
	_taken = true
	match grade:
		Grade.GOOD_1_0:
			player.add_points(points)
		Grade.BAD_5_0:
			player.take_damage(damage)
	collected.emit(self)
	queue_free()


func is_bad() -> bool:
	return grade == Grade.BAD_5_0


# Small hitbox in the cell center: the player must really reach the cell.
func _ensure_shape() -> void:
	for child in get_children():
		if child is CollisionShape2D and child.shape:
			return
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 2.0
	shape.shape = circle
	add_child(shape)


# Placeholder look until Artist 1/2 deliver sprites: green "1.0", red "5.0".
func _draw() -> void:
	var text := "5.0" if is_bad() else "1.0"
	var color := Color(0.9, 0.2, 0.2) if is_bad() else Color(0.3, 0.9, 0.3)
	var font := ThemeDB.fallback_font
	var size := 7
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, Vector2(-width / 2.0, size / 2.0 - 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
