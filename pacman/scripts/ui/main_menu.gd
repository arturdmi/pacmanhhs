class_name MainMenu
extends CanvasLayer
## Title screen before the first key press. Explains the whole game in ~5 seconds,
## because Messe guests do not read manuals: who chases you, what to collect, how to start.

const POWERUP := preload("res://assets/sprites/items/powerup.svg")

var _ghost_row: HBoxContainer
var _best: Label
var _press: Label
var _time := 0.0


func _ready() -> void:
	layer = 15
	var center := UiStyle.screen_root(self)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)

	col.add_child(UiStyle.label("PAC-MAN HHS", 32, UiStyle.YELLOW))
	col.add_child(UiStyle.label("Sammle die 1.0 – meide die 5.0!", 14))

	_ghost_row = HBoxContainer.new()
	_ghost_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_ghost_row.add_theme_constant_override("separation", 14)
	col.add_child(_ghost_row)

	var legend := HBoxContainer.new()
	legend.alignment = BoxContainer.ALIGNMENT_CENTER
	legend.add_theme_constant_override("separation", 12)
	legend.add_child(UiStyle.label("1.0 = Punkte", 12, UiStyle.GOOD_GREEN))
	legend.add_child(UiStyle.label("5.0 = −HP", 12, Color(1, 0.35, 0.35)))
	legend.add_child(UiStyle.picture(POWERUP, 20))
	legend.add_child(UiStyle.label("= Geister jagen", 12, UiStyle.YELLOW))
	col.add_child(legend)

	_press = UiStyle.label("Pfeiltaste drücken zum Starten", 18, UiStyle.YELLOW)
	col.add_child(_press)
	_best = UiStyle.label("", 12, Color(0.8, 0.8, 0.85))
	col.add_child(_best)
	hide()


## teachers: GameManager.TEACHERS (name, hint, texture, color).
func show_menu(teachers: Array, best_score: int) -> void:
	for child in _ghost_row.get_children():
		child.queue_free()
	for t: Dictionary in teachers:
		var card := VBoxContainer.new()
		card.add_theme_constant_override("separation", 2)
		var tex: Texture2D = t.get("texture")
		if tex:
			card.add_child(UiStyle.picture(tex, 32))
		else:
			var swatch := ColorRect.new()
			swatch.color = t["color"]
			swatch.custom_minimum_size = Vector2(32, 32)
			card.add_child(swatch)
		card.add_child(UiStyle.label(t["name"], 13, t["color"]))
		card.add_child(UiStyle.label(t["hint"], 10, Color(0.85, 0.85, 0.9)))
		_ghost_row.add_child(card)
	_best.text = "Highscore: %d" % best_score if best_score > 0 else "Noch kein Highscore – sei die/der Erste!"
	_time = 0.0
	show()


func _process(delta: float) -> void:
	if visible:
		_time += delta
		_press.modulate.a = 0.45 + 0.55 * absf(cos(_time * 3.0))  # gentle blink draws the eye
