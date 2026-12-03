class_name LevelData
extends RefCounted
## A parsed ASCII maze. Pure data — no nodes — so it is easy to test.
##
## Legend:
##   #  wall              .  grade 1.0 (points)     x  grade 5.0 (costs HP)
##   S  Spickzettel*      B  Pausenbrot (heals)     P  player spawn
##   G  ghost spawn       (space) empty floor
## Floor on the border wraps to the opposite side (cyclic field / torus).
## * Catalog levels move all Spickzettel to random spots (scatter_cheat_sheets).

enum Item { NONE, GOOD, BAD, CHEAT_SHEET, SANDWICH }

const ITEM_CHARS := {".": Item.GOOD, "x": Item.BAD, "S": Item.CHEAT_SHEET, "B": Item.SANDWICH}
const NO_CELL := Vector2i(-1, -1)

var title := ""
var size := Vector2i.ZERO
var walls := {}                       ## Vector2i -> true
var items := {}                       ## Vector2i -> Item
var player_spawn := NO_CELL
var ghost_spawns: Array[Vector2i] = []
var errors: PackedStringArray = []    ## Empty = map is valid.


static func parse(rows: PackedStringArray, level_title := "") -> LevelData:
	var data := LevelData.new()
	data.title = level_title
	if rows.is_empty():
		data.errors.append("map is empty")
		return data
	data.size = Vector2i(rows[0].length(), rows.size())
	for y in rows.size():
		var row := rows[y]
		if row.length() != data.size.x:
			data.errors.append("row %d has length %d, expected %d" % [y, row.length(), data.size.x])
		for x in row.length():
			data._read_char(row[x], Vector2i(x, y))
	data._validate()
	return data


func is_valid() -> bool:
	return errors.is_empty()


func wrap_cell(cell: Vector2i) -> Vector2i:
	return GridMath.wrap_cell(cell, size)


func is_wall(cell: Vector2i) -> bool:
	return walls.has(wrap_cell(cell))


func is_walkable(cell: Vector2i) -> bool:
	return not is_wall(cell)


func count_items(kind: Item) -> int:
	var n := 0
	for k in items.values():
		if k == kind:
			n += 1
	return n


## Spickzettel at random spots: every old "S" becomes a normal 1.0, then `count` 1.0 grades
## are turned into Spickzettel — not near the player spawn and not next to each other.
## Uses the given RNG, so a fixed seed gives the same layout (tests), randomize() a new one.
func scatter_cheat_sheets(count: int, rng: RandomNumberGenerator, min_spawn_distance := 5, min_spacing := 4) -> void:
	for c: Vector2i in items:
		if items[c] == Item.CHEAT_SHEET:
			items[c] = Item.GOOD
	var candidates: Array[Vector2i] = []
	for c: Vector2i in items:
		if items[c] == Item.GOOD and GridMath.torus_distance_sq(c, player_spawn, size) >= min_spawn_distance * min_spawn_distance:
			candidates.append(c)
	candidates.sort()  # stable start order → same seed, same result
	for i in range(candidates.size() - 1, 0, -1):  # Fisher–Yates with our own RNG
		var j := rng.randi_range(0, i)
		var tmp := candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = tmp
	var placed: Array[Vector2i] = []
	var good_left := count_items(Item.GOOD)
	for c in candidates:
		if placed.size() >= count or good_left <= 1:  # always keep at least one 1.0
			break
		var too_close := false
		for p in placed:
			if GridMath.torus_distance_sq(c, p, size) < min_spacing * min_spacing:
				too_close = true
				break
		if not too_close:
			items[c] = Item.CHEAT_SHEET
			placed.append(c)
			good_left -= 1


## Flood fill over walkable cells, through the map edges.
func reachable_from(start: Vector2i) -> Dictionary:
	var seen := {start: true}
	var stack: Array[Vector2i] = [start]
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		for d in GridMath.DIRECTIONS:
			var n := wrap_cell(c + d)
			if not seen.has(n) and is_walkable(n):
				seen[n] = true
				stack.append(n)
	return seen


func _read_char(c: String, cell: Vector2i) -> void:
	match c:
		"#":
			walls[cell] = true
		" ":
			pass
		"P":
			if player_spawn != NO_CELL:
				errors.append("more than one player spawn (P)")
			player_spawn = cell
		"G":
			ghost_spawns.append(cell)
		_:
			if ITEM_CHARS.has(c):
				items[cell] = ITEM_CHARS[c]
			else:
				errors.append("unknown character '%s' at %s" % [c, cell])


func _validate() -> void:
	if player_spawn == NO_CELL:
		errors.append("no player spawn (P)")
		return
	if ghost_spawns.is_empty():
		errors.append("no ghost spawn (G)")
	if count_items(Item.GOOD) == 0:
		errors.append("no 1.0 grades (.)")
	var reach := reachable_from(player_spawn)
	var unreachable := 0
	for y in size.y:
		for x in size.x:
			var c := Vector2i(x, y)
			if is_walkable(c) and not reach.has(c):
				unreachable += 1
	if unreachable > 0:
		errors.append("%d floor cells cannot be reached from P" % unreachable)
