class_name Highscores
extends RefCounted
## Local top-5 list, stored in user:// — works offline at the Messe.
## Survives the reset between guests; staff can wipe it with clear() (e.g. each morning).

const MAX_ENTRIES := 5

var path: String
var entries: Array[Dictionary] = []  ## Sorted best first: {score: int, average: float, date: String}


func _init(file_path := "user://highscores.cfg") -> void:
	path = file_path
	load_from_disk()


## Returns the rank (1 = best) or 0 if the score did not make the list.
func submit(score: int, average: float) -> int:
	if score <= 0:
		return 0
	var entry := {"score": score, "average": snappedf(average, 0.1), "date": Time.get_datetime_string_from_system(false, true)}
	var rank := entries.size()
	for i in entries.size():
		if score > int(entries[i]["score"]):
			rank = i
			break
	if rank >= MAX_ENTRIES:
		return 0
	entries.insert(rank, entry)
	entries.resize(mini(entries.size(), MAX_ENTRIES))
	save_to_disk()
	return rank + 1


func best() -> int:
	return int(entries[0]["score"]) if not entries.is_empty() else 0


func clear() -> void:
	entries.clear()
	save_to_disk()


func save_to_disk() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("highscores", "entries", entries)
	var err := cfg.save(path)
	if err != OK:
		push_warning("Highscores: could not save to %s (error %d)" % [path, err])


func load_from_disk() -> void:
	entries.clear()
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return  # first start or broken file: start with an empty list
	var stored: Variant = cfg.get_value("highscores", "entries", [])
	if stored is Array:
		for e: Variant in stored:
			if e is Dictionary and e.has("score"):
				entries.append(e)
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["score"]) > int(b["score"]))
	entries.resize(mini(entries.size(), MAX_ENTRIES))
