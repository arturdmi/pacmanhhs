class_name Player
extends Node2D
## Pac-Man (the student): tile-based movement with a buffered turn, like the original.
## Movement logic lives in GridMover (shared with the teachers); this node adds input,
## the death animation and a placeholder drawing until Artist 1 delivers sprites.
##
## Own graphics: add a child node named "Sprite" (Sprite2D or AnimatedSprite2D, art facing RIGHT).
## The placeholder disappears; the sprite is turned towards the movement direction.
## AnimatedSprite2D animations used if present: "move", "death".
##
## The GameManager drives the player: it calls setup(), reset() and tick(delta) —
## no own _physics_process, so the update order (move → pickups → collisions) is fixed.

signal died                      ## Death animation started.
signal death_animation_finished  ## Ready to respawn or show Game Over.
signal cell_entered(cell: Vector2i)

## Input Map actions → direction.
const ACTIONS := {
	"move_up": Vector2i.UP,
	"move_down": Vector2i.DOWN,
	"move_left": Vector2i.LEFT,
	"move_right": Vector2i.RIGHT,
}
const COLOR := Color(1.0, 0.85, 0.1)

@export var speed: float = 80.0             ## Pixels per second.
@export var turn_tolerance: float = 4.0     ## Late turn still accepted this many px after a junction.
@export var start_direction := Vector2i.LEFT
@export var use_keyboard := true            ## Tests switch this off and steer via set_input_direction().
@export var death_time: float = 1.0         ## Seconds of the death animation.
@export var rotate_sprite := true           ## false = only mirror left/right (for upright characters).

var mover: GridMover
var next_direction := Vector2i.ZERO  ## Buffered input: where the player wants to turn next.
var is_alive := true
var direction: Vector2i:             ## Current movement direction (read by the teachers' AI).
	get: return mover.direction if mover else Vector2i.ZERO

var _spawn := Vector2i.ZERO
var _facing := Vector2i.LEFT         ## Last real direction: standing still keeps looking that way.
var _anim_time := 0.0
var _death_progress := 0.0           ## 0 → 1 while dying (mouth opens to a full circle).
var _tile := 16


func setup(level: Level, spawn_cell: Vector2i) -> void:
	_tile = level.tile_size
	_spawn = spawn_cell
	mover = GridMover.new(level.tile_size, level.data.size)
	mover.is_walkable = level.is_walkable
	mover.decide = func(_cell: Vector2i, _current: Vector2i) -> Vector2i: return next_direction
	mover.cell_entered.connect(func(c: Vector2i) -> void: cell_entered.emit(c))
	reset()


## Back to spawn (new life / new level / new guest).
func reset() -> void:
	mover.place_at(_spawn)
	mover.speed = speed
	next_direction = start_direction
	_facing = start_direction
	is_alive = true
	_death_progress = 0.0
	position = mover.position
	_update_sprite()
	queue_redraw()


func get_tile() -> Vector2i:
	return mover.cell()


## Steering without keyboard (tests, attract-mode demos, touch buttons later).
func set_input_direction(dir: Vector2i) -> void:
	next_direction = dir


func tick(delta: float) -> void:
	if not is_alive:
		return
	if use_keyboard:
		_read_input()
	# 180° turn is allowed anywhere in a corridor.
	if mover.direction != Vector2i.ZERO and next_direction == -mover.direction:
		mover.reverse()
	mover.try_late_turn(next_direction, turn_tolerance)
	mover.speed = speed
	mover.step(delta)
	position = mover.position
	_anim_time += delta
	_update_sprite()
	queue_redraw()


func die() -> void:
	if not is_alive:
		return
	is_alive = false
	died.emit()
	_update_sprite()
	var tween := create_tween()
	tween.tween_method(_set_death_progress, 0.0, 1.0, death_time)
	await tween.finished
	death_animation_finished.emit()


func _read_input() -> void:
	for action: String in ACTIONS:
		if Input.is_action_just_pressed(action):
			next_direction = ACTIONS[action]


func sprite() -> Node2D:
	return get_node_or_null("Sprite") as Node2D


func _update_sprite() -> void:
	var s := sprite()
	if s == null:
		return
	if direction != Vector2i.ZERO:
		_facing = direction
	if rotate_sprite:
		s.rotation = Vector2(_facing).angle()
	else:
		s.rotation = 0.0
		if _facing.x != 0:
			s.scale.x = absf(s.scale.x) * signf(_facing.x)  # mirror instead of turning upside down
	var anim := s as AnimatedSprite2D
	if anim == null or anim.sprite_frames == null:
		return
	var wanted := "move" if is_alive else "death"
	if not anim.sprite_frames.has_animation(wanted):
		return
	if anim.animation != wanted:
		anim.play(wanted)
	elif is_alive and direction == Vector2i.ZERO:
		anim.pause()  # standing at a wall: mouth stops
	elif not anim.is_playing():
		anim.play(wanted)


func _set_death_progress(value: float) -> void:
	_death_progress = value
	queue_redraw()


# Placeholder look: a chomping yellow circle. Hidden as soon as a "Sprite" child exists.
func _draw() -> void:
	if sprite():
		return
	var radius := _tile * 0.45
	if direction != Vector2i.ZERO:
		_facing = direction
	var facing := Vector2(_facing).angle()
	var mouth := absf(sin(_anim_time * 14.0)) * 0.35 * PI
	if not is_alive:
		mouth = lerpf(0.2 * PI, PI, _death_progress)
	if mouth >= PI - 0.01:
		return  # fully "eaten" at the end of the death animation
	var points := PackedVector2Array([Vector2.ZERO])
	var steps := 24
	for i in steps + 1:
		var a := facing + mouth + (TAU - 2.0 * mouth) * i / steps
		points.append(Vector2.from_angle(a) * radius)
	draw_colored_polygon(points, COLOR)
