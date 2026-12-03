extends TestCase
## Own graphics: a "Sprite" child replaces the placeholder drawing.

const MAP := ["#######", "#P....#", "#.###.#", "#..G..#", "#######"]
const DT := 1.0 / 60.0

var level: Level


func before_each() -> void:
	level = Level.new()
	tree.root.add_child(level)
	level.load_data(LevelData.parse(PackedStringArray(MAP), "Test"))


func after_each() -> void:
	level.free()


func _frames(names: Array) -> SpriteFrames:
	var frames := SpriteFrames.new()
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var tex := ImageTexture.create_from_image(img)
	for n: String in names:
		frames.add_animation(n)
		frames.add_frame(n, tex)
	return frames


func _player_with(sprite: Node2D) -> Player:
	var p: Player = preload("res://scenes/player/player.tscn").instantiate()
	p.use_keyboard = false
	p.death_time = 0.05
	sprite.name = "Sprite"
	p.add_child(sprite)
	level.add_child(p)
	p.setup(level, level.data.player_spawn)
	return p


func test_player_sprite_turns_with_direction() -> void:
	var p := _player_with(Sprite2D.new())
	p.set_input_direction(Vector2i.RIGHT)
	p.tick(DT)
	assert_almost_eq(p.sprite().rotation, 0.0)
	for i in 120:
		p.set_input_direction(Vector2i.DOWN)
		p.tick(DT)
	assert_almost_eq(p.sprite().rotation, PI / 2.0, 0.01, "still looks down after stopping at the wall")


func test_player_sprite_can_mirror_instead_of_rotating() -> void:
	var p := _player_with(Sprite2D.new())
	p.rotate_sprite = false
	p.set_input_direction(Vector2i.RIGHT)
	for i in 30:
		p.tick(DT)
	p.set_input_direction(Vector2i.LEFT)
	p.tick(DT)
	assert_true(p.sprite().scale.x < 0.0, "mirrored to the left")
	assert_almost_eq(p.sprite().rotation, 0.0)


func test_player_animations_move_and_death() -> void:
	var anim := AnimatedSprite2D.new()
	anim.sprite_frames = _frames(["move", "death"])
	var p := _player_with(anim)
	p.set_input_direction(Vector2i.RIGHT)
	p.tick(DT)
	assert_eq(anim.animation, &"move")
	assert_true(anim.is_playing())
	p.die()
	assert_eq(anim.animation, &"death")
	await p.death_animation_finished


func test_ghost_sprite_tinted_when_scared_or_eaten() -> void:
	var p := _player_with(Sprite2D.new())
	var g: Ghost = preload("res://scenes/enemies/ghost.tscn").instantiate()
	var s := Sprite2D.new()
	s.name = "Sprite"
	g.add_child(s)
	level.add_child(g)
	g.setup(level, p, level.data.ghost_spawns[0], GhostBrain.new(), 60.0, 0.0)
	g.tick(DT)
	assert_eq(s.modulate, Color.WHITE)
	g.frighten(5.0)
	g.tick(DT)
	assert_ne(s.modulate, Color.WHITE)
	g.get_eaten()
	g.tick(DT)
	assert_true(s.modulate.a < 1.0, "eaten = see-through")


func test_ghost_animations_by_mode() -> void:
	var p := _player_with(Sprite2D.new())
	var g: Ghost = preload("res://scenes/enemies/ghost.tscn").instantiate()
	var anim := AnimatedSprite2D.new()
	anim.name = "Sprite"
	anim.sprite_frames = _frames(["normal", "frightened", "eaten"])
	g.add_child(anim)
	level.add_child(g)
	g.setup(level, p, level.data.ghost_spawns[0], GhostBrain.new(), 60.0, 0.0)
	g.tick(DT)
	assert_eq(anim.animation, &"normal")
	g.frighten(5.0)
	g.tick(DT)
	assert_eq(anim.animation, &"frightened")


func test_collectible_plays_animation_of_its_kind() -> void:
	var item: Collectible = preload("res://scenes/level/collectible.tscn").instantiate()
	var anim := AnimatedSprite2D.new()
	anim.name = "Sprite"
	anim.sprite_frames = _frames(["good", "bad", "cheat_sheet", "sandwich"])
	item.add_child(anim)
	item.kind = LevelData.Item.BAD
	level.add_child(item)
	assert_eq(anim.animation, &"bad")
