class_name LevelCatalog
extends RefCounted
## Cyclic level nesting: Klasse 5 → 6 → 7 → back to Klasse 5 as "Ehrenrunde 1", 2, …
## Every round the same rooms come back, but the teachers get faster and the grades stricter.

const MAPS := [
	{
		"title": "Klasse 5 – Klassenzimmer",
		"rows": [
			"#.###############.#",
			"#........#........#",
			"#S##.###.#.###.##S#",
			"#.................#",
			"#.##.#.#####.#.##.#",
			"#....#...#...#....#",
			"####.###.#.###.####",
			"####.#.......#.####",
			"####.#.##.##.#.####",
			".......#GGG#.......",
			"####.#.#####.#.####",
			"####.#...P...#.####",
			"####.#.#####.#.####",
			"#........#........#",
			"#.##.###.#.###.##.#",
			"#x.#.....B.....#.x#",
			"##.#.#.#####.#.#.##",
			"#....#...#...#....#",
			"#.######.#.######.#",
			"#.................#",
			"#.###############.#",
		],
	},
	{
		"title": "Klasse 6 – Aula",
		"rows": [
			"#.#######.#######.#",
			"#.................#",
			"#.##.###.#.###.##.#",
			"#S.x............xS#",
			"#.##.#.#####.#.##.#",
			"#....#...#...#....#",
			"####.###.#.###.####",
			"####.#.......#.####",
			"####.#.##.##.#.####",
			"......x#GGG#x......",
			"####.#.#####.#.####",
			"####.#...P...#.####",
			"####.#.#####.#.####",
			"#........#........#",
			"#.##.###.#.###.##.#",
			"#..#..x..B..x..#..#",
			"##.#.#.#####.#.#.##",
			"#....#...#...#....#",
			"#.######.#.######.#",
			"#.................#",
			"#.#######.#######.#",
		],
	},
	{
		"title": "Klasse 7 – Schulhof",
		"rows": [
			"##.#####.#.#####.##",
			"#.....x.....x.....#",
			"#.###.#.###.#.###.#",
			"#S#...#.....#...#S#",
			"#.#.#####.#####.#.#",
			"#.................#",
			"###.#.###.###.#.###",
			"....#...#.#...#....",
			"###.###.....###.###",
			"#.....#.#G#.#.....#",
			"#.###...#G#...###.#",
			"#...#.#.###.#.#...#",
			"###.#.#..P..#.#.###",
			"....x.#.###.#.x....",
			"###.###.....###.###",
			"#.......#B#.......#",
			"#.###.#.....#.###.#",
			"#x..#.#######.#..x#",
			"#.#.#....S....#.#.#",
			"#.................#",
			"##.#####.#.#####.##",
		],
	},
]


static func count() -> int:
	return MAPS.size()


## Which map a level number uses (0, 1, 2, 0, 1, 2, …).
static func map_index(level_number: int) -> int:
	return posmod(level_number, count())


## How many full cycles were already completed (0 = first time through school).
static func round_number(level_number: int) -> int:
	return floori(float(level_number) / count())


static func title(level_number: int) -> String:
	var t: String = MAPS[map_index(level_number)]["title"]
	var r := round_number(level_number)
	return t if r == 0 else "%s – Ehrenrunde %d" % [t, r]


static func load_level(level_number: int) -> LevelData:
	var rows := PackedStringArray(MAPS[map_index(level_number)]["rows"])
	return LevelData.parse(rows, title(level_number))


## Difficulty grows with every map and every round, with caps so it stays playable.
static func difficulty(level_number: int) -> Dictionary:
	var r := round_number(level_number)
	var step := maxi(level_number, 0)
	return {
		"player_speed": 80.0,
		"ghost_speed": minf(56.0 + 4.0 * step, 84.0),
		"frightened_time": maxf(7.0 - 1.0 * step, 2.5),
		"bad_grade_damage": mini(25 + 5 * r, 50),
		"scatter_time": maxf(7.0 - 1.0 * r, 3.0),
		"chase_time": 20.0 + 5.0 * r,
		"cheat_sheets": maxi(6 - r, 3),  ## Spickzettel per level, placed randomly.
	}
