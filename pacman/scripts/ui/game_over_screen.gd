class_name GameOverScreen
extends CanvasLayer
## The "Zeugnis" after the last life: looks like a school report on paper,
## with a red stamp for the verdict and the local top 5 next to it.

signal again_pressed
signal exit_pressed

var again_button: Button
var _rows: GridContainer
var _stamp: Label
var _top: VBoxContainer
var _countdown: Label


func _ready() -> void:
	layer = 15
	var center := UiStyle.screen_root(self)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	center.add_child(row)

	# Left: the report on "paper".
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PAPER, UiStyle.INK, 2, 4, 12))
	row.add_child(paper)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	paper.add_child(col)
	col.add_child(UiStyle.label("ZEUGNIS", 24, UiStyle.INK))
	col.add_child(UiStyle.label("Pac-Man HHS · Messe-Ausgabe", 10, UiStyle.INK.lightened(0.3)))
	_rows = GridContainer.new()
	_rows.columns = 2
	_rows.add_theme_constant_override("h_separation", 18)
	_rows.add_theme_constant_override("v_separation", 3)
	col.add_child(_rows)
	_stamp = UiStyle.label("", 16, UiStyle.STAMP_RED)
	_stamp.rotation_degrees = -4.0
	col.add_child(_stamp)

	# Right: highscores + buttons.
	var side := PanelContainer.new()
	row.add_child(side)
	var side_col := VBoxContainer.new()
	side_col.add_theme_constant_override("separation", 6)
	side.add_child(side_col)
	side_col.add_child(UiStyle.label("Bestenliste", 16, UiStyle.YELLOW))
	_top = VBoxContainer.new()
	side_col.add_child(_top)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_col.add_child(spacer)
	again_button = UiStyle.button("Nochmal (Enter)")
	again_button.pressed.connect(func() -> void: again_pressed.emit())
	side_col.add_child(again_button)
	var exit_button := UiStyle.button("Spielauswahl (Esc)")
	exit_button.pressed.connect(func() -> void: exit_pressed.emit())
	side_col.add_child(exit_button)
	_countdown = UiStyle.label("", 10, Color(0.75, 0.75, 0.8))
	side_col.add_child(_countdown)
	hide()


## report keys: score, average, verdict, good_count, caught_by, level_title
func show_report(report: Dictionary, top: Array[Dictionary], rank: int) -> void:
	for child in _rows.get_children():
		child.queue_free()
	var average: float = report["average"]
	_row("Punkte", str(report["score"]))
	_row("Notenschnitt", "–" if average <= 0.0 else "%.1f" % average)
	_row("Gesammelte 1.0", str(report["good_count"]))
	_row("Erreicht", report["level_title"])
	_row("Gefangen von", report["caught_by"])
	_stamp.text = report["verdict"]

	for child in _top.get_children():
		child.queue_free()
	for i in top.size():
		var mine := i + 1 == rank
		var line := "%d.  %d%s" % [i + 1, int(top[i]["score"]), "  ← DU" if mine else ""]
		_top.add_child(UiStyle.label(line, 13, UiStyle.YELLOW if mine else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT))
	if top.is_empty():
		_top.add_child(UiStyle.label("noch leer", 12, Color(0.7, 0.7, 0.7)))
	show()
	again_button.grab_focus()


func set_countdown(seconds_left: float) -> void:
	_countdown.text = "Neues Spiel in %d s" % ceili(maxf(seconds_left, 0.0))


## All visible text in one string (used by tests).
func text() -> String:
	var parts := PackedStringArray(["ZEUGNIS", _stamp.text])
	for l in _rows.get_children():
		if l is Label and not l.is_queued_for_deletion():
			parts.append(l.text)
	return " | ".join(parts)


func _row(name: String, value: String) -> void:
	_rows.add_child(UiStyle.label(name, 13, UiStyle.INK.lightened(0.25), HORIZONTAL_ALIGNMENT_LEFT))
	_rows.add_child(UiStyle.label(value, 13, UiStyle.INK, HORIZONTAL_ALIGNMENT_LEFT))
