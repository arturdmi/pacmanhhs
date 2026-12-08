class_name QuitDialog
extends CanvasLayer
## "Spiel wirklich beenden?" – asked after Esc, so nobody closes the game by accident at the Messe.
## Keyboard: ←/→ choose, Enter confirm, Esc = Nein. "Nein" has the focus by default (the safe choice).

signal confirmed  ## Ja: close the game
signal cancelled  ## Nein / Esc: back to where we were

var yes_button: Button
var no_button: Button
var _previous_focus: Control


func _ready() -> void:
	layer = 20  # above PauseMenu (15) and GameOver, so it also works on top of them
	var center := UiStyle.screen_root(self)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	col.add_child(UiStyle.label("Spiel beenden?", 24, UiStyle.YELLOW))
	col.add_child(UiStyle.label("Möchtest du das Spiel wirklich beenden?", 14))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	yes_button = UiStyle.button("Ja, beenden")
	no_button = UiStyle.button("Nein (Esc)")
	row.add_child(yes_button)
	row.add_child(no_button)
	yes_button.pressed.connect(func() -> void: confirmed.emit())
	no_button.pressed.connect(close)
	hide()


func open() -> void:
	_previous_focus = get_viewport().gui_get_focus_owner()  # e.g. "Weiter (P)" in the pause menu
	show()
	no_button.grab_focus()


## Nein: hide and give the keyboard focus back to the screen below.
func close() -> void:
	if not visible:
		return
	hide()
	if is_instance_valid(_previous_focus) and _previous_focus.is_visible_in_tree():
		_previous_focus.grab_focus()
	_previous_focus = null
	cancelled.emit()
