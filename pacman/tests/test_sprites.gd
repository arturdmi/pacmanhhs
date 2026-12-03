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
	var old := p.get_node_or_null("Sprite")
	if old:  # player.tscn already ships the team's picture: replace it for the test
		p.remove_child(old)
		old.free()
	sprite.name = "Sprite"
	p.add_child(sprite)
	level.add_child(p)
	p.setup(level, level.data.player_spawn)
	return p


func test_player_sprite_turns_with_direction() -> void:
	var p := _player_with(Sprite2D.new())
	p.rotate_sprite = true  # Pac-Man-style art that turns with the direction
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


func test_ghost_picture_becomes_classic_blue_ghost_when_scared() -> void:
	var p := _player_with(Sprite2D.new())
	var g: Ghost = preload("res://scenes/enemies/ghost.tscn").instantiate()
	var s := Sprite2D.new()
	s.name = "Sprite"
	g.add_child(s)
	level.add_child(g)
	var home := level.data.ghost_spawns[0]
	g.setup(level, p, home, GhostBrain.new(GhostBrain.Personality.CHASER, Vector2i.ZERO, home), 60.0, 0.0)
	g.tick(DT)
	assert_true(g.shows_picture(), "normal: team picture")
	g.frighten(5.0)
	assert_false(g.shows_picture(), "power-up: picture hidden, classic blue ghost drawn")
	g.get_eaten()
	assert_false(g.shows_picture(), "caught: only eyes")
	for i in 600:
		g.tick(DT)
		if g.mode != GhostBrain.Mode.EATEN:
			break
	assert_true(g.shows_picture(), "back home: picture again")


func test_ghost_in_house_turns_blue_immediately() -> void:
	var p := _player_with(Sprite2D.new())
	var g: Ghost = preload("res://scenes/enemies/ghost.tscn").instantiate()
	g.texture = ImageTexture.create_from_image(Image.create(16, 16, false, Image.FORMAT_RGBA8))
	level.add_child(g)
	g.setup(level, p, level.data.ghost_spawns[0], GhostBrain.new(), 60.0, 99.0)
	g.frighten(5.0)
	assert_false(g.shows_picture())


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
	var anim: AnimatedSprite2D = item.get_node("Sprite")
	anim.sprite_frames = _frames(["good", "bad", "cheat_sheet", "sandwich"])
	item.kind = LevelData.Item.BAD
	level.add_child(item)
	assert_eq(anim.animation, &"bad")
	assert_true(item.has_art())


func test_powerup_uses_team_picture_other_items_placeholder() -> void:
	var power: Collectible = preload("res://scenes/level/collectible.tscn").instantiate()
	power.kind = LevelData.Item.CHEAT_SHEET
	level.add_child(power)
	assert_true(power.has_art(), "power-up shows the picture")
	var grade: Collectible = preload("res://scenes/level/collectible.tscn").instantiate()
	grade.kind = LevelData.Item.GOOD
	level.add_child(grade)
	assert_false(grade.has_art(), "1.0 has no picture yet → placeholder text")
	assert_false(grade.get_node("Sprite").visible)


func test_player_scene_ships_team_picture() -> void:
	var p: Player = preload("res://scenes/player/player.tscn").instantiate()
	var s := p.get_node("Sprite") as Sprite2D
	assert_true(s != null and s.texture != null)
	assert_false(p.rotate_sprite, "a face is mirrored, not turned upside down")
	assert_almost_eq(s.texture.get_width() * s.scale.x, 16.0, 0.1)
	p.free()


func test_ghost_texture_becomes_scaled_sprite() -> void:
	var p := _player_with(Sprite2D.new())
	var g: Ghost = preload("res://scenes/enemies/ghost.tscn").instantiate()
	var img := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	g.texture = ImageTexture.create_from_image(img)
	level.add_child(g)
	g.setup(level, p, level.data.ghost_spawns[0], GhostBrain.new(), 60.0, 0.0)
	assert_true(g.sprite() is Sprite2D)
	assert_almost_eq(g.sprite().scale.x, 16.0 / 64.0, 0.001, "longest side fits one cell")
