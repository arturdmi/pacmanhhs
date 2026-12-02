class_name Player
extends CharacterBody2D
## Pac-Man: tile-based movement with a buffered turn (like the original).
##
## Team conventions:
## - Physics layers: 1 = walls, 2 = player, 3 = ghosts, 4 = collectibles.
## - The maze starts at the parent's (0, 0); each cell is tile_size pixels.
## - Ghosts call player.die() on contact; collectibles detect the player via the "player" group.

signal died                        ## Player was caught — GameManager removes a life.
signal death_animation_finished    ## Death animation done — call reset() or show Game Over.
signal health_changed(health: int, max_health: int)  ## For the HUD health bar.
signal points_collected(points: int)  ## Player picked up a good grade — GameManager adds to the score.

const LAYER_WALLS := 1
const LAYER_PLAYER := 2

## Input Map actions (Project Settings → Input Map) → direction.
const ACTIONS := {
	"move_up": Vector2.UP,
	"move_down": Vector2.DOWN,
	"move_left": Vector2.LEFT,
	"move_right": Vector2.RIGHT,
}

@export var tile_size: int = 16                    ## Cell size in pixels (must match the level).
@export var speed: float = 80.0                    ## Pixels per second (80 / 16 = 5 cells per second).
@export var start_direction: Vector2 = Vector2.LEFT
@export var max_health: int = 100
@export var turn_tolerance: float = 4.0            ## How many pixels past a cell center a late turn is still accepted.

var direction: Vector2 = Vector2.ZERO       ## Current movement direction. Used by ghost AI.
var next_direction: Vector2 = Vector2.ZERO  ## Buffered input: where the player wants to turn next.
var is_alive: bool = true
var health: int = 0

var _spawn_position: Vector2

@onready var _collision: CollisionShape2D = $CollisionShape2D
@onready var _sprite: Node2D = get_node_or_null("Sprite")  # Sprite2D or AnimatedSprite2D; may be missing for now


func _ready() -> void:
	add_to_group("player")
	_setup_physics()
	_spawn_position = position
	reset()


## Put the player back at spawn (new life / new level).
func reset() -> void:
	position = _snap_to_tile_center(_spawn_position)
	direction = Vector2.ZERO
	next_direction = start_direction
	is_alive = true
	health = max_health
	health_changed.emit(health, max_health)
	set_physics_process(true)
	_update_visuals()


func _physics_process(delta: float) -> void:
	_read_input()
	_move(delta)
	_update_visuals()


func _read_input() -> void:
	for action: String in ACTIONS:
		if Input.is_action_just_pressed(action):
			next_direction = ACTIONS[action]


func _move(delta: float) -> void:
	# A 180° reversal is allowed anywhere in a corridor.
	if direction != Vector2.ZERO and next_direction == -direction:
		direction = next_direction

	_try_late_turn()

	var remaining := speed * delta
	while true:
		# Turn decisions are made only at a cell center.
		if _is_at_tile_center():
			position = _snap_to_tile_center(position)
			if _can_move(next_direction):
				direction = next_direction
			elif not _can_move(direction):
				direction = Vector2.ZERO

		if direction == Vector2.ZERO or remaining <= 0.0:
			return

		# Never skip the next cell center: stop there and decide again.
		var dist := _distance_to_next_center()
		if remaining < dist:
			position += direction * remaining
			return
		position += direction * dist
		remaining -= dist


## Called by a ghost (or GameManager) when the player is caught.
func die() -> void:
	if not is_alive:
		return
	is_alive = false
	direction = Vector2.ZERO
	set_physics_process(false)
	died.emit()
	await _play_death_animation()
	death_animation_finished.emit()


## Called by a good grade (1.0).
func add_points(points: int) -> void:
	if is_alive:
		points_collected.emit(points)


## Called by a bad grade (5.0). Health 0 → die().
func take_damage(amount: int) -> void:
	if not is_alive:
		return
	health = max(health - amount, 0)
	health_changed.emit(health, max_health)
	if health == 0:
		die()


## Cell the player is currently in. Used by ghost AI.
func get_tile() -> Vector2i:
	return Vector2i((position / tile_size).floor())


# --- helpers ---------------------------------------------------------------

## Key pressed slightly after passing a junction center: snap back to the center and turn.
func _try_late_turn() -> void:
	if direction == Vector2.ZERO or next_direction == Vector2.ZERO:
		return
	if next_direction == direction or next_direction == -direction:
		return
	var center := _snap_to_tile_center(position)
	var past := (position - center).dot(direction)  # > 0: center already passed
	if past <= 0.0 or past > turn_tolerance:
		return
	var saved := position
	position = center
	if _can_move(next_direction):
		direction = next_direction
	else:
		position = saved

func _setup_physics() -> void:
	# Circle slightly smaller than a cell: does not snag on corners and fits a 1-cell corridor.
	var circle := CircleShape2D.new()
	circle.radius = tile_size * 0.4
	_collision.shape = circle

	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(LAYER_PLAYER, true)
	# Mask on walls only: otherwise test_move() would treat a ghost as a wall.
	set_collision_mask_value(LAYER_WALLS, true)


func _can_move(dir: Vector2) -> bool:
	if dir == Vector2.ZERO:
		return false
	# Test a half-cell move: a collision means there is a wall.
	return not test_move(global_transform, dir * tile_size * 0.5)


func _snap_to_tile_center(p: Vector2) -> Vector2:
	return (p / tile_size).floor() * tile_size + Vector2.ONE * tile_size * 0.5


func _is_at_tile_center() -> bool:
	return position.distance_to(_snap_to_tile_center(position)) < 0.01


func _distance_to_next_center() -> float:
	var axis_pos := position.dot(direction)  # signed coordinate along the movement axis
	var passed := fposmod(axis_pos - tile_size * 0.5, tile_size)  # distance travelled since the last center
	return tile_size - passed


func _update_visuals() -> void:
	if _sprite == null:
		return
	if direction != Vector2.ZERO:
		_sprite.rotation = direction.angle()
	var anim := _sprite as AnimatedSprite2D
	if anim and anim.sprite_frames and anim.sprite_frames.has_animation("move"):
		if direction == Vector2.ZERO:
			anim.pause()
		elif anim.animation != "move" or not anim.is_playing():
			anim.play("move")


func _play_death_animation() -> void:
	var anim := _sprite as AnimatedSprite2D
	if anim and anim.sprite_frames and anim.sprite_frames.has_animation("death"):
		anim.rotation = 0.0
		anim.play("death")
		await anim.animation_finished
	else:
		await get_tree().create_timer(1.0).timeout  # placeholder until sprites exist
