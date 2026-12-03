class_name Ghost
extends Node2D
## A teacher chasing the student. Brain (GhostBrain) decides, legs (GridMover) move.
## Driven by the GameManager via tick(delta), like the player.
##
## Own graphics: set `texture` (any size, it is scaled to one cell) — the GameManager does
## this per teacher from TEACHERS — or add a child node named "Sprite" (Sprite2D or AnimatedSprite2D).
## AnimatedSprite2D animations used if present: "normal", "frightened", "eaten".
## Without them the picture is hidden while scared / caught and the classic look is drawn:
## scared = plain red ghost (blinks white shortly before it ends), caught = only the eyes.

const FRIGHTENED_COLOR := Color(0.9, 0.12, 0.12)  ## Scared ghosts are red.

@export var display_name := "Mathe"
@export var color := Color(0.95, 0.2, 0.2)
@export var texture: Texture2D  ## Picture of this ghost; empty = placeholder drawing.

var brain: GhostBrain
var mover: GridMover
var mode := GhostBrain.Mode.SCATTER   ## What the ghost is doing right now.
var schedule_mode := GhostBrain.Mode.SCATTER  ## What the timetable says (Pause / Unterricht).
var base_speed := 56.0
var release_delay := 0.0              ## Seconds in the ghost house before leaving.

var _level: Level
var _player: Player
var _spawn := Vector2i.ZERO
var _release_left := 0.0
var _frightened_left := 0.0
var _tile := 16


func setup(level: Level, player: Player, spawn_cell: Vector2i, ghost_brain: GhostBrain, speed: float, delay: float) -> void:
	_level = level
	_player = player
	_spawn = spawn_cell
	_tile = level.tile_size
	brain = ghost_brain
	base_speed = speed
	release_delay = delay
	mover = GridMover.new(level.tile_size, level.data.size)
	mover.is_walkable = level.is_walkable
	mover.decide = _decide
	_apply_texture()
	reset()


func reset() -> void:
	mover.place_at(_spawn)
	mode = schedule_mode
	_frightened_left = 0.0
	_release_left = release_delay
	position = mover.position
	_update_sprite()
	queue_redraw()


func get_tile() -> Vector2i:
	return mover.cell()


func is_dangerous() -> bool:
	return mode == GhostBrain.Mode.SCATTER or mode == GhostBrain.Mode.CHASE


func is_frightened() -> bool:
	return mode == GhostBrain.Mode.FRIGHTENED


## Timetable switch Pause ↔ Unterricht. Classic rule: ghosts turn around on a switch.
func set_schedule_mode(new_mode: GhostBrain.Mode) -> void:
	schedule_mode = new_mode
	if is_dangerous() and mode != new_mode:
		mode = new_mode
		mover.reverse()


## Spickzettel: run away, slower, can be caught.
func frighten(duration: float) -> void:
	if mode == GhostBrain.Mode.EATEN:
		return
	if mode != GhostBrain.Mode.FRIGHTENED:
		mover.reverse()
	mode = GhostBrain.Mode.FRIGHTENED
	_frightened_left = duration
	_update_sprite()  # turn red at once, also while still waiting in the ghost house
	queue_redraw()


## Caught while frightened: eyes fly back to the ghost house ("Nachsitzen").
func get_eaten() -> void:
	mode = GhostBrain.Mode.EATEN
	_frightened_left = 0.0
	_update_sprite()
	queue_redraw()


func tick(delta: float) -> void:
	if _release_left > 0.0:
		_release_left -= delta
		return
	if mode == GhostBrain.Mode.FRIGHTENED:
		_frightened_left -= delta
		if _frightened_left <= 0.0:
			mode = schedule_mode
	match mode:
		GhostBrain.Mode.FRIGHTENED:
			mover.speed = base_speed * 0.5
		GhostBrain.Mode.EATEN:
			mover.speed = base_speed * 2.0
		_:
			mover.speed = base_speed
	mover.step(delta)
	if mode == GhostBrain.Mode.EATEN and mover.cell() == brain.home:
		mode = schedule_mode  # back from "Nachsitzen"
	position = mover.position
	_update_sprite()
	queue_redraw()


func _decide(cell: Vector2i, current: Vector2i) -> Vector2i:
	var target := brain.target_cell(mode, cell, _player.get_tile(), _player.direction, _level.data.size)
	return brain.choose_direction(cell, current, target, _level.is_walkable, _level.data.size, mode == GhostBrain.Mode.FRIGHTENED)


## Creates the "Sprite" child from `texture`, scaled to exactly one cell.
func _apply_texture() -> void:
	if texture == null or has_node("Sprite"):
		return
	var s := Sprite2D.new()
	s.name = "Sprite"
	s.texture = texture
	var side := maxf(texture.get_width(), texture.get_height())
	s.scale = Vector2.ONE * (_tile / side)
	add_child(s)


func sprite() -> Node2D:
	return get_node_or_null("Sprite") as Node2D


func _update_sprite() -> void:
	var s := sprite()
	if s == null:
		return
	var wanted := "normal"
	match mode:
		GhostBrain.Mode.FRIGHTENED:
			wanted = "frightened"
		GhostBrain.Mode.EATEN:
			wanted = "eaten"
	var anim := s as AnimatedSprite2D
	if anim and anim.sprite_frames and anim.sprite_frames.has_animation(wanted):
		s.visible = true
		if anim.animation != wanted or not anim.is_playing():
			anim.play(wanted)
	else:
		# No art for this mode: show the picture only when normal, else the classic drawing.
		s.visible = wanted == "normal"


func shows_picture() -> bool:
	var s := sprite()
	return s != null and s.visible


# Classic drawing: used when there is no picture, and always while scared / caught.
func _draw() -> void:
	if shows_picture():
		return
	var r := _tile * 0.45
	if mode == GhostBrain.Mode.EATEN:
		_draw_eyes(r, Vector2(mover.direction) * r * 0.15 if mover else Vector2.ZERO)
		return
	var body := color
	var frightened := mode == GhostBrain.Mode.FRIGHTENED
	if frightened:
		# Blink white in the last 2 seconds: warning that the power-up runs out.
		body = Color.WHITE if _frightened_left < 2.0 and fmod(_frightened_left, 0.4) < 0.2 else FRIGHTENED_COLOR
	draw_circle(Vector2(0, -r * 0.2), r, body)
	draw_rect(Rect2(-r, -r * 0.2, r * 2.0, r * 1.1), body)
	# wavy bottom edge
	for i in 3:
		draw_circle(Vector2(-r + r * (0.33 + 0.67 * i), r * 0.9), r * 0.33, body)
	if frightened:
		# scared face: small pale eyes + zigzag mouth
		var face := Color(1, 0.9, 0.8) if body == FRIGHTENED_COLOR else FRIGHTENED_COLOR
		for side: float in [-0.35, 0.35]:
			draw_circle(Vector2(r * side, -r * 0.25), r * 0.14, face)
		var mouth := PackedVector2Array()
		for i in 7:
			mouth.append(Vector2(-r * 0.6 + r * 0.2 * i, r * (0.35 if i % 2 == 0 else 0.2)))
		draw_polyline(mouth, face, 1.0)
		return
	_draw_eyes(r, Vector2(mover.direction) * r * 0.15 if mover else Vector2.ZERO)


func _draw_eyes(r: float, look: Vector2) -> void:
	for side: float in [-0.4, 0.4]:
		draw_circle(Vector2(r * side, -r * 0.3), r * 0.25, Color.WHITE)
		draw_circle(Vector2(r * side, -r * 0.3) + look, r * 0.12, Color(0.1, 0.1, 0.4))
