extends TestCase
## Local top-5 list (user:// file, offline).

const PATH := "user://test_highscores.cfg"

var hs: Highscores


func before_each() -> void:
	DirAccess.remove_absolute(PATH)
	hs = Highscores.new(PATH)


func after_each() -> void:
	DirAccess.remove_absolute(PATH)


func test_empty_at_start() -> void:
	assert_eq(hs.entries.size(), 0)
	assert_eq(hs.best(), 0)


func test_submit_returns_rank() -> void:
	assert_eq(hs.submit(100, 1.5), 1)
	assert_eq(hs.submit(300, 1.0), 1)
	assert_eq(hs.submit(200, 2.0), 2)
	assert_eq(hs.best(), 300)


func test_zero_score_is_ignored() -> void:
	assert_eq(hs.submit(0, 0.0), 0)
	assert_eq(hs.entries.size(), 0)


func test_only_top_five_kept() -> void:
	for s in [500, 400, 300, 200, 100]:
		hs.submit(s, 1.0)
	assert_eq(hs.submit(50, 1.0), 0, "too low")
	assert_eq(hs.submit(450, 1.0), 2)
	assert_eq(hs.entries.size(), Highscores.MAX_ENTRIES)
	assert_eq(int(hs.entries[-1]["score"]), 200)


func test_persists_to_disk() -> void:
	hs.submit(777, 1.2)
	var again := Highscores.new(PATH)
	assert_eq(again.best(), 777)


func test_clear() -> void:
	hs.submit(10, 1.0)
	hs.clear()
	assert_eq(Highscores.new(PATH).entries.size(), 0)


func test_broken_file_does_not_crash() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("this is not a config file [[[")
	f.close()
	assert_eq(Highscores.new(PATH).entries.size(), 0)
