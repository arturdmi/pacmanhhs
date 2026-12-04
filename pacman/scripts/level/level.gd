class_name Level
extends Node2D
## The maze on screen: draws the walls, owns the items, answers "is this cell free?".
## Built from LevelData; the map edges wrap around (cyclic field).
##
## Own graphics (select the Level node in main.tscn → Inspector):
##   wall_texture   one tile (tile_size × tile_size px), drawn on every wall cell
##   floor_texture  optional tile under every walkable cell
## Empty = placeholder colors.

signal all_good_grades_collected  ## Every 1.0 is gone → level done.

const COLLECTIBLE_SCENE := preload("res://scenes/level/collectible.tscn")

@export var tile_size: int = 16
## Wall blocks: half see-through so the background photo shows; the bright edge keeps the maze clear.
@export var wall_color := Color(0.13, 0.2, 0.75, 0.45):
	set(value):
		wall_color = value
		queue_redraw()
@export var wall_edge_color := Color(0.4, 0.55, 1.0, 1.0):
	set(value):
		wall_edge_color = value
		queue_redraw()
@export var wall_texture: Texture2D:
	set(value):
		wall_texture = value
		queue_redraw()
@export var floor_texture: Texture2D:
	set(value):
		floor_texture = value
		queue_redraw()
## Dark floor under the corridors so the maze stays readable over a background photo.
## Alpha 0 = see-through.
@export var floor_color := Color(0.02, 0.02, 0.07, 0.88):
	set(value):
		floor_color = value
		queue_redraw()

var data: LevelData
var _items := {}  ## Vector2i -> Collectible


func load_data(level_data: LevelData) -> void:
	data = level_data
	reset_items()
	queue_redraw()


## Remove all items and place them again from the map (new level / new guest).
func reset_items() -> void:
	for node: Collectible in _items.values():
		node.queue_free()
	_items.clear()
	for c: Vector2i in data.items:
		var item: Collectible = COLLECTIBLE_SCENE.instantiate()
		item.kind = data.items[c]
		item.cell = c
		item.tile = tile_size
		item.position = cell_center(c)
		add_child(item)
		_items[c] = item


func is_walkable(cell: Vector2i) -> bool:
	return data.is_walkable(cell)


## Take the item on a cell (if any). Returns its kind, or Item.NONE.
func take_item(cell: Vector2i) -> LevelData.Item:
	var c := data.wrap_cell(cell)
	if not _items.has(c):
		return LevelData.Item.NONE
	var item: Collectible = _items[c]
	var kind := item.kind
	_items.erase(c)
	item.queue_free()
	if kind == LevelData.Item.GOOD and remaining(LevelData.Item.GOOD) == 0:
		all_good_grades_collected.emit()
	return kind


func item_at(cell: Vector2i) -> LevelData.Item:
	var c := data.wrap_cell(cell)
	return _items[c].kind if _items.has(c) else LevelData.Item.NONE


func remaining(kind: LevelData.Item) -> int:
	var n := 0
	for item: Collectible in _items.values():
		if item.kind == kind:
			n += 1
	return n


func cell_center(cell: Vector2i) -> Vector2:
	return GridMath.cell_center(cell, tile_size)


func world_size() -> Vector2:
	return Vector2(data.size * tile_size)


func _draw() -> void:
	if data == null:
		return
	for y in data.size.y:
		for x in data.size.x:
			var c := Vector2i(x, y)
			var r := Rect2(Vector2(c * tile_size), Vector2.ONE * tile_size)
			if data.is_wall(c):
				if wall_texture:
					draw_texture_rect(wall_texture, r, false)
				else:
					draw_rect(r, wall_color)
					draw_rect(r.grow(-1.0), wall_edge_color, false, 1.0)
			elif floor_texture:
				draw_texture_rect(floor_texture, r, false)
			elif floor_color.a > 0.0:
				draw_rect(r, floor_color)
